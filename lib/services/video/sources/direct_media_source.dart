import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../data/models/video_format.dart';
import '../../../../data/models/video_info.dart';
import '../../../../data/models/video_platform.dart';
import '../../../../data/models/video_quality.dart';
import '../http_fetcher.dart';
import '../video_source.dart';

/// Plain HTTPS links to a video file. Reports only what the server returns.
final class DirectMediaSource implements VideoSource {
  const DirectMediaSource(this._fetcher);

  final HttpFetcher _fetcher;

  @override
  VideoPlatform get platform => VideoPlatform.directMedia;

  @override
  Future<Result<VideoInfo>> resolve(Uri url) async {
    final head = await _fetcher.head(url);
    final mime = head.contentType?.toLowerCase();

    final isVideoMime = mime != null && mime.startsWith('video/');
    final isGenericBinary = mime == 'application/octet-stream' || mime == 'binary/octet-stream';
    final byExtension = VideoFormat.fromPath(url.path);
    if (!isVideoMime && !(isGenericBinary && byExtension != null)) {
      return const Err(DownloadUnavailableFailure(reason: 'This link does not point to a video file.'));
    }
    final format = VideoFormat.fromMimeType(mime) ?? byExtension;
    if (format == null) {
      return const Err(DownloadUnavailableFailure(reason: 'This video format is not supported.'));
    }

    return Ok(VideoInfo(
      sourceUrl: url,
      platform: platform,
      title: _titleFrom(url),
      qualities: [
        VideoQuality(
          id: 'original',
          label: VideoQuality.labelForHeight(null),
          format: format,
          videoUrl: url,
          estimatedBytes: head.contentLength,
        ),
      ],
    ));
  }

  static String _titleFrom(Uri url) {
    final segment = url.pathSegments.isEmpty ? '' : Uri.decodeComponent(url.pathSegments.last);
    final dot = segment.lastIndexOf('.');
    final name = dot > 0 ? segment.substring(0, dot) : segment;
    return name.isEmpty ? url.host : name;
  }
}
