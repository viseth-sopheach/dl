import '../models/download_history.dart';
import '../models/download_status.dart';
import '../models/download_task.dart';

/// Persistence for download metadata. Methods throw [AppFailure] on error.
abstract interface class DownloadRepository {
  Future<void> upsert(DownloadTask task);

  /// Cheap partial write used for throttled progress persistence.
  Future<void> updateProgress(DownloadTask task);

  Future<DownloadTask?> getById(String id);

  /// Newest first.
  Future<List<DownloadTask>> getAll({Set<DownloadStatus>? statuses});

  Future<void> delete(String id);

  /// Returns number of rows removed.
  Future<int> deleteByStatuses(Set<DownloadStatus> statuses);

  Future<List<DownloadHistory>> history();
}