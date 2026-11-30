/// User-facing failures. [message] is safe to show; [cause] is diagnostics only
/// and must never be rendered or logged outside debug builds.
sealed class AppFailure implements Exception {
  const AppFailure({required this.code, required this.message, this.cause});

  final String code;
  final String message;
  final Object? cause;

  @override
  String toString() => 'AppFailure($code)';
}

final class InvalidUrlFailure extends AppFailure {
  const InvalidUrlFailure({super.cause})
    : super(
        code: 'invalid_url',
        message: 'Enter a valid web link starting with http or https.',
      );
}

final class UnsupportedUrlFailure extends AppFailure {
  const UnsupportedUrlFailure({super.cause})
    : super(
        code: 'unsupported_url',
        message: 'This URL is not recognized as a supported video source.',
      );
}

final class DownloadUnavailableFailure extends AppFailure {
  const DownloadUnavailableFailure({super.cause, String? reason})
    : super(
        code: 'download_unavailable',
        message:
            reason ??
            'This video cannot currently be downloaded from the provided URL.',
      );
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure({super.cause})
    : super(
        code: 'network',
        message: 'Check your internet connection and try again.',
      );
}

final class StorageFailure extends AppFailure {
  const StorageFailure({super.cause})
    : super(
        code: 'storage',
        message: 'The file could not be saved. Check available storage and try again.',
      );
}

final class MediaProcessingFailure extends AppFailure {
  const MediaProcessingFailure({super.cause, String? reason})
    : super(
        code: 'media_processing',
        message: reason ?? 'The video could not be processed on this device.',
      );
}

final class FileOpenFailure extends AppFailure {
  const FileOpenFailure({super.cause})
    : super(
        code: 'file_open',
        message: 'No app on this device can open this video.',
      );
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure({super.cause})
    : super(code: 'not_found', message: 'That item no longer exists.');
}

final class InvalidStateFailure extends AppFailure {
  const InvalidStateFailure({super.cause})
    : super(
        code: 'invalid_state',
        message: 'That action is not available right now.',
      );
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure({super.cause})
    : super(
        code: 'unknown',
        message: 'Something went wrong. Please try again.',
      );
}
