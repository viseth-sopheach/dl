import '../../core/constants/app_constants.dart';

enum AppThemeMode { system, light, dark }

enum QualityPreference {
  highest(null),
  p1080(1080),
  p720(720),
  p480(480),
  p360(360);

  const QualityPreference(this.maxHeight);
  final int? maxHeight;
}

enum FormatPreference { mp4, any }

final class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.defaultQuality = QualityPreference.highest,
    this.defaultFormat = FormatPreference.mp4,
    this.maxConcurrentDownloads = AppConstants.defaultConcurrentDownloads,
    this.downloadDirectory,
    this.autoStartDownload = true,
    this.confirmBeforeDownloading = false,
  });

  final AppThemeMode themeMode;
  final QualityPreference defaultQuality;
  final FormatPreference defaultFormat;
  final int maxConcurrentDownloads;
  final String? downloadDirectory;
  final bool autoStartDownload;
  final bool confirmBeforeDownloading;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    QualityPreference? defaultQuality,
    FormatPreference? defaultFormat,
    int? maxConcurrentDownloads,
    String? downloadDirectory,
    bool clearDownloadDirectory = false,
    bool? autoStartDownload,
    bool? confirmBeforeDownloading,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        defaultQuality: defaultQuality ?? this.defaultQuality,
        defaultFormat: defaultFormat ?? this.defaultFormat,
        maxConcurrentDownloads: _clampConcurrency(maxConcurrentDownloads ?? this.maxConcurrentDownloads),
        downloadDirectory: clearDownloadDirectory ? null : (downloadDirectory ?? this.downloadDirectory),
        autoStartDownload: autoStartDownload ?? this.autoStartDownload,
        confirmBeforeDownloading: confirmBeforeDownloading ?? this.confirmBeforeDownloading,
      );

  Map<String, String> toStorage() => {
        'themeMode': themeMode.name,
        'defaultQuality': defaultQuality.name,
        'defaultFormat': defaultFormat.name,
        'maxConcurrentDownloads': '$maxConcurrentDownloads',
        'downloadDirectory': downloadDirectory ?? '',
        'autoStartDownload': '$autoStartDownload',
        'confirmBeforeDownloading': '$confirmBeforeDownloading',
      };

  /// Tolerant of missing/corrupt values: falls back to defaults.
  factory AppSettings.fromStorage(Map<String, String> m) {
    const d = AppSettings();
    final dir = m['downloadDirectory'];
    return AppSettings(
      themeMode: _byName(AppThemeMode.values, m['themeMode']) ?? d.themeMode,
      defaultQuality: _byName(QualityPreference.values, m['defaultQuality']) ?? d.defaultQuality,
      defaultFormat: _byName(FormatPreference.values, m['defaultFormat']) ?? d.defaultFormat,
      maxConcurrentDownloads: _clampConcurrency(
        int.tryParse(m['maxConcurrentDownloads'] ?? '') ?? d.maxConcurrentDownloads,
      ),
      downloadDirectory: (dir == null || dir.isEmpty) ? null : dir,
      autoStartDownload: _bool(m['autoStartDownload'], d.autoStartDownload),
      confirmBeforeDownloading: _bool(m['confirmBeforeDownloading'], d.confirmBeforeDownloading),
    );
  }

  static int _clampConcurrency(int v) =>
      v.clamp(AppConstants.minConcurrentDownloads, AppConstants.maxConcurrentDownloads);

  static bool _bool(String? v, bool fallback) => v == null ? fallback : v == 'true';

  static T? _byName<T extends Enum>(List<T> values, String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.themeMode == themeMode &&
      other.defaultQuality == defaultQuality &&
      other.defaultFormat == defaultFormat &&
      other.maxConcurrentDownloads == maxConcurrentDownloads &&
      other.downloadDirectory == downloadDirectory &&
      other.autoStartDownload == autoStartDownload &&
      other.confirmBeforeDownloading == confirmBeforeDownloading;

  @override
  int get hashCode => Object.hash(themeMode, defaultQuality, defaultFormat, maxConcurrentDownloads,
      downloadDirectory, autoStartDownload, confirmBeforeDownloading);
}