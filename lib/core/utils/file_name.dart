import '../constants/app_constants.dart';

String sanitizeFileName(
  String input, {
  int maxLength = AppConstants.maxFileNameLength,
  String fallback = 'video',
}) {
  var s = input
      .replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ')
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  s = s.replaceAll(RegExp(r'^\.+|\.+$'), '').trim();
  if (s.runes.length > maxLength) {
    s = String.fromCharCodes(s.runes.take(maxLength)).trim();
  }
  return s.isEmpty ? fallback : s;
}