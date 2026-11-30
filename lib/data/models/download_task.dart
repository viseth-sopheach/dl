import '../../core/errors/failure.dart';
import '../../core/errors/result.dart';
import 'download_history.dart';
import 'download_status.dart';
import 'video_platform.dart';

/// Immutable snapshot of one download. Only metadata/paths live in SQLite;
/// [speedBytesPerSecond] and [etaSeconds] are transient and never persisted.
final class DownloadTask {
  const DownloadTask({
    required this.id,
    required this.sourceUrl,
    required this.platform,
    required this.title,
    required this.qualityLabel,
    required this.format,
    required this.videoStreamUrl,
    required this.createdAt,
    required this.updatedAt,
    this.thumbnailUrl,
    this.author,
    this.audioStreamUrl,
    this.filePath,
    this.fileSize,
    this.downloadedBytes = 0,
    this.completedParts = 0,
    this.status = DownloadStatus.queued,
    this.errorMessage,
    this.speedBytesPerSecond = 0,
    this.etaSeconds,
  });

  final String id;
  final String sourceUrl;
  final VideoPlatform platform;
  final String title;
  final String? thumbnailUrl;
  final String? author;
  final String qualityLabel;
  final String format;
  final String videoStreamUrl;
  final String? audioStreamUrl;
  final String? filePath;
  final int? fileSize;
  final int downloadedBytes;

  /// Number of stream parts fully downloaded (enables resume across parts).
  final int completedParts;
  final DownloadStatus status;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime updatedAt;

  final double speedBytesPerSecond;
  final int? etaSeconds;

  double? get progress {
    final total = fileSize;
    if (total == null || total <= 0) return null;
    return (downloadedBytes / total).clamp(0.0, 1.0);
  }

  Result<DownloadTask> transitionTo(DownloadStatus next, DateTime now) {
    if (!status.canTransitionTo(next)) {
      return Err(InvalidStateFailure(cause: '${status.name} -> ${next.name}'));
    }
    final base = next == DownloadStatus.downloading ? this : idle();
    return Ok(base.copyWith(status: next, updatedAt: now));
  }

  DownloadTask idle() => copyWith(speedBytesPerSecond: 0, clearEta: true);

  DownloadTask withProgress({
    required int downloadedBytes,
    required int? fileSize,
    required double speed,
    required int? eta,
  }) =>
      copyWith(
        downloadedBytes: downloadedBytes,
        fileSize: fileSize,
        speedBytesPerSecond: speed,
        etaSeconds: eta,
        clearEta: eta == null,
      );

  DownloadHistory? toHistory() {
    final path = filePath;
    if (status != DownloadStatus.completed || path == null) return null;
    return DownloadHistory(
      id: id,
      sourceUrl: sourceUrl,
      platform: platform,
      title: title,
      thumbnailUrl: thumbnailUrl,
      qualityLabel: qualityLabel,
      format: format,
      filePath: path,
      fileSize: fileSize,
      completedAt: updatedAt,
    );
  }

  DownloadTask copyWith({
    String? title,
    String? videoStreamUrl,
    String? audioStreamUrl,
    bool clearAudioStream = false,
    String? filePath,
    int? fileSize,
    int? downloadedBytes,
    int? completedParts,
    DownloadStatus? status,
    String? errorMessage,
    bool clearError = false,
    DateTime? updatedAt,
    double? speedBytesPerSecond,
    int? etaSeconds,
    bool clearEta = false,
  }) =>
      DownloadTask(
        id: id,
        sourceUrl: sourceUrl,
        platform: platform,
        title: title ?? this.title,
        thumbnailUrl: thumbnailUrl,
        author: author,
        qualityLabel: qualityLabel,
        format: format,
        videoStreamUrl: videoStreamUrl ?? this.videoStreamUrl,
        audioStreamUrl: clearAudioStream ? null : (audioStreamUrl ?? this.audioStreamUrl),
        filePath: filePath ?? this.filePath,
        fileSize: fileSize ?? this.fileSize,
        downloadedBytes: downloadedBytes ?? this.downloadedBytes,
        completedParts: completedParts ?? this.completedParts,
        status: status ?? this.status,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        speedBytesPerSecond: speedBytesPerSecond ?? this.speedBytesPerSecond,
        etaSeconds: clearEta ? null : (etaSeconds ?? this.etaSeconds),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'url': sourceUrl,
        'platform': platform.name,
        'title': title,
        'thumbnail_url': thumbnailUrl,
        'author': author,
        'quality': qualityLabel,
        'format': format,
        'video_stream_url': videoStreamUrl,
        'audio_stream_url': audioStreamUrl,
        'file_path': filePath,
        'file_size': fileSize,
        'downloaded_bytes': downloadedBytes,
        'completed_parts': completedParts,
        'status': status.name,
        'error_message': errorMessage,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory DownloadTask.fromMap(Map<String, Object?> m) => DownloadTask(
        id: m['id']! as String,
        sourceUrl: m['url']! as String,
        platform: VideoPlatform.fromName(m['platform'] as String?),
        title: m['title']! as String,
        thumbnailUrl: m['thumbnail_url'] as String?,
        author: m['author'] as String?,
        qualityLabel: m['quality']! as String,
        format: m['format']! as String,
        videoStreamUrl: m['video_stream_url']! as String,
        audioStreamUrl: m['audio_stream_url'] as String?,
        filePath: m['file_path'] as String?,
        fileSize: m['file_size'] as int?,
        downloadedBytes: (m['downloaded_bytes'] as int?) ?? 0,
        completedParts: (m['completed_parts'] as int?) ?? 0,
        status: DownloadStatus.fromName(m['status'] as String?),
        errorMessage: m['error_message'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at']! as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at']! as int),
      );
}