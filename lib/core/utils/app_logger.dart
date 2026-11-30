import 'package:flutter/foundation.dart';

/// Debug-only diagnostics. Never pass full URLs; use [redactUri].
void logDebug(String message, {Object? error, StackTrace? stackTrace}) {
  if (!kDebugMode) return;
  debugPrint('[VidGlass] $message${error != null ? ' | $error' : ''}');
  if (stackTrace != null) debugPrint('$stackTrace');
}

String redactUri(Uri uri) => '${uri.scheme}://${uri.host}/…';