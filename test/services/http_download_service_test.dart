import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vidglass/core/errors/failure.dart';
import 'package:vidglass/services/downloader/download_service.dart';
import 'package:vidglass/services/downloader/http_download_service.dart';

void main() {
  late HttpServer server;
  late Directory dir;
  final payload = List<int>.generate(300000, (i) => i % 251);

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('vidglass_http_');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    unawaited(() async {
      await for (final req in server) {
        if (req.uri.path == '/missing') {
          req.response.statusCode = 404;
          await req.response.close();
          continue;
        }
        final range = req.headers.value(HttpHeaders.rangeHeader);
        if (range != null) {
          final start = int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)!.group(1)!);
          req.response
            ..statusCode = 206
            ..headers.set(HttpHeaders.contentRangeHeader,
                'bytes $start-${payload.length - 1}/${payload.length}')
            ..contentLength = payload.length - start
            ..add(payload.sublist(start));
        } else {
          req.response
            ..contentLength = payload.length
            ..add(payload);
        }
        await req.response.close();
      }
    }());
  });

  tearDown(() async {
    await server.close(force: true);
    dir.deleteSync(recursive: true);
  });

  Uri url(String path) => Uri.parse('http://${server.address.host}:${server.port}$path');

  test('downloads a full file', () async {
    final dest = '${dir.path}/full.bin';
    final progress = await HttpDownloadService()
        .download(TransferRequest(url: url('/v'), destinationPath: dest), TransferController())
        .toList();

    expect(File(dest).readAsBytesSync(), payload);
    expect(progress.last.receivedBytes, payload.length);
    expect(progress.last.totalBytes, payload.length);
  });

  test('resumes from a partial file', () async {
    final dest = '${dir.path}/resume.bin';
    File(dest).writeAsBytesSync(payload.sublist(0, 1000));

    await HttpDownloadService()
        .download(
          TransferRequest(url: url('/v'), destinationPath: dest, resumeFrom: 1000),
          TransferController(),
        )
        .toList();

    expect(File(dest).readAsBytesSync(), payload);
  });

  test('maps 404 to DownloadUnavailableFailure', () {
    expect(
      HttpDownloadService()
          .download(
            TransferRequest(url: url('/missing'), destinationPath: '${dir.path}/x.bin'),
            TransferController(),
          )
          .toList(),
      throwsA(isA<DownloadUnavailableFailure>()),
    );
  });

  test('a pre-stopped controller transfers nothing', () async {
    final controller = TransferController()..stop(TransferStopReason.pause);
    final dest = '${dir.path}/stopped.bin';
    await HttpDownloadService()
        .download(TransferRequest(url: url('/v'), destinationPath: dest), controller)
        .toList();
    expect(File(dest).existsSync(), isFalse);
  });
}