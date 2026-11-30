import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../data/models/video_info.dart';
import '../../../data/models/video_platform.dart';
import '../video_source.dart';

/// Placeholder for the YouTube resolver (next step). It is registered so URL
/// detection and error messaging work now, and returns an honest "not
/// available" result instead of fake data. Swap it with
/// `VideoResolver.registerSource(...)` once a permitted implementation exists.
final class YouTubeSource implements VideoSource {
  const YouTubeSource();

  @override
  VideoPlatform get platform => VideoPlatform.youtube;

  @override
  Future<Result<VideoInfo>> resolve(Uri url) async => const Err(
        DownloadUnavailableFailure(reason: 'YouTube downloads are not available in this version yet.'),
      );
}