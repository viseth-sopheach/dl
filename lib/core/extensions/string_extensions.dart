extension StringX on String {
  bool get isBlank => trim().isEmpty;

  String ellipsize(int maxChars) =>
      runes.length <= maxChars ? this : '${String.fromCharCodes(runes.take(maxChars))}…';
}
