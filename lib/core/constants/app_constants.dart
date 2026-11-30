abstract final class AppConstants {
  static const appName = 'VidGlass';
  static const userAgent = 'VidGlass/1.0';

  static const minConcurrentDownloads = 1;
  static const maxConcurrentDownloads = 4;
  static const defaultConcurrentDownloads = 2;

  static const maxUrlLength = 2048;
  static const maxFileNameLength = 80;
  static const metadataMaxBytes = 2 * 1024 * 1024;

  static const networkConnectTimeout = Duration(seconds: 15);
  static const networkStallTimeout = Duration(seconds: 30);
  static const progressEmitInterval = Duration(milliseconds: 250);
  static const progressPersistInterval = Duration(seconds: 2);

  static const resolveCacheTtl = Duration(minutes: 5);
  static const resolveCacheCapacity = 20;
}