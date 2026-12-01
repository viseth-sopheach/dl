import 'package:flutter/foundation.dart';

import '../errors/failure.dart';

/// Debug-only diagnostics. Never pass full URLs; use [redactUri].
///
/// Stack traces are printed only for unexpected errors. Expected, user-facing
/// failures (network, unavailable video, etc.) are logged as a single line.
void logDebug(String message, {Object? error, StackTrace? stackTrace}) {
  if (!kDebugMode) return;
  debugPrint('[VidGlass] $message${error != null ? ' | $error' : ''}');
  final isExpected = error is AppFailure && error is! UnknownFailure;
  if (stackTrace != null && !isExpected) debugPrint('$stackTrace');
}

String redactUri(Uri uri) => '${uri.scheme}://${uri.host}/…';