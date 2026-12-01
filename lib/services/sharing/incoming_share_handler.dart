import 'dart:async';

import 'package:flutter/services.dart';

import '../../core/extensions/string_extensions.dart';

/// Receives text shared into the app (Android ACTION_SEND).
/// Native side: MainActivity, channel `app.vidglass/share`.
/// On platforms without a native handler it silently yields nothing.
final class IncomingShareHandler {
  IncomingShareHandler({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('app.vidglass/share') {
    _channel.setMethodCallHandler(_onCall);
  }

  static const _maxChars = 4096;

  final MethodChannel _channel;
  final _controller = StreamController<String>.broadcast();

  Stream<String> get texts => _controller.stream;

  Future<String?> initialText() async {
    try {
      final text = await _channel.invokeMethod<String>('getInitialText');
      return _clean(text);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> _onCall(MethodCall call) async {
    if (call.method != 'onText') return;
    final text = call.arguments is String ? _clean(call.arguments as String) : null;
    if (text != null && !_controller.isClosed) _controller.add(text);
  }

  String? _clean(String? raw) =>
      (raw == null || raw.isBlank) ? null : raw.trim().ellipsize(_maxChars);

  void dispose() {
    _channel.setMethodCallHandler(null);
    _controller.close();
  }
}
