// ignore_for_file: require_trailing_commas

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

/* ============================================================
 * EXCEPTIONS
 * ============================================================ */

class ApiWorkConnectException implements Exception {
  ApiWorkConnectException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiWorkConnectException($statusCode): $message';
}

class NetworkException implements Exception {
  final String message;
  final dynamic originalError;

  NetworkException(this.message, [this.originalError]);

  @override
  String toString() => 'NetworkException: $message';
}

/* ============================================================
 * BASE API SERVICE
 * ============================================================ */

class BaseApiService {
  /* ==============================
   * BASE URL NORMALIZATION
   * ============================== */
  static String normalizeBaseUrl(String baseUrl) {
    var url = baseUrl.trim();
    if (url.isEmpty) {
      throw ArgumentError('Base URL cannot be empty');
    }

    url = url.replaceFirstMapped(
      RegExp(r'^(https?):/(?!/)'),
      (match) => '${match[1]}://',
    );

    if (!url.startsWith(RegExp(r'^https?://'))) {
      url = 'https://$url';
    }

    final parsed = Uri.parse(url);
    if (parsed.host.isEmpty) {
      throw ArgumentError('Invalid base URL "$url": missing host');
    }

    return parsed
        .replace(
          pathSegments: parsed.pathSegments.where((s) => s.isNotEmpty).toList(),
        )
        .toString();
  }

  /* ==============================
   * CORE FIELDS
   * ============================== */
  final Uri _baseUri;
  final http.Client _client;
  final bool _enableLogging;

  /// 🔑 Token provider injected from ServiceLocator
  /// SINGLE source of truth for auth
  final String? Function()? tokenProvider;

  static const String _loggerName = 'API';
  final int _maxLogBodyLength = 2000;

  /* ==============================
   * CONSTRUCTOR
   * ============================== */
  BaseApiService({
    required String baseUrl,
    bool enableLogging = false,
    this.tokenProvider,
  })  : _baseUri = Uri.parse(normalizeBaseUrl(baseUrl)),
        _client = http.Client(),
        _enableLogging = enableLogging {
    developer.log(
      '🔧 API initialized',
      name: _loggerName,
      error: {
        'baseUrl': _baseUri.toString(),
        'logging': enableLogging,
      },
    );
  }

  /* ==============================
   * PUBLIC HTTP CLIENT (IMPORTANT)
   * ============================== */
  http.Client get client => _client;

  /* ==============================
   * HEADERS
   * ============================== */
  Map<String, String> headers({
    String? authToken,
    String? businessId,
  }) {
    final map = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (!kIsWeb) {
      map.addAll(const {
        'Cache-Control': 'no-cache, no-store, must-revalidate, private',
        'Pragma': 'no-cache',
        'Expires': '0',
      });
    }

    final resolvedToken = authToken ?? tokenProvider?.call();

    if (resolvedToken != null && resolvedToken.isNotEmpty) {
      final bearer = resolvedToken.startsWith('Bearer ')
          ? resolvedToken
          : 'Bearer $resolvedToken';

      map['Authorization'] = bearer;

      if (_enableLogging) {
        developer.log(
          '🔑 Auth attached: ${bearer.substring(0, math.min(30, bearer.length))}...',
          name: _loggerName,
        );
      }
    }

    if (businessId != null && businessId.isNotEmpty) {
      map['x-business-id'] = businessId;
    }

    return map;
  }

  /* ==============================
   * URI HELPERS
   * ============================== */
  Uri resolve(String path) {
    final trimmed = path.trim();

    if (trimmed.isEmpty) return _baseUri;

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.parse(trimmed);
    }

    final cleaned = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;

    return _baseUri.replace(
      pathSegments: [
        ..._baseUri.pathSegments.where((e) => e.isNotEmpty),
        ...cleaned.split('/').where((e) => e.isNotEmpty),
      ],
    );
  }

  Uri resolveWithQuery(
    String path, {
    Map<String, dynamic>? query,
  }) {
    final uri = resolve(path);
    if (query == null || query.isEmpty) return uri;

    return uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        for (final e in query.entries)
          if (e.value != null) e.key: e.value.toString(),
      },
    );
  }

  /* ==============================
   * RESPONSE DECODERS
   * ============================== */
  Map<String, dynamic> decodeJson(http.Response response) {
    _ensureSuccess(response);

    if (response.body.isEmpty) return const {};

    final decoded = jsonDecode(response.body);

    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is List) return {'data': decoded};

    throw ApiWorkConnectException(
      response.statusCode,
      'Unexpected response type: ${decoded.runtimeType}',
    );
  }

  List<dynamic> decodeJsonList(http.Response response) {
    _ensureSuccess(response);

    if (response.body.isEmpty) return const [];

    final decoded = jsonDecode(response.body);

    if (decoded is List) return decoded;

    if (decoded is Map<String, dynamic>) {
      for (final key in ['data', 'items', 'records', 'list']) {
        final value = decoded[key];
        if (value is List) return value;
      }
    }

    throw ApiWorkConnectException(
      response.statusCode,
      'Unexpected list response type',
    );
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw ApiWorkConnectException(response.statusCode, response.body);
  }

  /* ==============================
   * LOGGING
   * ============================== */
  void logApiCall(
    String method,
    String endpoint, {
    Map<String, dynamic>? requestBody,
    Map<String, String>? headers,
    http.Response? response,
    Object? error,
  }) {
    if (!_enableLogging) return;

    developer.log(
      '$method $endpoint ${response != null ? "(${response.statusCode})" : ""}',
      name: _loggerName,
      error: {
        if (headers != null) 'headers': headers,
        if (requestBody != null)
          'requestBody': _truncate(jsonEncode(requestBody)),
        if (response != null) 'responseBody': _truncate(response.body),
        if (error != null) 'error': error.toString(),
      },
    );
  }

  String _truncate(String text) {
    if (text.length <= _maxLogBodyLength) return text;
    return '${text.substring(0, _maxLogBodyLength)}...';
  }

  /* ==============================
   * HTTP METHODS
   * ============================== */
  Future<http.Response> get(
    dynamic endpoint, {
    Map<String, String>? headers,
  }) async {
    final uri = endpoint is Uri ? endpoint : resolve(endpoint as String);
    final reqHeaders = headers ?? this.headers();

    logApiCall('GET', uri.path, headers: reqHeaders);
    final response = await _client.get(uri, headers: reqHeaders);
    logApiCall('GET', uri.path, response: response);

    return response;
  }

  Future<http.Response> post(
    dynamic endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final uri = endpoint is Uri ? endpoint : resolve(endpoint as String);
    final reqHeaders = headers ?? this.headers();

    logApiCall(
      'POST',
      uri.path,
      headers: reqHeaders,
      requestBody: body,
    );

    final response = await _client.post(
      uri,
      headers: reqHeaders,
      body: body != null ? jsonEncode(body) : null,
    );

    logApiCall('POST', uri.path, response: response);
    return response;
  }

  Future<http.Response> patch(
    dynamic endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final uri = endpoint is Uri ? endpoint : resolve(endpoint as String);
    final reqHeaders = headers ?? this.headers();

    logApiCall(
      'PATCH',
      uri.path,
      headers: reqHeaders,
      requestBody: body,
    );

    final response = await _client.patch(
      uri,
      headers: reqHeaders,
      body: body != null ? jsonEncode(body) : null,
    );

    logApiCall('PATCH', uri.path, response: response);
    return response;
  }

  /* ==============================
   * CLEANUP
   * ============================== */
  void dispose() {
    _client.close();
  }
}
