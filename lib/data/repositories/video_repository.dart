import '../../core/errors/result.dart';
import '../models/video_info.dart';

abstract interface class VideoRepository {
  /// Accepts raw pasted/shared text. Validates before any network access.
  Future<Result<VideoInfo>> analyze(String input, {bool forceRefresh = false});
}