import 'video_platform.dart';

/// Read-model for a finished download (derived from a completed task).
final class DownloadHistory {
  const DownloadHistory({
    required this.id,
    required this.sourceUrl,
    required this.platform,
    required this.title,
    required this.qualityLabel,
    required this.format,
    required this.filePath,
    required this.completedAt,
    this.thumbnailUrl,
    this.fileSize,
  });

  final String id;
  final String sourceUrl;
  final VideoPlatform platform;
  final String title;
  final String? thumbnailUrl;
  final String qualityLabel;
  final String format;
  final String filePath;
  final int? fileSize;
  final DateTime completedAt;
}