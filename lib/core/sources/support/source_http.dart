import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// The browser identity every ported source expects.
const String kSourceUserAgent =
    'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

/// Shared HTTP configuration plus one client per source family.
///
/// Every client keeps the browser user agent and Arabic language preference
/// the upstream services expect; per-source headers (referer, origin, accept)
/// are added by the callers that publish them.
abstract final class SourceHttp {
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Short-lived client used to probe playlists and file hosts.
  static const Duration mediaConnectTimeout = Duration(seconds: 4);
  static const Duration mediaReceiveTimeout = Duration(seconds: 8);

  /// JSON catalogue client (search indexes and document stores).
  static Dio jsonClient({Map<String, String> headers = const {}}) => _build(
    ResponseType.json,
    headers: <String, String>{'Accept': 'application/json, text/plain, */*'}
      ..addAll(headers),
  );

  /// Plain-text client for envelope-encoded catalogue endpoints.
  static Dio textClient({Map<String, String> headers = const {}}) => _build(
    ResponseType.plain,
    headers: <String, String>{'Accept': 'application/json, text/plain, */*'}
      ..addAll(headers),
  );

  /// Client used by the video extractors: short timeouts, redirects followed.
  static Dio mediaClient() => _tuned(
    Dio(
      BaseOptions(
        connectTimeout: mediaConnectTimeout,
        receiveTimeout: mediaReceiveTimeout,
        followRedirects: true,
        maxRedirects: 5,
        headers: <String, String>{'User-Agent': kSourceUserAgent},
        responseType: ResponseType.plain,
        validateStatus: (int? status) => status != null && status < 400,
      ),
    ),
  );

  /// Keeps the socket open between calls and lets the platform inflate gzip,
  /// so repeated catalogue requests skip a handshake and a re-download.
  static Dio _tuned(Dio dio) {
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final HttpClient client = HttpClient();
        client.autoUncompress = true;
        client.idleTimeout = const Duration(seconds: 20);
        return client;
      },
    );
    return dio;
  }

  static Dio _build(
    ResponseType responseType, {
    required Map<String, String> headers,
  }) => _tuned(
    Dio(
      BaseOptions(
        connectTimeout: connectTimeout,
        sendTimeout: sendTimeout,
        receiveTimeout: receiveTimeout,
        headers: <String, String>{
          'User-Agent': kSourceUserAgent,
          'Accept-Language': 'ar,en;q=0.8',
          ...headers,
        },
        responseType: responseType,
        validateStatus: (int? status) => status != null && status < 500,
      ),
    ),
  );
}
