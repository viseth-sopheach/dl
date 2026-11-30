import 'dart:io';

import 'package:flutter/services.dart';

import '../../core/errors/failure.dart';
import '../../core/errors/result.dart';
import 'media_service.dart';

/// Single stream: real file move (no processing).
/// Separate audio+video: delegates to a native remuxer over a MethodChannel
/// ('app.vidglass/media', method 'mux', args: video/audio/output paths):
/// Android MediaMuxer / iOS AVFoundation passthrough, no re-encoding.
/// The native side is not part of this step; until it exists, muxing returns a
/// clear failure instead of pretending to work.
final class PlatformMediaService implements MediaService {
  PlatformMediaService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('app.vidglass/media');

  final MethodChannel _channel;

  @override
  Future<Result<void>> finalize({
    required String videoPath,
    String? audioPath,
    required String outputPath,
  }) async {
    try {
      if (audioPath == null) {
        await _move(videoPath, outputPath);
      } else {
        await _channel.invokeMethod<void>('mux', {
          'video': videoPath,
          'audio': audioPath,
          'output': outputPath,
        });
      }
      final out = File(outputPath);
      if (!await out.exists() || await out.length() == 0) {
        return const Err<void>(MediaProcessingFailure());
      }
      return const Ok<void>(null);
    } on MissingPluginException catch (e) {
      return Err<void>(MediaProcessingFailure(
        cause: e,
        reason: 'Combining separate audio and video is not supported in this build.',
      ));
    } on PlatformException catch (e) {
      return Err<void>(MediaProcessingFailure(cause: e));
    } on FileSystemException catch (e) {
      return Err<void>(StorageFailure(cause: e));
    }
  }

  Future<void> _move(String from, String to) async {
    final source = File(from);
    try {
      await source.rename(to);
    } on FileSystemException {
      await source.copy(to); // cross-volume fallback; streamed natively
      await source.delete();
    }
  }
}