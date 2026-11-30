import '../../core/errors/failure.dart';
import '../../core/errors/result.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/url_parser.dart';
import '../../data/models/video_info.dart';
import '../../data/models/video_platform.dart';
import 'video_source.dart';

final class VideoResolver {
  VideoResolver({required Iterable<VideoSource> sources, this._parser = const UrlParser()}) {
    for (final s in sources) {
      _sources[s.platform] = s;
    }
  }

  final UrlParser _parser;
  final Map<VideoPlatform, VideoSource> _sources = {};

  void registerSource(VideoSource source) => _sources[source.platform] = source;

  Future<Result<VideoInfo>> resolve(String input) async {
    switch (_parser.parse(input)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        final source = _sources[value.platform];
        if (source == null) return const Err(UnsupportedUrlFailure());
        try {
          return await source.resolve(value.uri);
        } on Object catch (e, st) {
          logDebug('Resolver failed for ${redactUri(value.uri)}', error: e, stackTrace: st);
          return Err(failureFromException(e));
        }
    }
  }
}
