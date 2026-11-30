import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/app_settings.dart';
import '../../data/models/download_task.dart';
import '../../data/repositories/video_repository.dart';
import '../../services/downloader/download_manager.dart';
import '../../services/sharing/share_service.dart';
import '../../services/storage/storage_service.dart';
import 'app_dependencies.dart';

/// Must be overridden in `ProviderScope` with the bootstrapped instance.
final dependenciesProvider = Provider<AppDependencies>(
  (ref) => throw UnimplementedError('Override dependenciesProvider in ProviderScope'),
);

final videoRepositoryProvider =
    Provider<VideoRepository>((ref) => ref.watch(dependenciesProvider).videoRepository);
final downloadManagerProvider =
    Provider<DownloadManager>((ref) => ref.watch(dependenciesProvider).downloadManager);
final storageServiceProvider =
    Provider<StorageService>((ref) => ref.watch(dependenciesProvider).storage);
final shareServiceProvider =
    Provider<ShareService>((ref) => ref.watch(dependenciesProvider).share);

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(dependenciesProvider).initialSettings;

  Future<void> update(AppSettings Function(AppSettings current) change) async {
    final next = change(state);
    if (next == state) return;
    state = next;
    final deps = ref.read(dependenciesProvider);
    deps.storage.setDownloadDirectoryOverride(next.downloadDirectory);
    await deps.settingsRepository.save(next);
    deps.downloadManager.onSettingsChanged();
  }
}

/// List structure/status changes only (not per-tick progress).
final downloadListProvider = StreamProvider<List<DownloadTask>>((ref) async* {
  final manager = ref.watch(downloadManagerProvider);
  yield manager.snapshot;
  yield* manager.tasks;
});

/// Per-task stream so a progress tick rebuilds only that task's widget.
final downloadTaskProvider = StreamProvider.family<DownloadTask?, String>((ref, id) async* {
  final manager = ref.watch(downloadManagerProvider);
  yield manager.taskById(id);
  yield* manager.updates.where((t) => t.id == id);
});