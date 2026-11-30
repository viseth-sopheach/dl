import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../core/constants/app_constants.dart';
import '../../core/utils/http_status.dart';

final class RemoteHead {
  const RemoteHead({
    required this.statusCode,
    this.contentLength,
    this.contentType,
    this.acceptsRanges = false,
  });

  final int statusCode;
  final int? contentLength;
  final String? contentType;
  final bool acceptsRanges;
}

/// Small network seam so resolvers are testable without real sockets.
abstract interface class HttpFetcher {
  Future<RemoteHead> head(Uri url);
  Future<String> getText(Uri url, {int maxBytes = AppConstants.metadataMaxBytes});
}

final class IoHttpFetcher implements HttpFetcher {
  IoHttpFetcher({HttpClient Function()? clientFactory})
      : _clientFactory = clientFactory ?? _defaultClient;

  final HttpClient Function() _clientFactory;

  static HttpClient _defaultClient() => HttpClient()
    ..connectionTimeout = AppConstants.networkConnectTimeout
    ..userAgent = AppConstants.userAgent;

  @override
  Future<RemoteHead> head(Uri url) async {
    final client = _clientFactory();
    try {
      var result = await _probe(client, 'HEAD', url);
      if (result.statusCode >= 400) {
        // Some servers reject HEAD; ask for a single byte instead.
        result = await _probe(client, 'GET', url, range: 'bytes=0-0');
      }
      if (result.statusCode >= 400) throw failureForHttpStatus(result.statusCode);
      return result;
    } finally {
      client.close(force: true);
    }
  }

  Future<RemoteHead> _probe(HttpClient client, String method, Uri url, {String? range}) async {
    final request = await client.openUrl(method, url).timeout(AppConstants.networkConnectTimeout);
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
    if (range != null) request.headers.set(HttpHeaders.rangeHeader, range);
    final response = await request.close().timeout(AppConstants.networkStallTimeout);
    // Cancel immediately so a server ignoring Range can't stream the whole file.
    await response.listen(null).cancel();

    int? length = response.contentLength >= 0 ? response.contentLength : null;
    final contentRange = response.headers.value(HttpHeaders.contentRangeHeader);
    if (response.statusCode == HttpStatus.partialContent && contentRange != null) {
      final total = int.tryParse(contentRange.split('/').last);
      if (total != null) length = total;
    }
    return RemoteHead(
      statusCode: response.statusCode,
      contentLength: length,
      contentType: response.headers.contentType?.mimeType,
      acceptsRanges: response.statusCode == HttpStatus.partialContent ||
          response.headers.value(HttpHeaders.acceptRangesHeader)?.toLowerCase() == 'bytes',
    );
  }

  @override
  Future<String> getText(Uri url, {int maxBytes = AppConstants.metadataMaxBytes}) async {
    final client = _clientFactory();
    try {
      final request = await client.getUrl(url).timeout(AppConstants.networkConnectTimeout);
      request.headers.set(HttpHeaders.acceptHeader, 'text/html,application/xhtml+xml');
      final response = await request.close().timeout(AppConstants.networkStallTimeout);
      if (response.statusCode >= 400) {
        await response.listen(null).cancel();
        throw failureForHttpStatus(response.statusCode);
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(AppConstants.networkStallTimeout)) {
        builder.add(chunk);
        if (builder.length >= maxBytes) break;
      }
      return utf8.decode(builder.takeBytes(), allowMalformed: true);
    } finally {
      client.close(force: true);
    }
  }
}
