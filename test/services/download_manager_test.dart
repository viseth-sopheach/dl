import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vidglass/core/errors/failure.dart';
import 'package:vidglass/core/errors/result.dart';
import 'package:vidglass/data/database/app_database.dart';
import 'package:vidglass/data/models/app_settings.dart';
import 'package:vidglass/data/models/download_status.dart';
import 'package:vidglass/data/models/download_task.dart';
import 'package:vidglass/data/models/video_format.dart';
import 'package:vidglass/data/models/video_info.dart';
import 'package:vidglass/data/models/video_platform.dart';
import 'package:vidglass/data/models/video_quality.dart';
import 'package:vidglass/data/repositories/sqlite_download_repository.dart';
import 'package:vidglass/data/repositories/sqlite_settings_repository.dart';
import 'package:vidglass/data/repositories/video_repository.dart';
import 'package:vidglass/services/downloader/download_manager.dart';
import 'package:vidglass/services/downloader/download_service.dart';
import 'package:vidglass/services/media/media_service.dart';
import 'package:vidglass/services/storage/local_storage_service.dart';

/// Writes 100 bytes, reports progress, then optionally waits on a gate.
class _FakeDownloadService implements DownloadService {
  final gates = <String, Completer<void>>{};
  bool failNext = false;

  @override
  Stream<TransferProgress> download(TransferRequest request, TransferController controller) {
    final out = StreamController<TransferProgress>();
    unawaited(() async {
      if (failNext) {
        failNext = false;
        out.addError(const NetworkFailure());
        await out.close();
        return;
      }
      final file = File(request.destinationPath);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(List.filled(100, 1));
      out.add(const TransferProgress(receivedBytes: 50, totalBytes: 100, bytesPerSecond: 10));
      final gate = gates[request.url.toString()];
      if (gate != null) {
        final stopped = Completer<void>();
        controller.onStop(stopped.complete);
        await Future.any([gate.future, stopped.future]);
      }
      if (!controller.isStopped) {
        out.add(const TransferProgress(receivedBytes: 100, totalBytes: 100, bytesPerSecond: 10));
      }
      await out.close();
    }());
    return out.stream;
  }
}

class _FakeMedia implements MediaService {
  @override
  Future<Result<void>> finalize({
    required String videoPath,
    String? audioPath,
    required String outputPath,
  }) async {
    await File(videoPath).copy(outputPath);
    return const Ok<void>(null);
  }
}

class _NoopVideos implements VideoRepository {
  @override
  Future<Result<VideoInfo>> analyze(String input, {bool forceRefresh = false}) async =>
      const Err(UnsupportedUrlFailure());
}

void main() {
  late Directory root;
  late AppDatabase db;
  late SqliteSettingsRepository settings;
  late LocalStorageService storage;
  late _FakeDownloadService service;
  late DownloadManager manager;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    root = Directory.systemTemp.createTempSync('vidglass_manager_');
    db = await AppDatabase.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    settings = SqliteSettingsRepository(db);
    storage = LocalStorageService(
      documents: () async => Directory('${root.path}/docs'),
      temporary: () async => Directory('${root.path}/tmp'),
    );
    service = _FakeDownloadService();
    manager = DownloadManager(
      repository: SqliteDownloadRepository(db),
      downloadService: service,
      storage: storage,
      media: _FakeMedia(),
      settings: settings,
      videos: _NoopVideos(),
    );
    await manager.initialize();
  });

  tearDown(() async {
    await manager.dispose();
    await db.close();
    root.deleteSync(recursive: true);
  });

  Future<DownloadTask> enqueue(String name) async {
    final url = Uri.parse('https://cdn.example.com/$name.mp4');
    final info = VideoInfo(
      sourceUrl: Uri.parse('https://example.com/$name.mp4'),
      platform: VideoPlatform.directMedia,
      title: name,
      qualities: [
        VideoQuality(
          id: 'original',
          label: 'Original',
          format: VideoFormat.mp4,
          videoUrl: url,
          estimatedBytes: 100,
        ),
      ],
    );
    return (await manager.enqueue(info, info.bestQuality!)).valueOrNull!;
  }

  Future<void> waitFor(String id, DownloadStatus status) async {
    if (manager.taskById(id)?.status == status) return;
    await manager.updates
        .firstWhere((t) => t.id == id && t.status == status)
        .timeout(const Duration(seconds: 5));
  }

  String urlOf(String name) => 'https://cdn.example.com/$name.mp4';

  test('completes a download into a final file and cleans temp files', () async {
    final task = await enqueue('one');
    await waitFor(task.id, DownloadStatus.completed);

    final done = manager.taskById(task.id)!;
    expect(File(done.filePath!).existsSync(), isTrue);
    expect(done.fileSize, 100);
    expect(await storage.fileLength(await storage.tempPartPath(task.id, 0)), 0);
  });

  test('respects the concurrency limit', () async {
    await settings.save(const AppSettings(maxConcurrentDownloads: 1));
    service.gates[urlOf('a')] = Completer<void>();

    final a = await enqueue('a');
    await waitFor(a.id, DownloadStatus.downloading);
    final b = await enqueue('b');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(manager.taskById(b.id)!.status, DownloadStatus.queued);

    service.gates[urlOf('a')]!.complete();
    await waitFor(a.id, DownloadStatus.completed);
    await waitFor(b.id, DownloadStatus.completed);
  });

  test('pause then resume', () async {
    service.gates[urlOf('p')] = Completer<void>();
    final task = await enqueue('p');
    await waitFor(task.id, DownloadStatus.downloading);

    expect((await manager.pause(task.id)).isOk, isTrue);
    await waitFor(task.id, DownloadStatus.paused);

    service.gates.remove(urlOf('p'));
    expect((await manager.resume(task.id)).isOk, isTrue);
    await waitFor(task.id, DownloadStatus.completed);
  });

  test('cancel removes partial files', () async {
    service.gates[urlOf('c')] = Completer<void>();
    final task = await enqueue('c');
    await waitFor(task.id, DownloadStatus.downloading);

    await manager.cancel(task.id);
    await waitFor(task.id, DownloadStatus.cancelled);
    expect(await storage.fileLength(await storage.tempPartPath(task.id, 0)), 0);
  });

  test('failure surfaces a friendly message and retry succeeds', () async {
    service.failNext = true;
    final task = await enqueue('f');
    await waitFor(task.id, DownloadStatus.failed);
    expect(manager.taskById(task.id)!.errorMessage, const NetworkFailure().message);

    expect((await manager.retry(task.id)).isOk, isTrue);
    await waitFor(task.id, DownloadStatus.completed);
  });

  test('rejects non-HTTPS and private stream URLs', () async {
    final info = VideoInfo(
      sourceUrl: Uri.parse('https://example.com/x'),
      platform: VideoPlatform.directMedia,
      title: 'x',
      qualities: [
        VideoQuality(
          id: 'bad',
          label: 'Original',
          format: VideoFormat.mp4,
          videoUrl: Uri.parse('http://192.168.1.2/x.mp4'),
        ),
      ],
    );
    final result = await manager.enqueue(info, info.bestQuality!);
    expect((result as Err<DownloadTask>).failure, isA<InvalidUrlFailure>());
  });

  test('remove deletes the entry and the file', () async {
    final task = await enqueue('r');
    await waitFor(task.id, DownloadStatus.completed);
    final path = manager.taskById(task.id)!.filePath!;

    await manager.remove(task.id, deleteFile: true);
    expect(manager.taskById(task.id), isNull);
    expect(File(path).existsSync(), isFalse);
  });
}