import 'video_format.dart';

/// One downloadable rendition reported by a source. Never fabricated:
/// [height] is null when the source does not report it.
final class VideoQuality {
  const VideoQuality({
    required this.id,
    required this.label,
    required this.format,
    required this.videoUrl,
    this.audioUrl,
    this.height,
    this.width,
    this.bitrate,
    this.estimatedBytes,
  });

  final String id;
  final String label;
  final VideoFormat format;
  final Uri videoUrl;

  /// Separate audio stream; when set the parts are muxed locally.
  final Uri? audioUrl;
  final int? height;
  final int? width;
  final int? bitrate;
  final int? estimatedBytes;

  bool get requiresMux => audioUrl != null;

  static String labelForHeight(int? height) => height == null ? 'Original' : '${height}p';
}