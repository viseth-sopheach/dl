import '../../../data/models/video_platform.dart';
import '../http_fetcher.dart';
import 'open_graph_source.dart';

final class InstagramSource extends OpenGraphSource {
  const InstagramSource(HttpFetcher fetcher) : super(VideoPlatform.instagram, fetcher);
}