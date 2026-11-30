import 'package:vidglass/data/models/download_status.dart';
import 'package:vidglass/data/models/download_task.dart';
import 'package:vidglass/data/models/video_platform.dart';

DownloadTask fakeTask({
  String id = 'abc123',
  DownloadStatus status = DownloadStatus.queued,
  DateTime? createdAt,
  String? filePath,
}) {
  final at = createdAt ?? DateTime.fromMillisecondsSinceEpoch(1700000000000);
  return DownloadTask(
    id: id,
    sourceUrl: 'https://example.com/v.mp4',
    platform: VideoPlatform.directMedia,
    title: 'Sample',
    qualityLabel: '720p',
    format: 'mp4',
    videoStreamUrl: 'https://cdn.example.com/v.mp4',
    createdAt: at,
    updatedAt: at,
    status: status,
    filePath: filePath,
    fileSize: 1000,
  );
}