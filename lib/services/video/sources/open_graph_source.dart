import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/url_parser.dart';
import '../../../data/models/video_format.dart';
import '../../../data/models/video_info.dart';
import '../../../data/models/video_platform.dart';
import '../../../data/models/video_quality.dart';
import '../http_fetcher.dart';
import '../open_graph_parser.dart';
import '../video_source.dart';

/// Reads the public Open Graph metadata of a page. Works only when the page
/// itself exposes a video URL without sign-in. Otherwise it fails gracefully
/// with [DownloadUnavailableFailure]; it never attempts to get around logins,
/// tokens or access restrictions.
///
/// Replace per platform via `VideoResolver.registerSource` when a dedicated
/// resolver is implemented.
base class OpenGraphSource implements VideoSource {
  const OpenGraphSource(this.platform, this._fetcher);

  @override
  final VideoPlatform platform;
  final HttpFetcher _fetcher;

  @override
  Future<Result<VideoInfo>> resolve(Uri url) async {
    final meta = OpenGraphParser.parse(await _fetcher.getText(url));

    final rawVideo = meta['og:video:secure_url'] ?? meta['og:video:url'] ?? meta['og:video'];
    final videoUrl = rawVideo == null ? null : Uri.tryParse(rawVideo);
    if (videoUrl == null || !videoUrl.isScheme('https') || !UrlParser.isPublicHost(videoUrl.host)) {
      return const Err(DownloadUnavailableFailure());
    }

    final format = VideoFormat.fromMimeType(meta['og:video:type']) ?? VideoFormat.fromPath(videoUrl.path);
    if (format == null) return const Err(DownloadUnavailableFailure());

    final height = int.tryParse(meta['og:video:height'] ?? '');
    final width = int.tryParse(meta['og:video:width'] ?? '');
    final seconds = int.tryParse(meta['video:duration'] ?? meta['og:video:duration'] ?? '');
    final thumb = Uri.tryParse(meta['og:image'] ?? '');

    return Ok(VideoInfo(
      sourceUrl: url,
      platform: platform,
      title: meta['og:title'] ?? '${platform.displayName} video',
      thumbnailUrl: (thumb != null && thumb.isScheme('https')) ? thumb : null,
      duration: seconds == null ? null : Duration(seconds: seconds),
      qualities: [
        VideoQuality(
          id: 'source',
          label: VideoQuality.labelForHeight(height),
          format: format,
          videoUrl: videoUrl,
          height: height,
          width: width,
        ),
      ],
    ));
  }
}
