import '../../data/database/app_database.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/video_platform.dart';
import '../../data/repositories/default_video_repository.dart';
import '../../data/repositories/download_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/sqlite_download_repository.dart';
import '../../data/repositories/sqlite_settings_repository.dart';
import '../../data/repositories/video_repository.dart';
import '../../services/downloader/download_manager.dart';
import '../../services/downloader/http_download_service.dart';
import '../../services/media/media_service.dart';
import '../../services/media/platform_media_service.dart';
import '../../services/sharing/share_plus_share_service.dart';
import '../../services/sharing/share_service.dart';
import '../../services/storage/local_storage_service.dart';
import '../../services/storage/storage_service.dart';
import '../../services/video/http_fetcher.dart';
import '../../services/video/sources/direct_media_source.dart';
import '../../services/video/sources/open_graph_source.dart';
import '../../services/video/sources/youtube_source.dart';
import '../../services/video/video_resolver.dart';

/// Composition root. Swap any implementation here (or in tests) without
/// touching UI code.
final class AppDependencies {
  AppDependencies({
    required this.database,
    required this.initialSettings,
    required this.settingsRepository,
    required this.downloadRepository,
    required this.videoRepository,
    required this.resolver,
    required this.storage,
    required this.media,
    required this.share,
    required this.downloadManager,
  });

  final AppDatabase database;
  final AppSettings initialSettings;
  final SettingsRepository settingsRepository;
  final DownloadRepository downloadRepository;
  final VideoRepository videoRepository;
  final VideoResolver resolver;
  final StorageService storage;
  final MediaService media;
  final ShareService share;
  final DownloadManager downloadManager;

  static Future<AppDependencies> create() async {
    final database = await AppDatabase.open();
    final settingsRepository = SqliteSettingsRepository(database);
    final settings = await settingsRepository.load();

    final storage = LocalStorageService()..setDownloadDirectoryOverride(settings.downloadDirectory);
    final fetcher = IoHttpFetcher();
    final resolver = VideoResolver(sources: [
      DirectMediaSource(fetcher),
      OpenGraphSource(VideoPlatform.tiktok, fetcher),
      OpenGraphSource(VideoPlatform.facebook, fetcher),
      OpenGraphSource(VideoPlatform.instagram, fetcher),
      const YouTubeSource(),
    ]);
    final videos = DefaultVideoRepository(resolver);
    final downloads = SqliteDownloadRepository(database);
    final media = PlatformMediaService();

    final manager = DownloadManager(
      repository: downloads,
      downloadService: HttpDownloadService(),
      storage: storage,
      media: media,
      settings: settingsRepository,
      videos: videos,
    );
    await manager.initialize();

    return AppDependencies(
      database: database,
      initialSettings: settings,
      settingsRepository: settingsRepository,
      downloadRepository: downloads,
      videoRepository: videos,
      resolver: resolver,
      storage: storage,
      media: media,
      share: const SharePlusShareService(),
      downloadManager: manager,
    );
  }

  Future<void> dispose() async {
    await downloadManager.dispose();
    await database.close();
  }
}