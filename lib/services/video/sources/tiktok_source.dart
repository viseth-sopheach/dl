import '../../../data/models/video_platform.dart';
import '../http_fetcher.dart';
import 'open_graph_source.dart';

final class TikTokSource extends OpenGraphSource {
  const TikTokSource(HttpFetcher fetcher) : super(VideoPlatform.tiktok, fetcher);
}