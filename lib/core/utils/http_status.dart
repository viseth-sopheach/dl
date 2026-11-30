import '../errors/failure.dart';

AppFailure failureForHttpStatus(int status) {
  if (status == 429 || status >= 500) return NetworkFailure(cause: 'HTTP $status');
  return DownloadUnavailableFailure(cause: 'HTTP $status');
}