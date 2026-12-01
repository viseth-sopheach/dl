import 'dart:ui' show Rect;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/errors/failure.dart';
import '../../core/errors/result.dart';
import '../../data/models/download_status.dart';
import '../../data/models/download_task.dart';
import '../../data/models/video_info.dart';
import '../../data/models/video_quality.dart';
import '../../services/downloader/download_manager.dart';
import '../../services/sharing/share_service.dart';

final class DownloadSections {
  const DownloadSections({required this.active, required this.completed, required this.stopped});

  final List<DownloadTask> active;
  final List<DownloadTask> completed;

  /// Failed and cancelled.
  final List<DownloadTask> stopped;

  bool get isEmpty => active.isEmpty && completed.isEmpty && stopped.isEmpty;

  factory DownloadSections.from(List<DownloadTask> tasks) => DownloadSections(
        active: tasks.where((t) => t.status.isActive).toList(),
        completed: tasks.where((t) => t.status == DownloadStatus.completed).toList(),
        stopped: tasks
            .where((t) => t.status == DownloadStatus.failed || t.status == DownloadStatus.cancelled)
            .toList(),
      );
}

/// Structure/status changes only. Progress ticks go through downloadTaskProvider.
final downloadSectionsProvider = Provider<AsyncValue<DownloadSections>>(
  (ref) => ref.watch(downloadListProvider).whenData(DownloadSections.from),
);

final activeDownloadCountProvider = Provider<int>(
  (ref) => ref.watch(downloadListProvider).valueOrNull?.where((t) => t.status.isActive).length ?? 0,
);

/// Thin command facade so widgets never touch the manager directly.
final class DownloadActions {
  const DownloadActions(this._manager, this._share);

  final DownloadManager _manager;
  final ShareService _share;

  Future<Result<DownloadTask>> start(VideoInfo info, VideoQuality quality, {required bool autoStart}) =>
      _manager.enqueue(info, quality, start: autoStart);

  Future<Result<void>> pause(String id) => _manager.pause(id);
  Future<Result<void>> resume(String id) => _manager.resume(id);
  Future<Result<void>> cancel(String id) => _manager.cancel(id);
  Future<Result<void>> retry(String id) => _manager.retry(id);
  Future<Result<void>> remove(String id, {bool deleteFile = false}) =>
      _manager.remove(id, deleteFile: deleteFile);

  Future<Result<void>> open(DownloadTask task) {
    final path = task.filePath;
    if (path == null) return Future.value(const Err<void>(NotFoundFailure()));
    return _share.openFile(path);
  }

  Future<Result<void>> share(DownloadTask task, {Rect? origin}) {
    final path = task.filePath;
    if (path == null) return Future.value(const Err<void>(NotFoundFailure()));
    return _share.shareFile(path, title: task.title, sharePositionOrigin: origin);
  }
}

final downloadActionsProvider = Provider<DownloadActions>(
  (ref) => DownloadActions(ref.watch(downloadManagerProvider), ref.watch(shareServiceProvider)),
);
