import 'package:flutter/services.dart';

import '../../domain/models/config_models.dart';
import '../network/api_error.dart';

/// Platform-channel bridge for acquiring a Google ID token (`id_token`)
/// without adding unverified third-party packages or storing any client secret in Flutter.
///
/// The native Android/iOS host can attach a `MethodChannel('hayya_nsaffer/google_auth')`
/// handler backed by Credential Manager / Google Identity using `webClientId` only.
class GoogleIdTokenProvider {
  GoogleIdTokenProvider._();

  static const MethodChannel _channel = MethodChannel('hayya_nsaffer/google_auth');

  static Future<ApiResult<String>> requestIdToken(
    GoogleAuthConfig config, {
    required bool isArabic,
  }) async {
    if (config.webClientId.trim().isEmpty) {
      return ApiResult.failure(
        ApiError(
          type: ApiErrorType.validation,
          code: 'GOOGLE_TOKEN_MISSING',
          message: isArabic
              ? 'معرّف عميل Google غير مضبوط في إعدادات النظام.'
              : 'Google web_client_id is not configured.',
        ),
      );
    }

    try {
      final token = await _channel.invokeMethod<String>('signIn', {
        'webClientId': config.webClientId.trim(),
        if (config.hostedDomain.trim().isNotEmpty)
          'hostedDomain': config.hostedDomain.trim(),
      });
      final clean = (token ?? '').trim();
      if (clean.isEmpty) {
        return ApiResult.failure(
          ApiError(
            type: ApiErrorType.validation,
            code: 'GOOGLE_TOKEN_MISSING',
            message: isArabic
                ? 'تم إلغاء تسجيل الدخول عبر Google أو لم يُرجَع رمز التحقق.'
                : 'Google sign-in was cancelled or no ID token was returned.',
          ),
        );
      }
      return ApiResult.success(clean);
    } on MissingPluginException {
      return ApiResult.failure(
        ApiError(
          type: ApiErrorType.unknown,
          code: 'GOOGLE_NATIVE_UNAVAILABLE',
          message: isArabic
              ? 'ربط Google الأصلي على هذا الجهاز قيد الإعداد. استخدم البريد أو رقم الهاتف حاليًا.'
              : 'Native Google Sign-In handler is not configured on this build yet. Use email or phone instead.',
        ),
      );
    } on PlatformException catch (e) {
      return ApiResult.failure(
        ApiError(
          type: ApiErrorType.validation,
          code: 'GOOGLE_TOKEN_INVALID',
          message: (e.message ?? '').trim().isNotEmpty
              ? e.message!.trim()
              : (isArabic
                  ? 'تعذّر إكمال تسجيل الدخول عبر Google.'
                  : 'Unable to complete Google sign-in.'),
        ),
      );
    } catch (_) {
      return ApiResult.failure(
        ApiError(
          type: ApiErrorType.unknown,
          code: 'GOOGLE_TOKEN_INVALID',
          message: isArabic
              ? 'تعذّر إكمال تسجيل الدخول عبر Google.'
              : 'Unable to complete Google sign-in.',
        ),
      );
    }
  }
}
