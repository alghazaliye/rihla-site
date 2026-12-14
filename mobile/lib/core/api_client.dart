import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

abstract class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureStore implements SecureStore {
  const FlutterSecureStore([
    this._storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
  ]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class ApiException implements Exception {
  ApiException(
    this.message,
    this.status, {
    this.errorCode,
    this.details,
  });

  final String message;
  final int status;
  final String? errorCode;
  final dynamic details;

  String get formattedMessage {
    final buffer = StringBuffer(message);
    if (details is Map) {
      final entries = (details as Map).entries
          .map((e) => e.value is List ? '${e.key}: ${(e.value as List).join("، ")}' : '${e.key}: ${e.value}')
          .where((line) => line.trim().isNotEmpty)
          .toList();
      if (entries.isNotEmpty) {
        buffer.write('\n${entries.join('\n')}');
      }
    } else if (details is List && (details as List).isNotEmpty) {
      buffer.write('\n${(details as List).join('\n')}');
    }
    return buffer.toString();
  }

  @override
  String toString() => formattedMessage;
}

class ApiResponse {
  const ApiResponse({
    required this.statusCode,
    required this.success,
    required this.message,
    required this.data,
    required this.isOtpRequired,
  });

  final int statusCode;
  final bool success;
  final String? message;
  final dynamic data;
  final bool isOtpRequired;
}

class ApiClient {
  ApiClient({
    String? baseUrl,
    http.Client? httpClient,
    SecureStore? secureStore,
    bool? enforceHttpsInRelease,
    this.onUnauthorized,
  })  : baseUrl = (baseUrl ??
                const String.fromEnvironment(
                  'RIHLA_API_BASE_URL',
                  defaultValue: 'http://100.88.166.4:8081/rihla-site/api/v1/index.php',
                ))
            .trim(),
        _client = httpClient ?? http.Client(),
        _store = secureStore ?? const FlutterSecureStore(),
        _enforceHttpsInRelease = enforceHttpsInRelease ?? kReleaseMode;

  static const _tokenKey = 'rihla_bearer_token';
  static const _legacyTokenKey = 'rihla_token';
  static const _csrfKey = 'rihla_csrf_token';
  static const _cookieKey = 'rihla_session_cookies';
  static const _mutatingMethods = {'POST', 'PUT', 'PATCH', 'DELETE'};

  final String baseUrl;
  final http.Client _client;
  final SecureStore _store;
  final bool _enforceHttpsInRelease;
  final VoidCallback? onUnauthorized;

  final Map<String, String> _cookies = <String, String>{};
  String? csrf;
  String? _bearerToken;
  bool _hydrated = false;

  @visibleForTesting
  Map<String, String> get cookiesSnapshot => Map.unmodifiable(_cookies);

  Future<void> _hydrateIfNeeded() async {
    if (_hydrated) return;
    _hydrated = true;
    _bearerToken = await _store.read(_tokenKey) ?? await _store.read(_legacyTokenKey);
    csrf = await _store.read(_csrfKey);
    final rawCookies = await _store.read(_cookieKey);
    if (rawCookies != null && rawCookies.trim().isNotEmpty) {
      for (final part in rawCookies.split(';')) {
        final idx = part.indexOf('=');
        if (idx > 0) {
          final name = part.substring(0, idx).trim();
          final value = part.substring(idx + 1).trim();
          if (name.isNotEmpty) {
            _cookies[name] = value;
          }
        }
      }
    }
  }

  Uri buildRouteUri(String route, [Map<String, dynamic>? query]) {
    final parsed = Uri.parse(baseUrl);
    if (_enforceHttpsInRelease && parsed.scheme.toLowerCase() != 'https') {
      throw ApiException(
        'يجب استخدام رابط HTTPS آمن في نسخة الإنتاج.',
        0,
        errorCode: 'HTTPS_REQUIRED',
      );
    }
    final cleanRoute = route.startsWith('/') ? route.substring(1) : route;
    final params = <String, String>{'route': cleanRoute};
    if (query != null) {
      for (final entry in query.entries) {
        if (entry.key == 'route' || entry.value == null) continue;
        final text = '${entry.value}'.trim();
        if (text.isNotEmpty) {
          params[entry.key] = text;
        }
      }
    }
    return parsed.replace(queryParameters: params);
  }

  Future<ApiResponse> requestEnvelope(
    String route, {
    String method = 'GET',
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    bool auth = false,
  }) {
    return _sendEnvelope(
      route,
      method: method,
      body: body,
      query: query,
      auth: auth,
      allowCsrfRetry: true,
    );
  }

  Future<ApiResponse> _sendEnvelope(
    String route, {
    required String method,
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    required bool auth,
    required bool allowCsrfRetry,
  }) async {
    await _hydrateIfNeeded();

    final upperMethod = method.toUpperCase();
    final cleanRoute = route.startsWith('/') ? route.substring(1) : route;
    final uri = buildRouteUri(cleanRoute, query);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    if (_bearerToken != null && _bearerToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_bearerToken';
    } else if (auth && _cookies.isEmpty) {
      throw ApiException(
        'يرجى تسجيل الدخول للمتابعة.',
        401,
        errorCode: 'AUTH_REQUIRED',
      );
    }

    if (_mutatingMethods.contains(upperMethod) && csrf != null && csrf!.isNotEmpty) {
      headers['X-CSRF-Token'] = csrf!;
    }

    if (_cookies.isNotEmpty) {
      headers['Cookie'] = _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');
    }

    final req = http.Request(upperMethod, uri)..headers.addAll(headers);
    if (body != null) {
      req.body = jsonEncode(body);
    }

    late http.StreamedResponse streamed;
    try {
      streamed = await _client.send(req).timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw ApiException(
        'انتهت مهلة الاتصال بالخادم. تحقق من اتصال الشبكة أو Tailscale.',
        408,
        errorCode: 'TIMEOUT',
      );
    } catch (_) {
      throw ApiException(
        'تعذر الاتصال بالخادم. تأكد من تشغيل السيرفر والاتصال بالشبكة الصحيحة.',
        0,
        errorCode: 'NETWORK_ERROR',
      );
    }

    await _captureResponseCookies(streamed.headers);
    final headerCsrf = streamed.headers['x-csrf-token'];
    if (headerCsrf != null && headerCsrf.trim().isNotEmpty) {
      await _saveCsrf(headerCsrf.trim());
    }

    final raw = await streamed.stream.bytesToString();
    dynamic decoded;
    if (raw.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } catch (_) {
        throw ApiException(
          'تعذر قراءة استجابة الخادم.',
          streamed.statusCode,
          errorCode: 'INVALID_JSON',
        );
      }
    }

    final Map<String, dynamic>? root =
        decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    final dynamic data = root != null ? root['data'] : decoded;
    final bool hasSuccessFlag = root != null && root['success'] == true;
    final String? serverMessage = root?['message']?.toString();
    final String? errorCode =
        (root?['error_code'] ?? root?['code'])?.toString();
    final dynamic details = root?['details'] ?? root?['errors'];

    if (data is Map && data['csrf_token'] != null) {
      await _saveCsrf(data['csrf_token'].toString());
    } else if (root != null && root['csrf_token'] != null) {
      await _saveCsrf(root['csrf_token'].toString());
    }

    final bool otpRequired = streamed.statusCode == 202 ||
        (data is Map && data['otp_required'] == true) ||
        (root != null && root['otp_required'] == true);

    if (streamed.statusCode == 202 ||
        (streamed.statusCode >= 200 &&
            streamed.statusCode < 300 &&
            (hasSuccessFlag || otpRequired))) {
      return ApiResponse(
        statusCode: streamed.statusCode,
        success: hasSuccessFlag || streamed.statusCode == 202,
        message: serverMessage,
        data: data,
        isOtpRequired: otpRequired,
      );
    }

    if (streamed.statusCode == 403 &&
        allowCsrfRetry &&
        cleanRoute != 'health' &&
        (errorCode?.toUpperCase() == 'CSRF_VALIDATION_FAILED')) {
      try {
        await _sendEnvelope(
          'health',
          method: 'GET',
          auth: false,
          allowCsrfRetry: false,
        );
      } catch (_) {
        // Fall through to 403 error if health refresh fails.
      }
      return _sendEnvelope(
        cleanRoute,
        method: upperMethod,
        body: body,
        query: query,
        auth: auth,
        allowCsrfRetry: false,
      );
    }

    if (streamed.statusCode == 401) {
      await clearToken();
      onUnauthorized?.call();
      throw ApiException(
        serverMessage ?? 'انتهت جلسة الدخول أو البيانات غير صحيحة.',
        401,
        errorCode: errorCode ?? 'UNAUTHORIZED',
        details: details,
      );
    }

    if (streamed.statusCode == 403) {
      throw ApiException(
        serverMessage ?? 'تم رفض الطلب أمنيًا (تحقق من الجلسة ورمز CSRF أو الصلاحيات).',
        403,
        errorCode: errorCode ?? 'FORBIDDEN',
        details: details,
      );
    }

    if (streamed.statusCode == 415 || streamed.statusCode == 422) {
      throw ApiException(
        serverMessage ?? 'يرجى التحقق من صحة البيانات المدخلة.',
        streamed.statusCode,
        errorCode: errorCode ?? 'VALIDATION_ERROR',
        details: details,
      );
    }

    if (streamed.statusCode == 429) {
      throw ApiException(
        serverMessage ?? 'تم تجاوز الحد المسموح من المحاولات. يرجى الانتظار والمحاولة لاحقًا.',
        429,
        errorCode: errorCode ?? 'RATE_LIMITED',
        details: details,
      );
    }

    throw ApiException(
      serverMessage ?? 'تعذر تنفيذ الطلب على الخادم.',
      streamed.statusCode,
      errorCode: errorCode,
      details: details,
    );
  }

  Future<dynamic> request(
    String route, {
    String method = 'GET',
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    bool auth = false,
  }) async {
    final res = await requestEnvelope(
      route,
      method: method,
      body: body,
      query: query,
      auth: auth,
    );
    return res.data;
  }

  Future<void> saveToken(String token) async {
    await _hydrateIfNeeded();
    _bearerToken = token;
    await _store.write(_tokenKey, token);
  }

  Future<String?> readToken() async {
    await _hydrateIfNeeded();
    return _bearerToken;
  }

  Future<void> clearToken() async {
    _bearerToken = null;
    await _store.delete(_tokenKey);
    await _store.delete(_legacyTokenKey);
  }

  Future<void> clearSession() async {
    _bearerToken = null;
    csrf = null;
    _cookies.clear();
    await _store.delete(_tokenKey);
    await _store.delete(_legacyTokenKey);
    await _store.delete(_csrfKey);
    await _store.delete(_cookieKey);
  }

  Future<bool> hasToken() async {
    await _hydrateIfNeeded();
    return _bearerToken != null && _bearerToken!.isNotEmpty;
  }

  Future<void> _saveCsrf(String value) async {
    csrf = value;
    await _store.write(_csrfKey, value);
  }

  Future<void> _captureResponseCookies(Map<String, String> headers) async {
    final rawSetCookie = headers['set-cookie'];
    if (rawSetCookie == null || rawSetCookie.trim().isEmpty) return;

    final entries = _splitSetCookieHeader(rawSetCookie);
    var changed = false;
    for (final cookieLine in entries) {
      final firstSegment = cookieLine.split(';').first.trim();
      final eqIdx = firstSegment.indexOf('=');
      if (eqIdx <= 0) continue;
      final name = firstSegment.substring(0, eqIdx).trim();
      final value = firstSegment.substring(eqIdx + 1).trim();
      if (name.isEmpty) continue;
      if (value.isEmpty || value == 'deleted') {
        _cookies.remove(name);
      } else {
        _cookies[name] = value;
      }
      changed = true;
    }

    if (changed) {
      final serialized = _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');
      if (serialized.isEmpty) {
        await _store.delete(_cookieKey);
      } else {
        await _store.write(_cookieKey, serialized);
      }
    }
  }

  static List<String> _splitSetCookieHeader(String header) {
    // package:http joins multiple Set-Cookie headers with ", ".
    // Dates in Expires=Thu, 01 Jan ... also contain ", ", so only split on ", "
    // when followed by a cookie name=value token (excluding Expires=... attribute).
    final pattern = RegExp(r',\s*(?=[A-Za-z0-9_\-.]+=)');
    return header.split(pattern);
  }
}
