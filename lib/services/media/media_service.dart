import '../../core/errors/result.dart';

abstract interface class MediaService {
  /// Produces the final playable file at [outputPath].
  /// Single stream → moved as-is (no re-encode). With [audioPath] → remuxed.
  Future<Result<void>> finalize({
    required String videoPath,
    String? audioPath,
    required String outputPath,
  });
}