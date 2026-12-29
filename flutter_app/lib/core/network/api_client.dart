import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../config/network_config.dart';
import '../security/secure_session_store.dart';
import 'api_error.dart';

/// Dio HTTP client aligned with `https://hayyansaffer.mihosting.site/api/v1/index.php?route=...`
/// preserving Bearer auth, encrypted cookies, CSRF capture/retry (never replaying
/// booking/payment writes), and shared-hosting WAF HTML challenge detection.
class ApiClient {
  ApiClient({required this.storage, Dio? dio, String? baseUrlOverride})
    : _baseUrl = NetworkConfig.sanitizeBaseUrl(baseUrlOverride),
      _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: NetworkConfig.sanitizeBaseUrl(baseUrlOverride),
              connectTimeout: NetworkConfig.connectTimeout,
              receiveTimeout: NetworkConfig.receiveTimeout,
              sendTimeout: NetworkConfig.sendTimeout,
              headers: const {'Accept': 'application/json'},
              responseType: ResponseType.plain,
              validateStatus: (status) => status != null && status < 600,
            ),
          ) {
    _dio.interceptors.add(_HayyaInterceptor(storage: storage, dio: _dio));
  }

  final SessionStorage storage;
  final Dio _dio;
  final String _baseUrl;

  String get baseUrl => _baseUrl;

  void applyTimeouts({int? connectSeconds, int? responseSeconds}) {
    if (connectSeconds != null && connectSeconds > 0) {
      _dio.options.connectTimeout = Duration(
        seconds: connectSeconds.clamp(5, 90),
      );
    }
    if (responseSeconds != null && responseSeconds > 0) {
      final d = Duration(seconds: responseSeconds.clamp(5, 120));
      _dio.options.receiveTimeout = d;
      _dio.options.sendTimeout = d;
    }
  }

  Future<ApiResult<Map<String, dynamic>>> getRoute(
    String route, {
    Map<String, dynamic>? query,
  }) => _send(method: 'GET', route: route, query: query);

  Future<ApiResult<Map<String, dynamic>>> postRoute(
    String route, {
    Object? body,
    Map<String, dynamic>? query,
    bool isMultipart = false,
  }) => _send(
    method: 'POST',
    route: route,
    body: body,
    query: query,
    isMultipart: isMultipart,
  );

  Future<ApiResult<Map<String, dynamic>>> putRoute(
    String route, {
    Object? body,
    Map<String, dynamic>? query,
  }) => _send(method: 'PUT', route: route, body: body, query: query);

  Future<ApiResult<Map<String, dynamic>>> deleteRoute(
    String route, {
    Map<String, dynamic>? query,
  }) => _send(method: 'DELETE', route: route, query: query);

  static bool isSafeForCsrfRetry(String method, String route) {
    final upper = method.toUpperCase();
    if (upper == 'GET' || upper == 'HEAD') return true;
    final norm = route.trim().replaceFirst(RegExp('^/+'), '').toLowerCase();
    if (norm == 'bookings') return false;
    if (norm.contains('/payments/')) return false;
    return true;
  }

  Future<ApiResult<Map<String, dynamic>>> _send({
    required String method,
    required String route,
    Object? body,
    Map<String, dynamic>? query,
    bool isMultipart = false,
  }) async {
    try {
      final cleanRoute = route.trim().replaceFirst(RegExp('^/+'), '');
      final params = <String, dynamic>{
        'route': cleanRoute,
        if (query != null)
          ...query.entries
              .where((e) => e.value != null && e.value.toString().isNotEmpty)
              .fold<Map<String, dynamic>>({}, (acc, e) {
                acc[e.key] = e.value;
                return acc;
              }),
      };

      final response = await _dio.request<String>(
        'index.php',
        queryParameters: params,
        data: body,
        options: Options(
          method: method,
          contentType: isMultipart
              ? 'multipart/form-data'
              : (body != null ? Headers.jsonContentType : null),
          extra: {'hayya_route': cleanRoute},
        ),
      );

      return _parseEnvelope(response);
    } on HostingSecurityChallengeException {
      return ApiResult.failure(
        const ApiError(
          type: ApiErrorType.rateLimited,
          code: 'WAF_CHALLENGE',
          message: 'يخضع الاتصال حاليًا للتحقق الأمني من الاستضافة. يرجى الانتظار قليلًا ثم إعادة المحاولة.',
        ),
      );
    } on DioException catch (e) {
      return ApiResult.failure(_mapDioError(e));
    } catch (_) {
      return ApiResult.failure(
        const ApiError(
          type: ApiErrorType.unknown,
          message: 'حدث خطأ غير متوقع. يرجى المحاولة مجددًا.',
        ),
      );
    }
  }

  ApiResult<Map<String, dynamic>> _parseEnvelope(Response<String> response) {
    final status = response.statusCode ?? 0;
    final raw = response.data ?? '';

    final contentType = response.headers.value(Headers.contentTypeHeader) ?? '';
    if (contentType.toLowerCase().contains('text/html') &&
        (raw.contains('Security Check Required') ||
            raw.contains('405 Not Allowed') ||
            raw.toLowerCase().contains('nginx'))) {
      return ApiResult.failure(
        ApiError(
          type: ApiErrorType.rateLimited,
          httpStatus: status,
          code: 'WAF_CHALLENGE',
          message: 'يخضع الاتصال حاليًا للتحقق الأمني من الاستضافة. يرجى الانتظار قليلًا ثم إعادة المحاولة.',
        ),
      );
    }

    Map<String, dynamic> decoded = {};
    var malformedJson = false;
    if (raw.trim().isNotEmpty) {
      try {
        final obj = jsonDecode(raw);
        if (obj is Map<String, dynamic>) {
          decoded = obj;
        } else {
          malformedJson = true;
        }
      } catch (_) {
        malformedJson = true;
        if (status >= 400) {
          return ApiResult.failure(_mapHttpStatus(status, decoded));
        }
      }
    }

    if (malformedJson) {
      return ApiResult.failure(
        ApiError(
          type: ApiErrorType.serverError,
          httpStatus: status,
          message: 'استجابة الخادم ليست بتنسيق JSON صالح.',
        ),
      );
    }

    if (status >= 200 && status < 300) {
      final successFlag = decoded['success'];
      if (successFlag == false) {
        return ApiResult.failure(_mapServerError(status, decoded));
      }
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        return ApiResult.success({
          ...data,
          '_http_status': status,
          if (decoded['message'] != null) '_message': decoded['message'],
        });
      }
      return ApiResult.success({...decoded, '_http_status': status});
    }

    return ApiResult.failure(_mapHttpStatus(status, decoded));
  }

  ApiError _mapServerError(int status, Map<String, dynamic> body) {
    final code = (body['error_code'] ?? body['code'] ?? '')
        .toString()
        .toUpperCase();
    final msg = (body['message'] ?? '').toString().trim();
    final details = body['details'] is Map
        ? Map<String, dynamic>.from(body['details'] as Map)
        : const <String, dynamic>{};
    if (code == 'SEAT_CONFLICT' || code == 'SEAT_NOT_AVAILABLE') {
      return ApiError(
        type: ApiErrorType.seatConflict,
        httpStatus: status,
        code: code,
        message: msg.isNotEmpty ? msg : 'تعذر حجز أحد المقاعد المختارة لأن مستخدمًا آخر سبقك إليه. تم تحديث الخريطة.',
        details: details,
      );
    }
    return ApiError(
      type: ApiErrorType.validation,
      httpStatus: status,
      code: code,
      message: msg.isNotEmpty ? msg : 'تعذر إتمام الطلب.',
      details: details,
    );
  }

  ApiError _mapHttpStatus(int status, Map<String, dynamic> body) {
    final code = (body['error_code'] ?? body['code'] ?? '')
        .toString()
        .toUpperCase();
    final msg = (body['message'] ?? '').toString().trim();
    final rawErrors = body['errors'];
    final fieldErrors = <String, String>{};
    if (rawErrors is Map) {
      rawErrors.forEach((k, v) {
        fieldErrors[k.toString()] = v.toString();
      });
    }
    final details = body['details'] is Map
        ? Map<String, dynamic>.from(body['details'] as Map)
        : const <String, dynamic>{};

    if (code == 'SEAT_CONFLICT' || code == 'SEAT_NOT_AVAILABLE') {
      return ApiError(
        type: ApiErrorType.seatConflict,
        httpStatus: status,
        code: code,
        message: msg.isNotEmpty
            ? msg
            : 'تعذر حجز أحد المقاعد المختارة لأن مستخدمًا آخر سبقك إليه.',
        details: details,
      );
    }

    switch (status) {
      case 400:
      case 422:
        return ApiError(
          type: ApiErrorType.validation,
          httpStatus: status,
          code: code,
          message: msg.isNotEmpty ? msg : 'يرجى التحقق من البيانات المدخلة.',
          fieldErrors: fieldErrors,
          details: details,
        );
      case 401:
        return ApiError(
          type: ApiErrorType.sessionExpired,
          httpStatus: status,
          code: code,
          message: msg.isNotEmpty
              ? msg
              : 'انتهت صلاحية الجلسة. يرجى تسجيل الدخول للمتابعة.',
          details: details,
        );
      case 403:
        return ApiError(
          type: ApiErrorType.forbidden,
          httpStatus: status,
          code: code,
          message: msg.isNotEmpty ? msg : 'ليس لديك صلاحية لتنفيذ هذا الإجراء.',
          details: details,
        );
      case 404:
        return ApiError(
          type: ApiErrorType.notFound,
          httpStatus: status,
          code: code,
          message: msg.isNotEmpty ? msg : 'العنصر المطلوب غير موجود.',
          details: details,
        );
      case 409:
        return ApiError(
          type: ApiErrorType.conflict,
          httpStatus: status,
          code: code,
          message: msg.isNotEmpty ? msg : 'يوجد تعارض مع حالة الطلب الحالية.',
          details: details,
        );
      case 429:
        return ApiError(
          type: ApiErrorType.rateLimited,
          httpStatus: status,
          code: code,
          message: msg.isNotEmpty
              ? msg
              : 'عدد كبير من الطلبات. يرجى الانتظار قليلًا ثم المحاولة مجددًا.',
          details: details,
        );
      default:
        return ApiError(
          type: ApiErrorType.serverError,
          httpStatus: status,
          code: code,
          message: msg.isNotEmpty
              ? msg
              : 'حدث خطأ في الخادم. يرجى المحاولة لاحقًا.',
          details: details,
        );
    }
  }

  ApiError _mapDioError(DioException e) {
    if (e.error is HostingSecurityChallengeException) {
      return const ApiError(
        type: ApiErrorType.rateLimited,
        code: 'WAF_CHALLENGE',
        message: 'يخضع الاتصال حاليًا للتحقق الأمني من الاستضافة. يرجى الانتظار قليلًا ثم إعادة المحاولة.',
      );
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiError(
          type: ApiErrorType.timeout,
          message: 'انتهت مهلة الاتصال بالخادم. يرجى التحقق قبل إعادة الإرسال.',
        );
      case DioExceptionType.connectionError:
      case DioExceptionType.badCertificate:
        return const ApiError(
          type: ApiErrorType.networkUnavailable,
          message: 'تعذر الاتصال الآمن بالخادم أو انقطع الإنترنت.',
        );
      default:
        if (e.error is SocketException) {
          return const ApiError(
            type: ApiErrorType.networkUnavailable,
            message: 'لا يوجد اتصال بالإنترنت. تحقق من الشبكة وحاول مجددًا.',
          );
        }
        return const ApiError(
          type: ApiErrorType.unknown,
          message: 'تعذر إتمام الاتصال بالخادم.',
        );
    }
  }
}

