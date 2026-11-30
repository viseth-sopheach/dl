import 'package:flutter_test/flutter_test.dart';
import 'package:vidglass/core/errors/failure.dart';
import 'package:vidglass/core/errors/result.dart';
import 'package:vidglass/core/utils/url_parser.dart';
import 'package:vidglass/data/models/video_platform.dart';

void main() {
  const parser = UrlParser();

  VideoPlatform platformOf(String input) =>
      (parser.parse(input) as Ok<ParsedUrl>).value.platform;

  test('detects TikTok', () {
    expect(platformOf('https://www.tiktok.com/@user/video/123'), VideoPlatform.tiktok);
    expect(platformOf('https://vm.tiktok.com/ZMabc/'), VideoPlatform.tiktok);
  });

  test('detects YouTube', () {
    expect(platformOf('https://www.youtube.com/watch?v=dQw4w9WgXcQ'), VideoPlatform.youtube);
    expect(platformOf('https://youtu.be/dQw4w9WgXcQ'), VideoPlatform.youtube);
  });

  test('detects Facebook', () {
    expect(platformOf('https://www.facebook.com/watch/?v=1'), VideoPlatform.facebook);
    expect(platformOf('https://fb.watch/abc/'), VideoPlatform.facebook);
  });

  test('detects Instagram', () {
    expect(platformOf('https://www.instagram.com/reel/abc/'), VideoPlatform.instagram);
  });

  test('detects direct media', () {
    expect(platformOf('https://cdn.example.com/a/video.MP4'), VideoPlatform.directMedia);
  });

  test('unknown valid URL is classified unknown', () {
    expect(platformOf('https://example.com/page'), VideoPlatform.unknown);
  });

  test('rejects spoofed hosts', () {
    expect(platformOf('https://tiktok.com.evil.example/x'), VideoPlatform.unknown);
    expect(platformOf('https://nottiktok.com/x'), VideoPlatform.unknown);
  });

  test('invalid input is rejected', () {
    for (final bad in [
      '',
      'hello world',
      'javascript:alert(1)',
      'ftp://example.com/a.mp4',
      'file:///etc/passwd',
      'https://user:pw@example.com/a.mp4',
      'http://localhost/a.mp4',
      'https://192.168.1.5/a.mp4',
      'https://127.0.0.1/a.mp4',
    ]) {
      final result = parser.parse(bad);
      expect(result, isA<Err<ParsedUrl>>(), reason: bad);
      expect((result as Err<ParsedUrl>).failure, isA<InvalidUrlFailure>(), reason: bad);
    }
  });

  test('extracts URL from shared text and upgrades http to https', () {
    final r = parser.parse('Check this out http://youtu.be/abc123!') as Ok<ParsedUrl>;
    expect(r.value.uri.scheme, 'https');
    expect(r.value.uri.host, 'youtu.be');
  });

  test('adds https to scheme-less input', () {
    final r = parser.parse('www.tiktok.com/@a/video/1') as Ok<ParsedUrl>;
    expect(r.value.uri.toString(), startsWith('https://www.tiktok.com'));
  });

  test('strips tracking params and fragments on social URLs only', () {
    final social = parser.parse('https://youtu.be/abc?si=xyz&t=10#frag') as Ok<ParsedUrl>;
    expect(social.value.uri.queryParameters.containsKey('si'), isFalse);
    expect(social.value.uri.queryParameters['t'], '10');
    expect(social.value.uri.hasFragment, isFalse);

    final direct = parser.parse('https://cdn.example.com/v.mp4?si=keep&token=abc') as Ok<ParsedUrl>;
    expect(direct.value.uri.queryParameters['si'], 'keep');
  });
}