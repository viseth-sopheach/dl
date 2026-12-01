import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/errors/result.dart';
import '../../data/models/download_status.dart';
import '../../data/models/download_task.dart';
import '../../data/models/video_info.dart';
import '../../services/sharing/incoming_share_handler.dart';

final class HomeState {
  const HomeState({this.loading = false, this.error});

  final bool loading;
  final String? error;
}

class HomeController extends Notifier<HomeState> {
  @override
  HomeState build() => const HomeState();

  /// Returns the resolved info, or null after publishing a friendly error.
  Future<VideoInfo?> analyze(String input) async {
    if (state.loading) return null;
    state = const HomeState(loading: true);
    final result = await ref.read(videoRepositoryProvider).analyze(input);
    switch (result) {
      case Ok(:final value):
        state = const HomeState();
        return value;
      case Err(:final failure):
        state = HomeState(error: failure.message);
        return null;
    }
  }

  void clearError() {
    if (state.error != null) state = const HomeState();
  }
}

final homeControllerProvider = NotifierProvider<HomeController, HomeState>(HomeController.new);

final incomingShareHandlerProvider = Provider<IncomingShareHandler>((ref) {
  final handler = IncomingShareHandler();
  ref.onDispose(handler.dispose);
  return handler;
});

final recentDownloadsProvider = Provider<List<DownloadTask>>((ref) {
  final tasks = ref.watch(downloadListProvider).valueOrNull ?? const <DownloadTask>[];
  return tasks.where((t) => t.status == DownloadStatus.completed).take(5).toList();
});