class _HayyaInterceptor extends Interceptor {
  _HayyaInterceptor({required this.storage, required this.dio});

  final SessionStorage storage;
  final Dio dio;
  static final _csrfRegex = RegExp(r'"csrf_token"\s*:\s*"([^"]+)"');
  static const _mutating = {'POST', 'PUT', 'PATCH', 'DELETE'};

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final bearer = await storage.getBearerToken();
    final csrf = await storage.getCsrfToken();
    final cookie = await storage.getCookieHeader();
    final deviceId = await storage.getDeviceIdentifier();

    options.headers['Accept'] = 'application/json';
    options.headers['X-Device-Id'] = deviceId;
    if (bearer != null && bearer.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $bearer';
    }
    if (cookie != null && cookie.isNotEmpty) {
      options.headers['Cookie'] = cookie;
    }
    if (_mutating.contains(options.method.toUpperCase()) &&
        csrf != null &&
        csrf.isNotEmpty) {
      options.headers['X-CSRF-Token'] = csrf;
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    await _saveCookies(response.headers['set-cookie']);
    final rawBody = response.data?.toString() ?? '';
    final ct = (response.headers.value(Headers.contentTypeHeader) ?? '')
        .toLowerCase();

    if (ct.contains('text/html') &&
        (rawBody.contains('Security Check Required') ||
            rawBody.contains('405 Not Allowed') ||
            rawBody.toLowerCase().contains('nginx'))) {
      handler.reject(
        DioException(
          requestOptions: response.requestOptions,
          response: response,
          error: HostingSecurityChallengeException(
            'Hosting security challenge',
            statusCode: response.statusCode,
          ),
        ),
      );
      return;
    }

    await _captureCsrf(response, rawBody);

    final route = (response.requestOptions.extra['hayya_route'] ?? '')
        .toString();
    final alreadyRetried =
        response.requestOptions.extra['hayya_csrf_retried'] == true;
    if (response.statusCode == 403 &&
        route != 'health' &&
        !alreadyRetried &&
        rawBody.toUpperCase().contains('CSRF_VALIDATION_FAILED') &&
        ApiClient.isSafeForCsrfRetry(response.requestOptions.method, route)) {
      final refreshed = await _refreshCsrfFromHealth();
      if (refreshed != null && refreshed.isNotEmpty) {
        final retryOpts = response.requestOptions;
        retryOpts.headers['X-CSRF-Token'] = refreshed;
        retryOpts.extra['hayya_csrf_retried'] = true;
        final retryResp = await dio.fetch<dynamic>(retryOpts);
        handler.resolve(retryResp);
        return;
      }
    }

    handler.next(response);
  }

