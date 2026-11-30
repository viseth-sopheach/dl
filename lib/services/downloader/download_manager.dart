import 'dart:async';
import 'dart:math';

import '../../core/constants/app_constants.dart';
import '../../core/errors/failure.dart';
import '../../core/errors/result.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/url_parser.dart';
import '../../data/models/download_status.dart';
import '../../data/models/download_task.dart';
import '../../data/models/video_info.dart';
import '../../data/models/video_quality.dart';
import '../../data/repositories/download_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/video_repository.dart';
import '../media/media_service.dart';
import '../storage/storage_service.dart';
import 'download_service.dart';

/// Orchestrates the queue: persistence, concurrency, pause/resume/cancel/retry,
/// and the download → (mux) → final-file pipeline. UI talks only to this class.
///
/// For fine-grained UI rebuilds use [updates] (every change, including
/// progress) per task id, and [tasks] (structure/status changes only) for lists.
final class DownloadManager {
  DownloadManager({
    required this._repository,
    required DownloadService downloadService,
    required this._storage,
    required this._media,
    required this._settings,
    required this._videos,
    String Function()? idGenerator,
    DateTime Function()? clock,
  })  : _downloads = downloadService,
        _newId = idGenerator ?? _randomId,
        _now = clock ?? DateTime.now;

  final DownloadRepository _repository;
  final DownloadService _downloads;
  final StorageService _storage;
  final MediaService _media;
  final SettingsRepository _settings;
  final VideoRepository _videos;
  final String Function() _newId;
  final DateTime Function() _now;

  final Map<String, DownloadTask> _tasks = {};
  final Map<String, _ActiveRun> _running = {};
  final Map<String, DateTime> _lastPersisted = {};
  final _updates = StreamController<DownloadTask>.broadcast();
  final _list = StreamController<List<DownloadTask>>.broadcast();

  bool _initialized = false;
  bool _disposed = false;
  bool _pumping = false;
  bool _pumpAgain = false;

  static const Result<void> _ok = Ok<void>(null);

  static String _randomId() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  // ───────────────────────── Observation ─────────────────────────

  Stream<DownloadTask> get updates => _updates.stream;
  Stream<List<DownloadTask>> get tasks => _list.stream;

  /// Newest first.
  List<DownloadTask> get snapshot =>
      _tasks.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  DownloadTask? taskById(String id) => _tasks[id];

  Set<String> get activeTaskIds =>
      {for (final t in _tasks.values) if (t.status.isActive) t.id};

  // ───────────────────────── Lifecycle ─────────────────────────

