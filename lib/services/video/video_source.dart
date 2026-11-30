import '../../core/errors/result.dart';
import '../../data/models/video_info.dart';
import '../../data/models/video_platform.dart';

/// One resolver per platform. Replace or add implementations without touching
/// the rest of the app: see [VideoResolver.registerSource].
abstract interface class VideoSource {
  VideoPlatform get platform;

  /// [url] is already validated and normalized.
  Future<Result<VideoInfo>> resolve(Uri url);
}