import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vidglass/core/utils/file_name.dart';
import 'package:vidglass/services/storage/local_storage_service.dart';
import 'package:vidglass/services/video/open_graph_parser.dart';

void main() {
  group('sanitizeFileName', () {
    test('removes illegal characters and trims', () {
      expect(sanitizeFileName(' a/b\\c:d*e?f"g<h>i|j '), 'a b c d e f g h i j');
    });
    test('falls back when empty', () => expect(sanitizeFileName('...'), 'video'));
    test('limits length', () => expect(sanitizeFileName('a' * 200).length, 80));
  });

  group('OpenGraphParser', () {
    test('parses property/name metas and decodes entities', () {
      final meta = OpenGraphParser.parse('''
        <html><head>
          <meta property="og:title" content="Tom &amp; Jerry &#39;s">
          <meta content="https://cdn.example.com/v.mp4" property="og:video:secure_url"/>
          <meta name="video:duration" content="42">
        </head><body><meta property="og:ignored" content="x"></body></html>''');
      expect(meta['og:title'], "Tom & Jerry 's");
      expect(meta['og:video:secure_url'], 'https://cdn.example.com/v.mp4');
      expect(meta['video:duration'], '42');
      expect(meta.containsKey('og:ignored'), isFalse);
    });
  });

  group('LocalStorageService', () {
    late Directory root;
    late LocalStorageService storage;

    setUp(() {
      root = Directory.systemTemp.createTempSync('vidglass_storage_');
      storage = LocalStorageService(
        documents: () async => Directory('${root.path}/docs'),
        temporary: () async => Directory('${root.path}/tmp'),
      );
    });

    tearDown(() => root.deleteSync(recursive: true));

    test('reserves unique final paths', () async {
      final a = await storage.reserveFinalPath(title: 'My Video', extension: 'mp4');
      final b = await storage.reserveFinalPath(title: 'My Video', extension: 'mp4');
      expect(a, isNot(b));
      expect(b, contains('(1)'));
    });

    test('temp files are per task and clearable', () async {
      final p0 = await storage.tempPartPath('task1', 0);
      final p1 = await storage.tempPartPath('task2', 0);
      File(p0).writeAsBytesSync([1, 2, 3]);
      File(p1).writeAsBytesSync([1, 2]);

      await storage.deleteTempFiles('task1');
      expect(await storage.exists(p0), isFalse);

      expect(await storage.clearTemp(keepTaskIds: {'task2'}), 0);
      expect(await storage.clearTemp(), 2);
    });

    test('rejects unsafe task ids', () async {
      expect(() => storage.tempPartPath('../evil', 0), throwsA(anything));
    });
  });
}