  /// Loads persisted tasks. Tasks interrupted by an app kill become paused.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    for (final stored in await _repository.getAll()) {
      var task = stored;
      if (task.status.isRunning) {
        // Recovery bypasses the transition table: no worker survives a restart.
        task = task.idle().copyWith(status: DownloadStatus.paused, updatedAt: _now());
        await _repository.upsert(task);
      }
      _tasks[task.id] = task;
    }
    _emitList();
    _schedule();
  }

  Future<void> dispose() async {
    _disposed = true;
    final runs = _running.values.toList();
    for (final run in runs) {
      run.controller.stop(TransferStopReason.pause);
    }
    await Future.wait(runs.map((r) => r.done));
    await _updates.close();
    await _list.close();
  }

  /// Call after settings change so a new concurrency limit applies immediately.
  void onSettingsChanged() => _schedule();

  // ───────────────────────── Commands ─────────────────────────

  Future<Result<DownloadTask>> enqueue(VideoInfo info, VideoQuality quality, {bool start = true}) async {
    try {
      final streams = [quality.videoUrl, if (quality.audioUrl != null) quality.audioUrl!];
      if (!streams.every(_isAllowedStream)) return const Err(InvalidUrlFailure());

      final now = _now();
      final task = DownloadTask(
        id: _newId(),
        sourceUrl: info.sourceUrl.toString(),
        platform: info.platform,
        title: info.title,
        thumbnailUrl: info.thumbnailUrl?.toString(),
        author: info.author,
        qualityLabel: quality.label,
        format: quality.format.container,
        videoStreamUrl: quality.videoUrl.toString(),
        audioStreamUrl: quality.audioUrl?.toString(),
        fileSize: quality.estimatedBytes,
        status: start ? DownloadStatus.queued : DownloadStatus.paused,
        createdAt: now,
        updatedAt: now,
      );
      await _save(task);
      if (start) _schedule();
      return Ok(task);
    } on Object catch (e) {
      return Err(failureFromException(e));
    }
  }

  Future<Result<void>> pause(String id) async {
    final task = _tasks[id];
    if (task == null) return const Err(NotFoundFailure());
    try {
      switch (task.status) {
        case DownloadStatus.queued:
          await _setStatus(task, DownloadStatus.paused);
        case DownloadStatus.starting || DownloadStatus.downloading:
          _running[id]?.controller.stop(TransferStopReason.pause);
        default:
          return const Err(InvalidStateFailure());
      }
      return _ok;
    } on Object catch (e) {
      return Err(failureFromException(e));
    }
  }

  Future<Result<void>> resume(String id) async {
    final task = _tasks[id];
    if (task == null) return const Err(NotFoundFailure());
    if (task.status != DownloadStatus.paused) return const Err(InvalidStateFailure());
    try {
      await _setStatus(task, DownloadStatus.queued);
      _schedule();
      return _ok;
    } on Object catch (e) {
      return Err(failureFromException(e));
    }
  }

  Future<Result<void>> cancel(String id) async {
    final task = _tasks[id];
    if (task == null) return const Err(NotFoundFailure());
    try {
      final run = _running[id];
      if (run != null) {
        run.controller.stop(TransferStopReason.cancel);
        return _ok;
      }
      if (!task.status.canTransitionTo(DownloadStatus.cancelled)) {
        return const Err(InvalidStateFailure());
      }
      await _storage.deleteTempFiles(id);
      await _setStatus(
        task.copyWith(downloadedBytes: 0, completedParts: 0),
        DownloadStatus.cancelled,
      );
      return _ok;
    } on Object catch (e) {
      return Err(failureFromException(e));
    }
  }

  /// Failed/cancelled → queued. Refreshes expired stream URLs when possible.
  Future<Result<void>> retry(String id) async {
    var task = _tasks[id];
    if (task == null) return const Err(NotFoundFailure());
    if (task.status != DownloadStatus.failed && task.status != DownloadStatus.cancelled) {
      return const Err(InvalidStateFailure());
    }
    try {
      if (task.status == DownloadStatus.cancelled) {
        await _storage.deleteTempFiles(id);
        task = task.copyWith(downloadedBytes: 0, completedParts: 0);
      }
      task = await _refreshStreams(task);
      await _setStatus(task.copyWith(clearError: true), DownloadStatus.queued);
      _schedule();
      return _ok;
    } on Object catch (e) {
      return Err(failureFromException(e));
    }
  }

  Future<Result<void>> remove(String id, {bool deleteFile = false}) async {
    final task = _tasks[id];
    if (task == null) return const Err(NotFoundFailure());
    try {
      final run = _running[id];
      if (run != null) {
        run.controller.stop(TransferStopReason.cancel);
        await run.done;
      }
      await _storage.deleteTempFiles(id);
      final path = task.filePath;
      if (deleteFile && path != null) await _storage.deleteFileIfExists(path);
      await _repository.delete(id);
      _tasks.remove(id);
      _lastPersisted.remove(id);
      _emitList();
      return _ok;
    } on Object catch (e) {
      return Err(failureFromException(e));
    }
  }

  /// Removes finished entries (completed/failed/cancelled).
  Future<void> clearHistory({bool deleteFiles = false}) async {
    final finished = _tasks.values.where((t) => t.status.isTerminal).map((t) => t.id).toList();
    for (final id in finished) {
      await remove(id, deleteFile: deleteFiles);
    }
  }

  // ───────────────────────── Scheduling ─────────────────────────

  void _schedule() {
    if (_disposed) return;
    if (_pumping) {
      _pumpAgain = true;
      return;
    }
    unawaited(_pump());
  }

  Future<void> _pump() async {
    _pumping = true;
    try {
      do {
        _pumpAgain = false;
        final limit = (await _settings.load()).maxConcurrentDownloads;
        while (!_disposed && _running.length < limit) {
          final next = _nextQueued();
          if (next == null) break;
          final run = _ActiveRun();
          _running[next.id] = run;
          run.done = _execute(next.id, run);
        }
      } while (_pumpAgain && !_disposed);
    } on Object catch (e, st) {
      logDebug('Queue pump failed', error: e, stackTrace: st);
    } finally {
      _pumping = false;
    }
  }

  DownloadTask? _nextQueued() {
    final queued = _tasks.values
        .where((t) => t.status == DownloadStatus.queued && !_running.containsKey(t.id))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return queued.isEmpty ? null : queued.first;
  }

  // ───────────────────────── Execution ─────────────────────────

  Future<void> _execute(String id, _ActiveRun run) async {
    try {
      await _runTask(id, run.controller);
    } on Object catch (e, st) {
      logDebug('Download $id failed', error: e, stackTrace: st);
      await _fail(id, failureFromException(e));
    } finally {
      _running.remove(id);
      _lastPersisted.remove(id);
      _schedule();
    }
  }

  Future<void> _runTask(String id, TransferController controller) async {
    final initialTask = _tasks[id];
    if (initialTask == null) return;
    var task = initialTask;
    task = await _setStatus(task, DownloadStatus.starting);

    final urls = [task.videoStreamUrl, if (task.audioStreamUrl != null) task.audioStreamUrl!];
    final paths = <String>[
      for (var i = 0; i < urls.length; i++) await _storage.tempPartPath(id, i),
    ];

    if (controller.isStopped) return _onStopped(id, controller.reason!);
    task = await _setStatus(task, DownloadStatus.downloading);

    for (var i = task.completedParts; i < urls.length; i++) {
      var base = 0;
      for (var j = 0; j < i; j++) {
        base += await _storage.fileLength(paths[j]);
      }
      final resumeFrom = await _storage.fileLength(paths[i]);

      final stream = _downloads.download(
        TransferRequest(url: Uri.parse(urls[i]), destinationPath: paths[i], resumeFrom: resumeFrom),
        controller,
      );
      await for (final progress in stream) {
        final downloaded = base + progress.receivedBytes;
        var total = urls.length == 1 ? (progress.totalBytes ?? task.fileSize) : task.fileSize;
        if (total != null && downloaded > total) total = downloaded;
        final speed = progress.bytesPerSecond;
        task = task.withProgress(
          downloadedBytes: downloaded,
          fileSize: total,
          speed: speed,
          eta: (total != null && speed > 0) ? ((total - downloaded) / speed).ceil() : null,
        );
        _publishProgress(task);
      }

      if (controller.isStopped) return _onStopped(id, controller.reason!);
      task = task.copyWith(completedParts: i + 1);
      _tasks[id] = task;
      await _repository.updateProgress(task);
    }

    task = await _setStatus(task.idle(), DownloadStatus.processing);
    final finalPath = await _storage.reserveFinalPath(title: task.title, extension: task.format);
    final result = await _media.finalize(
      videoPath: paths[0],
      audioPath: paths.length > 1 ? paths[1] : null,
      outputPath: finalPath,
    );
    if (result case Err(:final failure)) {
      await _storage.deleteFileIfExists(finalPath);
      throw failure;
    }
    if (controller.reason == TransferStopReason.cancel) {
      await _storage.deleteFileIfExists(finalPath);
      return _onStopped(id, TransferStopReason.cancel);
    }

    final size = await _storage.fileLength(finalPath);
    await _storage.deleteTempFiles(id);
    await _setStatus(
      task.copyWith(filePath: finalPath, fileSize: size, downloadedBytes: size, clearError: true),
      DownloadStatus.completed,
    );
  }

  Future<void> _onStopped(String id, TransferStopReason reason) async {
    final task = _tasks[id];
    if (task == null) return;
    switch (reason) {
      case TransferStopReason.pause:
        await _setStatus(task, DownloadStatus.paused);
      case TransferStopReason.cancel:
        await _storage.deleteTempFiles(id);
        await _setStatus(
          task.copyWith(downloadedBytes: 0, completedParts: 0),
          DownloadStatus.cancelled,
        );
    }
  }

  Future<void> _fail(String id, AppFailure failure) async {
    final task = _tasks[id];
    if (task == null) return;
    try {
      final failed = task.idle().copyWith(
            status: DownloadStatus.failed,
            errorMessage: failure.message,
            updatedAt: _now(),
          );
      await _save(failed);
    } on Object catch (e, st) {
      logDebug('Could not persist failure for $id', error: e, stackTrace: st);
    }
  }

  // ───────────────────────── Helpers ─────────────────────────

  Future<DownloadTask> _setStatus(DownloadTask task, DownloadStatus next) async {
    final moved = task.transitionTo(next, _now());
    final updated = switch (moved) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
    await _save(updated);
    return updated;
  }

  Future<void> _save(DownloadTask task) async {
    _tasks[task.id] = task;
    if (!_updates.isClosed) _updates.add(task);
    await _repository.upsert(task);
    _emitList();
  }

  void _publishProgress(DownloadTask task) {
    _tasks[task.id] = task;
    if (!_updates.isClosed) _updates.add(task);
    final now = _now();
    final last = _lastPersisted[task.id];
    if (last == null || now.difference(last) >= AppConstants.progressPersistInterval) {
      _lastPersisted[task.id] = now;
      unawaited(_repository.updateProgress(task).catchError((Object e) {
        logDebug('Progress persist failed', error: e);
      }));
    }
  }

  void _emitList() {
    if (!_list.isClosed) _list.add(snapshot);
  }

  Future<DownloadTask> _refreshStreams(DownloadTask task) async {
    final result = await _videos.analyze(task.sourceUrl, forceRefresh: true);
    if (result is! Ok<VideoInfo>) return task;
    final match = result.value.qualities.where((q) => q.label == task.qualityLabel).firstOrNull;
    if (match == null) return task;

    final streams = [match.videoUrl, if (match.audioUrl != null) match.audioUrl!];
    if (!streams.every(_isAllowedStream)) return task;

    final samePath = Uri.parse(task.videoStreamUrl).path == match.videoUrl.path &&
        (task.audioStreamUrl == null) == (match.audioUrl == null);
    if (!samePath) await _storage.deleteTempFiles(task.id);

    var updated = task.copyWith(
      videoStreamUrl: match.videoUrl.toString(),
      audioStreamUrl: match.audioUrl?.toString(),
      clearAudioStream: match.audioUrl == null,
    );
    if (!samePath) updated = updated.copyWith(downloadedBytes: 0, completedParts: 0);
    return updated;
  }

  static bool _isAllowedStream(Uri url) => url.isScheme('https') && UrlParser.isPublicHost(url.host);
}

final class _ActiveRun {
  final controller = TransferController();
  late Future<void> done;
}
