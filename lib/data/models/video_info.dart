import 'app_settings.dart';
import 'video_platform.dart';
import 'video_quality.dart';

final class VideoInfo {
  VideoInfo({
    required this.sourceUrl,
    required this.platform,
    required this.title,
    required List<VideoQuality> qualities,
    this.thumbnailUrl,
    this.author,
    this.duration,
  }) : qualities = List.unmodifiable(_sorted(qualities));

  final Uri sourceUrl;
  final VideoPlatform platform;
  final String title;
  final Uri? thumbnailUrl;
  final String? author;
  final Duration? duration;

  /// Sorted best → worst.
  final List<VideoQuality> qualities;

  VideoQuality? get bestQuality => qualities.isEmpty ? null : qualities.first;

  /// Picks a quality honoring the user's defaults. Preferences are soft:
  /// if nothing satisfies them, the closest available option is used.
  VideoQuality? select({
    QualityPreference quality = QualityPreference.highest,
    FormatPreference format = FormatPreference.mp4,
  }) {
    if (qualities.isEmpty) return null;
    var pool = qualities;
    if (format == FormatPreference.mp4) {
      final mp4 = pool.where((q) => q.format.container == 'mp4').toList();
      if (mp4.isNotEmpty) pool = mp4;
    }
    final maxHeight = quality.maxHeight;
    if (maxHeight == null) return pool.first;
    final known = pool.where((q) => q.height != null).toList();
    if (known.isEmpty) return pool.first;
    for (final q in known) {
      if (q.height! <= maxHeight) return q;
    }
    return known.last;
  }

  static List<VideoQuality> _sorted(List<VideoQuality> input) => [...input]..sort((a, b) {
        final byHeight = (b.height ?? 0).compareTo(a.height ?? 0);
        return byHeight != 0 ? byHeight : (b.bitrate ?? 0).compareTo(a.bitrate ?? 0);
      });
}