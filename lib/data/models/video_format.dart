final class VideoFormat {
  const VideoFormat({required this.container, this.mimeType});

  final String container;
  final String? mimeType;

  static const mp4 = VideoFormat(container: 'mp4', mimeType: 'video/mp4');
  static const webm = VideoFormat(container: 'webm', mimeType: 'video/webm');
  static const mov = VideoFormat(container: 'mov', mimeType: 'video/quicktime');
  static const mkv = VideoFormat(container: 'mkv', mimeType: 'video/x-matroska');
  static const threeGp = VideoFormat(container: '3gp', mimeType: 'video/3gpp');

  static const _all = [mp4, webm, mov, mkv, threeGp];

  String get extension => container;
  String get label => container.toUpperCase();

  static VideoFormat? fromMimeType(String? mime) {
    final m = mime?.toLowerCase().trim();
    if (m == null) return null;
    if (m == 'video/x-m4v') return mp4;
    for (final f in _all) {
      if (f.mimeType == m) return f;
    }
    return null;
  }

  static VideoFormat? fromExtension(String? ext) {
    final e = ext?.toLowerCase().replaceFirst('.', '');
    if (e == null) return null;
    if (e == 'm4v') return mp4;
    for (final f in _all) {
      if (f.container == e) return f;
    }
    return null;
  }

  static VideoFormat? fromPath(String path) {
    final dot = path.lastIndexOf('.');
    return dot == -1 ? null : fromExtension(path.substring(dot + 1));
  }

  static VideoFormat fromContainer(String container) =>
      fromExtension(container) ?? VideoFormat(container: container);

  @override
  bool operator ==(Object other) => other is VideoFormat && other.container == container;

  @override
  int get hashCode => container.hashCode;
}