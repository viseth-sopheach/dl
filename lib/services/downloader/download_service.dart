/// Why a transfer was asked to stop.
enum TransferStopReason { pause, cancel }

/// Cooperative stop signal. Stopping also aborts an in-flight connection.
final class TransferController {
  TransferStopReason? _reason;
  final List<void Function()> _listeners = [];

  bool get isStopped => _reason != null;
  TransferStopReason? get reason => _reason;

  void stop(TransferStopReason reason) {
    if (_reason != null) return;
    _reason = reason;
    final listeners = List.of(_listeners);
    _listeners.clear();
    for (final l in listeners) {
      l();
    }
  }

  void onStop(void Function() callback) {
    if (isStopped) {
      callback();
    } else {
      _listeners.add(callback);
    }
  }
}

final class TransferRequest {
  const TransferRequest({required this.url, required this.destinationPath, this.resumeFrom = 0});

  final Uri url;
  final String destinationPath;

  /// Bytes already present in [destinationPath].
  final int resumeFrom;
}

final class TransferProgress {
  const TransferProgress({required this.receivedBytes, this.totalBytes, this.bytesPerSecond = 0});

  /// Total bytes in the file so far, including resumed bytes.
  final int receivedBytes;
  final int? totalBytes;
  final double bytesPerSecond;
}

/// Transfers one URL to one file with resume support.
/// The stream completes normally when finished *or* stopped via the
/// controller (check [TransferController.isStopped]); errors are [AppFailure]s.
abstract interface class DownloadService {
  Stream<TransferProgress> download(TransferRequest request, TransferController controller);
}