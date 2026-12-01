import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../data/models/download_status.dart';
import '../../services/downloader/download_manager.dart';
import '../../services/storage/storage_service.dart';

/// Resolved download directory (re-evaluated when the override changes).
final downloadLocationProvider = FutureProvider.autoDispose<String>((ref) async {
  ref.watch(settingsControllerProvider.select((s) => s.downloadDirectory));
  return (await ref.watch(storageServiceProvider).downloadsDirectory()).path;
});

final class SettingsActions {
  const SettingsActions(this._storage, this._manager);

  final StorageService _storage;
  final DownloadManager _manager;

  /// Returns bytes freed. Partial files of resumable tasks are kept.
  Future<int> clearTemp() {
    final keep = {
      for (final t in _manager.snapshot)
        if (t.status != DownloadStatus.completed && t.status != DownloadStatus.cancelled) t.id,
    };
    return _storage.clearTemp(keepTaskIds: keep);
  }

  /// Removes finished entries; downloaded files stay on disk.
  Future<void> clearHistory() => _manager.clearHistory();
}

final settingsActionsProvider = Provider<SettingsActions>(
  (ref) => SettingsActions(ref.watch(storageServiceProvider), ref.watch(downloadManagerProvider)),
);
