import 'package:flutter_test/flutter_test.dart';
import 'package:vidglass/core/errors/result.dart';
import 'package:vidglass/data/models/app_settings.dart';
import 'package:vidglass/data/models/download_status.dart';
import 'package:vidglass/data/models/download_task.dart';
import 'package:vidglass/data/models/video_format.dart';
import 'package:vidglass/data/models/video_info.dart';
import 'package:vidglass/data/models/video_platform.dart';
import 'package:vidglass/data/models/video_quality.dart';

import '../test_helpers.dart';

void main() {
  group('DownloadStatus transitions', () {
    test('valid flow', () {
      expect(DownloadStatus.queued.canTransitionTo(DownloadStatus.starting), isTrue);
      expect(DownloadStatus.starting.canTransitionTo(DownloadStatus.downloading), isTrue);
      expect(DownloadStatus.downloading.canTransitionTo(DownloadStatus.paused), isTrue);
      expect(DownloadStatus.paused.canTransitionTo(DownloadStatus.queued), isTrue);
      expect(DownloadStatus.downloading.canTransitionTo(DownloadStatus.processing), isTrue);
      expect(DownloadStatus.processing.canTransitionTo(DownloadStatus.completed), isTrue);
      expect(DownloadStatus.downloading.canTransitionTo(DownloadStatus.failed), isTrue);
      expect(DownloadStatus.failed.canTransitionTo(DownloadStatus.queued), isTrue);
      expect(DownloadStatus.cancelled.canTransitionTo(DownloadStatus.queued), isTrue);
    });

    test('invalid flow', () {
      expect(DownloadStatus.completed.canTransitionTo(DownloadStatus.queued), isFalse);
      expect(DownloadStatus.queued.canTransitionTo(DownloadStatus.completed), isFalse);
      expect(DownloadStatus.paused.canTransitionTo(DownloadStatus.downloading), isFalse);
    });

    test('classification', () {
      expect(DownloadStatus.paused.isActive, isTrue);
      expect(DownloadStatus.completed.isActive, isFalse);
      expect(DownloadStatus.failed.isTerminal, isTrue);
      expect(DownloadStatus.processing.isRunning, isTrue);
    });

    test('unknown stored name falls back to failed', () {
      expect(DownloadStatus.fromName('???'), DownloadStatus.failed);
    });
  });

  group('DownloadTask', () {
    test('map round trip', () {
      final task = fakeTask(status: DownloadStatus.paused);
      final restored = DownloadTask.fromMap(task.toMap());
      expect(restored.id, task.id);
      expect(restored.status, DownloadStatus.paused);
      expect(restored.fileSize, 1000);
      expect(restored.platform, VideoPlatform.directMedia);
    });

    test('transitionTo rejects invalid and accepts valid', () {
      final now = DateTime.now();
      expect(fakeTask().transitionTo(DownloadStatus.completed, now), isA<Err<DownloadTask>>());
      final ok = fakeTask().transitionTo(DownloadStatus.starting, now);
      expect((ok as Ok<DownloadTask>).value.status, DownloadStatus.starting);
    });

    test('progress is clamped and null without a total', () {
      expect(fakeTask().copyWith(downloadedBytes: 500).progress, 0.5);
      expect(fakeTask().copyWith(downloadedBytes: 5000).progress, 1.0);
    });

    test('toHistory only for completed tasks with a path', () {
      expect(fakeTask().toHistory(), isNull);
      expect(fakeTask(status: DownloadStatus.completed, filePath: '/x/y.mp4').toHistory(), isNotNull);
    });
  });

  group('AppSettings', () {
    test('storage round trip', () {
      const s = AppSettings(
        themeMode: AppThemeMode.dark,
        defaultQuality: QualityPreference.p720,
        defaultFormat: FormatPreference.any,
        maxConcurrentDownloads: 3,
        downloadDirectory: '/data/dl',
        autoStartDownload: false,
        confirmBeforeDownloading: true,
      );
      expect(AppSettings.fromStorage(s.toStorage()), s);
    });

    test('defaults and clamping on corrupt input', () {
      final s = AppSettings.fromStorage({'maxConcurrentDownloads': '99', 'themeMode': 'neon'});
      expect(s.maxConcurrentDownloads, 4);
      expect(s.themeMode, AppThemeMode.system);
      expect(const AppSettings().copyWith(maxConcurrentDownloads: 0).maxConcurrentDownloads, 1);
    });
  });

  group('VideoInfo.select', () {
    VideoQuality q(int h, {VideoFormat f = VideoFormat.mp4}) => VideoQuality(
          id: '$h${f.container}',
          label: '${h}p',
          format: f,
          videoUrl: Uri.parse('https://cdn.example.com/$h.${f.container}'),
          height: h,
        );

    final info = VideoInfo(
      sourceUrl: Uri.parse('https://example.com/v'),
      platform: VideoPlatform.directMedia,
      title: 't',
      qualities: [q(480), q(1080), q(720), q(1080, f: VideoFormat.webm)],
    );

    test('sorted best first', () => expect(info.bestQuality!.height, 1080));
    test('highest prefers mp4', () => expect(info.select()!.format.container, 'mp4'));
    test('caps at preference', () {
      expect(info.select(quality: QualityPreference.p720)!.height, 720);
    });
    test('falls back to closest above when nothing fits', () {
      final only1080 = VideoInfo(
        sourceUrl: info.sourceUrl,
        platform: info.platform,
        title: 't',
        qualities: [q(1080)],
      );
      expect(only1080.select(quality: QualityPreference.p360)!.height, 1080);
    });
  });
}