import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidglass/core/errors/failure.dart';
import 'package:vidglass/core/errors/result.dart';
import 'package:vidglass/services/media/platform_media_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('app.vidglass/media');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('vidglass_media_'));

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    dir.deleteSync(recursive: true);
  });

  File write(String name, List<int> bytes) => File('${dir.path}/$name')..writeAsBytesSync(bytes);

  test('single stream is moved without touching the channel', () async {
    var called = false;
    messenger.setMockMethodCallHandler(channel, (_) async {
      called = true;
      return null;
    });
    final video = write('v.part0', [1, 2, 3]);
    final out = '${dir.path}/out.mp4';

    final result = await PlatformMediaService().finalize(videoPath: video.path, outputPath: out);

    expect(result.isOk, isTrue);
    expect(called, isFalse);
    expect(File(out).readAsBytesSync(), [1, 2, 3]);
    expect(video.existsSync(), isFalse);
  });

  test('separate streams invoke mux with the expected arguments', () async {
    MethodCall? received;
    final out = '${dir.path}/out.mp4';
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      File(out).writeAsBytesSync([9, 9]);
      return null;
    });
    final video = write('v.part0', [1]);
    final audio = write('v.part1', [2]);

    final result = await PlatformMediaService()
        .finalize(videoPath: video.path, audioPath: audio.path, outputPath: out);

    expect(result.isOk, isTrue);
    expect(received!.method, 'mux');
    expect(received!.arguments, {'video': video.path, 'audio': audio.path, 'output': out});
  });

  test('missing native implementation yields a clear failure', () async {
    final video = write('v.part0', [1]);
    final audio = write('v.part1', [2]);

    final result = await PlatformMediaService().finalize(
      videoPath: video.path,
      audioPath: audio.path,
      outputPath: '${dir.path}/out.mp4',
    );

    expect((result as Err<void>).failure, isA<MediaProcessingFailure>());
  });

  test('native error maps to MediaProcessingFailure', () async {
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'mux_failed');
    });
    final video = write('v.part0', [1]);
    final audio = write('v.part1', [2]);

    final result = await PlatformMediaService().finalize(
      videoPath: video.path,
      audioPath: audio.path,
      outputPath: '${dir.path}/out.mp4',
    );

    expect((result as Err<void>).failure, isA<MediaProcessingFailure>());
  });

  test('empty output is treated as a failure', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    final video = write('v.part0', [1]);
    final audio = write('v.part1', [2]);
    final out = File('${dir.path}/out.mp4')..createSync();

    final result = await PlatformMediaService()
        .finalize(videoPath: video.path, audioPath: audio.path, outputPath: out.path);

    expect((result as Err<void>).failure, isA<MediaProcessingFailure>());
  });
}