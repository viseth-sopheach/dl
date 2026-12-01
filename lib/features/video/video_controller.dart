import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../data/models/video_info.dart';
import '../../data/models/video_quality.dart';

/// Currently selected quality for one analyzed video. Defaults honor settings.
final videoSelectionProvider =
    NotifierProvider.autoDispose.family<VideoSelectionController, VideoQuality?, VideoInfo>(
  VideoSelectionController.new,
);

class VideoSelectionController extends AutoDisposeFamilyNotifier<VideoQuality?, VideoInfo> {
  @override
  VideoQuality? build(VideoInfo arg) {
    final s = ref.read(settingsControllerProvider);
    return arg.select(quality: s.defaultQuality, format: s.defaultFormat);
  }

  void choose(VideoQuality quality) => state = quality;
}
