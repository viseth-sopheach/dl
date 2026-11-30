import '../../../data/models/video_platform.dart';
import '../http_fetcher.dart';
import 'open_graph_source.dart';

final class FacebookSource extends OpenGraphSource {
  const FacebookSource(HttpFetcher fetcher) : super(VideoPlatform.facebook, fetcher);
}