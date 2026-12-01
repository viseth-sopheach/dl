import 'package:flutter_test/flutter_test.dart';
import 'package:vidglass/core/utils/format_utils.dart';

void main() {
  test('formatBytes', () {
    expect(formatBytes(512), '512 B');
    expect(formatBytes(1536), '1.5 KB');
    expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
  });

  test('durations', () {
    expect(formatDuration(const Duration(seconds: 65)), '01:05');
    expect(formatEta(3725), '1:02:05');
  });

  test('formatPercent', () {
    expect(formatPercent(null), '—');
    expect(formatPercent(0.725), '72%');
  });
}
