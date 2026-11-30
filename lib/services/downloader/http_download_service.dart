import 'dart:async';
import 'dart:io';

import '../../core/constants/app_constants.dart';
import '../../core/errors/failure.dart';
import '../../core/errors/result.dart';
import '../../core/utils/http_status.dart';
import 'download_service.dart';

/// Streams the response to disk chunk by chunk. Each write is awaited, which
/// pauses the socket, so memory stays bounded by one network chunk.
final class HttpDownloadService implements DownloadService {
  HttpDownloadService({HttpClient Function()? clientFactory})
      : _clientFactory = clientFactory ?? _defaultClient;

  final HttpClient Function() _clientFactory;

  static HttpClient _defaultClient() => HttpClient()
    ..connectionTimeout = AppConstants.networkConnectTimeout
    ..userAgent = AppConstants.userAgent;

  static final _contentRange = RegExp(r'bytes (\d+)-(\d+)/(\d+|\*)');

  @override
  Stream<TransferProgress> download(TransferRequest request, TransferController controller) {
    final out = StreamController<TransferProgress>();
    unawaited(_run(request, controller, out));
    return out.stream;
  }

  Future<void> _run(
    TransferRequest request,
    TransferController controller,
    StreamController<TransferProgress> out,
  ) async {
    try {
      await _transfer(request, controller, out, resumeFrom: request.resumeFrom, allowRestart: true);
    } on Object catch (e, st) {
      // Aborting a connection on pause/cancel surfaces as an exception; ignore it.
      if (!controller.isStopped) out.addError(failureFromException(e), st);
    } finally {
      await out.close();
    }
  }

  Future<void> _transfer(
    TransferRequest request,
    TransferController controller,
    StreamController<TransferProgress> out, {
    required int resumeFrom,
    required bool allowRestart,
  }) async {
    if (controller.isStopped) return;
    final client = _clientFactory();
    RandomAccessFile? file;
    try {
      final httpRequest = await client.getUrl(request.url).timeout(AppConstants.networkConnectTimeout);
      controller.onStop(httpRequest.abort);
      httpRequest.headers
        ..set(HttpHeaders.acceptEncodingHeader, 'identity')
        ..set(HttpHeaders.acceptHeader, '*/*');
      if (resumeFrom > 0) httpRequest.headers.set(HttpHeaders.rangeHeader, 'bytes=$resumeFrom-');

      final response = await httpRequest.close().timeout(AppConstants.networkStallTimeout);
      final status = response.statusCode;

      if (status == HttpStatus.requestedRangeNotSatisfiable && resumeFrom > 0 && allowRestart) {
        await response.listen(null).cancel();
        await _deleteQuietly(request.destinationPath);
        client.close(force: true);
        await _transfer(request, controller, out, resumeFrom: 0, allowRestart: false);
        return;
      }
      if (status != HttpStatus.ok && status != HttpStatus.partialContent) {
        await response.listen(null).cancel();
        throw failureForHttpStatus(status);
      }

      final isPartial = status == HttpStatus.partialContent;
      final offset = isPartial ? resumeFrom : 0;
      int? total;
      if (isPartial) {
        final match = _contentRange.firstMatch(response.headers.value(HttpHeaders.contentRangeHeader) ?? '');
        if (match != null && int.parse(match.group(1)!) != resumeFrom) {
          await response.listen(null).cancel();
          throw const DownloadUnavailableFailure(cause: 'range mismatch');
        }
        total = int.tryParse(match?.group(3) ?? '') ??
            (response.contentLength >= 0 ? offset + response.contentLength : null);
      } else if (response.contentLength >= 0) {
        total = response.contentLength;
      }

      final target = File(request.destinationPath);
      await target.parent.create(recursive: true);
      file = await target.open(mode: offset > 0 ? FileMode.append : FileMode.write);

      var received = offset;
      var windowBytes = 0;
      var speed = 0.0;
      var lastEmitMs = 0;
      final clock = Stopwatch()..start();
      final intervalMs = AppConstants.progressEmitInterval.inMilliseconds;

      await for (final chunk in response.timeout(AppConstants.networkStallTimeout)) {
        if (controller.isStopped) break;
        await file.writeFrom(chunk);
        received += chunk.length;
        windowBytes += chunk.length;
        final elapsed = clock.elapsedMilliseconds - lastEmitMs;
        if (elapsed >= intervalMs) {
          final instant = windowBytes * 1000 / elapsed;
          speed = speed == 0 ? instant : speed * 0.7 + instant * 0.3;
          out.add(TransferProgress(receivedBytes: received, totalBytes: total, bytesPerSecond: speed));
          lastEmitMs = clock.elapsedMilliseconds;
          windowBytes = 0;
        }
      }

      out.add(TransferProgress(receivedBytes: received, totalBytes: total, bytesPerSecond: speed));
      if (controller.isStopped) return;
      if (total != null && received != total) {
        throw const NetworkFailure(cause: 'incomplete transfer');
      }
    } finally {
      await file?.close();
      client.close(force: true);
    }
  }

  Future<void> _deleteQuietly(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } on FileSystemException {
      // Best effort: the retry will truncate the file anyway.
    }
  }
}