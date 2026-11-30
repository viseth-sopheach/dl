enum DownloadStatus {
  queued,
  starting,
  downloading,
  paused,
  processing,
  completed,
  failed,
  cancelled;

  bool get isRunning => this == starting || this == downloading || this == processing;

  /// Shown in the "Active" section.
  bool get isActive => this == queued || isRunning || this == paused;

  bool get isTerminal => this == completed || this == failed || this == cancelled;

  bool canTransitionTo(DownloadStatus next) => switch (this) {
        queued => const {starting, paused, cancelled}.contains(next),
        starting => const {downloading, processing, paused, failed, cancelled}.contains(next),
        downloading => const {processing, paused, failed, cancelled}.contains(next),
        paused => const {queued, cancelled}.contains(next),
        processing => const {completed, failed, cancelled}.contains(next),
        failed => const {queued, cancelled}.contains(next),
        cancelled => next == queued,
        completed => false,
      };

  static DownloadStatus fromName(String? name) => DownloadStatus.values.firstWhere(
        (s) => s.name == name,
        orElse: () => DownloadStatus.failed,
      );
}