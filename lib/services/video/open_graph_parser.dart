/// Minimal, dependency-free parser for `<meta>` tags in a page's `<head>`.
abstract final class OpenGraphParser {
  static final _metaTag = RegExp(r'<meta\b[^>]*>', caseSensitive: false);
  static final _attr = RegExp(r'''([a-zA-Z_:][-a-zA-Z0-9_:.]*)\s*=\s*(?:"([^"]*)"|'([^']*)')''');

  static Map<String, String> parse(String html) {
    final headEnd = html.toLowerCase().indexOf('</head>');
    final head = headEnd == -1 ? html : html.substring(0, headEnd);
    final result = <String, String>{};
    for (final tag in _metaTag.allMatches(head)) {
      final attrs = <String, String>{};
      for (final a in _attr.allMatches(tag.group(0)!)) {
        attrs[a.group(1)!.toLowerCase()] = a.group(2) ?? a.group(3) ?? '';
      }
      final key = (attrs['property'] ?? attrs['name'])?.toLowerCase();
      final content = attrs['content'];
      if (key == null || content == null || content.isEmpty) continue;
      result.putIfAbsent(key, () => _decode(content));
    }
    return result;
  }

  static String _decode(String s) => s
      .replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'),
          (m) => String.fromCharCode(int.parse(m.group(1)!, radix: 16)))
      .replaceAllMapped(RegExp(r'&#(\d+);'), (m) => String.fromCharCode(int.parse(m.group(1)!)))
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');
}