  Future<void> _saveCookies(List<String>? setCookies) async {
    if (setCookies == null || setCookies.isEmpty) return;
    final existing = await storage.getCookieHeader() ?? '';
    final map = <String, String>{};
    for (final pair in existing.split(';')) {
      final idx = pair.indexOf('=');
      if (idx > 0) {
        map[pair.substring(0, idx).trim()] = pair.substring(idx + 1).trim();
      }
    }
    for (final raw in setCookies) {
      final firstPart = raw.split(';').first;
      final idx = firstPart.indexOf('=');
      if (idx > 0) {
        map[firstPart.substring(0, idx).trim()] = firstPart
            .substring(idx + 1)
            .trim();
      }
    }
    final header = map.entries.map((e) => '${e.key}=${e.value}').join('; ');
    await storage.saveCookieHeader(header.isEmpty ? null : header);
  }

  Future<void> _captureCsrf(Response<dynamic> response, String rawBody) async {
    final headerToken = response.headers.value('x-csrf-token');
    if (headerToken != null && headerToken.trim().isNotEmpty) {
      await storage.saveCsrfToken(headerToken.trim());
      return;
    }
    if ((response.statusCode ?? 0) >= 200 && (response.statusCode ?? 0) < 300) {
      final match = _csrfRegex.firstMatch(rawBody);
      final bodyToken = match?.group(1);
      if (bodyToken != null && bodyToken.trim().isNotEmpty) {
        await storage.saveCsrfToken(bodyToken.trim());
      }
    }
  }

  Future<String?> _refreshCsrfFromHealth() async {
    try {
      final resp = await dio.get<String>(
        'index.php',
        queryParameters: const {'route': 'health'},
        options: Options(extra: const {'hayya_route': 'health'}),
      );
      final header = resp.headers.value('x-csrf-token');
      if (header != null && header.isNotEmpty) {
        await storage.saveCsrfToken(header);
        return header;
      }
      final body = resp.data ?? '';
      final token = _csrfRegex.firstMatch(body)?.group(1);
      if (token != null && token.isNotEmpty) {
        await storage.saveCsrfToken(token);
        return token;
      }
    } catch (_) {}
    return null;
  }
}
