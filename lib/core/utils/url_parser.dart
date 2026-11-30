import 'dart:io';

import '../../data/models/video_platform.dart';
import '../constants/app_constants.dart';
import '../errors/failure.dart';
import '../errors/result.dart';

final class ParsedUrl {
  const ParsedUrl(this.uri, this.platform);
  final Uri uri;
  final VideoPlatform platform;
}

/// Extracts, validates, normalizes and classifies a URL from user input or
/// shared text. Performs no network access.
final class UrlParser {
  const UrlParser();

  static const _directExtensions = ['.mp4', '.m4v', '.mov', '.webm', '.mkv', '.3gp'];
  static final _hostLike = RegExp(
    r'^[a-z0-9-]+(\.[a-z0-9-]+)+(:\d+)?([/?#].*)?$',
    caseSensitive: false,
  );
  static final _trailingPunctuation = RegExp(r'''[.,;:!?)\]>"']+$''');
  static const _trackingParams = {
    'fbclid', 'igshid', 'igsh', 'si', 'feature', 'is_from_webapp',
    'sender_device', '_r', '_t', 'ref', 'mibextid',
  };

  Result<ParsedUrl> parse(String input) {
    final candidate = _extractCandidate(input);
    if (candidate == null || candidate.length > AppConstants.maxUrlLength) {
      return const Err(InvalidUrlFailure());
    }
    var uri = Uri.tryParse(candidate);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        !isPublicHost(uri.host)) {
      return const Err(InvalidUrlFailure());
    }

    uri = uri.removeFragment();
    if (uri.scheme == 'http') {
      uri = uri.hasPort && uri.port != 80
          ? uri.replace(scheme: 'https')
          : uri.replace(scheme: 'https', port: 443);
    }

    final platform = detectPlatform(uri);
    if (platform.isSocialPlatform) uri = _stripTracking(uri);
    return Ok(ParsedUrl(uri, platform));
  }

  static VideoPlatform detectPlatform(Uri uri) {
    final host = uri.host.toLowerCase();
    bool on(String domain) => host == domain || host.endsWith('.$domain');

    if (on('tiktok.com')) return VideoPlatform.tiktok;
    if (on('youtube.com') || on('youtu.be')) return VideoPlatform.youtube;
    if (on('facebook.com') || on('fb.watch') || on('fb.com')) return VideoPlatform.facebook;
    if (on('instagram.com') || on('instagr.am')) return VideoPlatform.instagram;

    final path = uri.path.toLowerCase();
    if (_directExtensions.any(path.endsWith)) return VideoPlatform.directMedia;
    return VideoPlatform.unknown;
  }

  /// Rejects localhost, private/link-local ranges and dotless hosts so the
  /// app cannot be steered into probing the user's local network.
  static bool isPublicHost(String host) {
    final h = host.toLowerCase();
    if (h.isEmpty ||
        h == 'localhost' ||
        h.endsWith('.localhost') ||
        h.endsWith('.local') ||
        h.endsWith('.internal') ||
        h.endsWith('.lan') ||
        h.endsWith('.home.arpa')) {
      return false;
    }
    final ip = InternetAddress.tryParse(h);
    if (ip != null) return !_isNonPublicAddress(ip);
    return h.contains('.');
  }

  static bool _isNonPublicAddress(InternetAddress ip) {
    if (ip.isLoopback || ip.isLinkLocal || ip.isMulticast) return true;
    final b = ip.rawAddress;
    if (ip.type == InternetAddressType.IPv4) {
      return b[0] == 0 ||
          b[0] == 10 ||
          (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
          (b[0] == 192 && b[1] == 168) ||
          (b[0] == 100 && b[1] >= 64 && b[1] <= 127) ||
          b[0] >= 224;
    }
    return (b[0] & 0xfe) == 0xfc || b.every((x) => x == 0);
  }

  String? _extractCandidate(String input) {
    for (final raw in input.trim().split(RegExp(r'\s+'))) {
      final token = raw.replaceAll(_trailingPunctuation, '');
      if (token.isEmpty) continue;
      final lower = token.toLowerCase();
      if (lower.startsWith('http://') || lower.startsWith('https://')) return token;
      if (_hostLike.hasMatch(token)) return 'https://$token';
    }
    return null;
  }

  Uri _stripTracking(Uri uri) {
    if (!uri.hasQuery) return uri;
    final kept = <String, List<String>>{
      for (final e in uri.queryParametersAll.entries)
        if (!e.key.toLowerCase().startsWith('utm_') &&
            !_trackingParams.contains(e.key.toLowerCase()))
          e.key: e.value,
    };
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
      queryParameters: kept.isEmpty ? null : kept,
    );
  }
}