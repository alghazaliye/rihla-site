import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../domain/models/config_models.dart';
import '../network/api_error.dart';

/// Acquires a Google ID token (`id_token`) using the official `google_sign_in` plugin
/// backed by the server's public `web_client_id` as `serverClientId`.
///
/// No client secret is ever stored or transmitted from the Flutter client;
/// the server verifies the RS256 signature, issuer, audience, and expiry.
class GoogleIdTokenProvider {
  GoogleIdTokenProvider._();

  static Future<ApiResult<String>> requestIdToken(
    GoogleAuthConfig config, {
    required bool isArabic,
  }) async {
    final clientId = config.webClientId.trim();
    if (clientId.isEmpty) {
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
      final hostedDomain = config.hostedDomain.trim();
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: clientId,
        hostedDomain: hostedDomain.isNotEmpty ? hostedDomain : null,
      );
      final account = await googleSignIn.signIn();
      if (account == null) {
        return ApiResult.failure(
          ApiError(
            type: ApiErrorType.validation,
            code: 'GOOGLE_SIGN_IN_CANCELLED',
            message: isArabic
                ? 'تم إلغاء تسجيل الدخول باستخدام Google.'
                : 'Google sign-in was cancelled.',
          ),
        );
      }
      final auth = await account.authentication;
      final token = (auth.idToken ?? '').trim();
      if (token.isEmpty) {
        return ApiResult.failure(
          ApiError(
            type: ApiErrorType.validation,
            code: 'GOOGLE_TOKEN_MISSING',
            message: isArabic
                ? 'تعذّر الحصول على رمز التحقق من Google. تأكد من إعداد Web Client ID في لوحة التحكم.'
                : 'Could not obtain a Google ID token. Verify Web Client ID configuration.',
          ),
        );
      }
      return ApiResult.success(token);
    } on MissingPluginException {
      return ApiResult.failure(
        ApiError(
          type: ApiErrorType.unknown,
          code: 'GOOGLE_NATIVE_UNAVAILABLE',
          message: isArabic
              ? 'مكوّن Google Sign-In غير متاح في هذه النسخة من التطبيق.'
              : 'Google Sign-In plugin is unavailable in this build.',
        ),
      );
    } on PlatformException catch (e) {
      final cancelled = e.code == 'sign_in_canceled';
      return ApiResult.failure(
        ApiError(
          type: ApiErrorType.validation,
          code: cancelled ? 'GOOGLE_SIGN_IN_CANCELLED' : 'GOOGLE_TOKEN_INVALID',
          message: cancelled
              ? (isArabic
                    ? 'أُلغيت عملية تسجيل الدخول باستخدام Google.'
                    : 'Google sign-in was cancelled.')
              : ((e.message ?? '').trim().isNotEmpty
                    ? e.message!.trim()
                    : (isArabic
                          ? 'تعذّر تسجيل الدخول باستخدام Google.'
                          : 'Google sign-in failed.')),
        ),
      );
    } catch (_) {
      return ApiResult.failure(
        ApiError(
          type: ApiErrorType.unknown,
          code: 'GOOGLE_TOKEN_INVALID',
          message: isArabic
              ? 'تعذّر إكمال تسجيل الدخول باستخدام Google.'
              : 'Unable to complete Google sign-in.',
        ),
      );
    }
  }
}
