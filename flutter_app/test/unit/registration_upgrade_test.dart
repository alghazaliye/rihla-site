import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/core/network/api_error.dart';
import 'package:hayya_nsaffer/core/utils/validators.dart';
import 'package:hayya_nsaffer/domain/models/config_models.dart';
import 'package:hayya_nsaffer/domain/models/core_models.dart';

void main() {
  group('LoginMethodsConfig separated registration toggles', () {
    test('disabling all registration methods returns empty list without breaking login', () {
      final cfg = LoginMethodsConfig.fromJson({
        'settings': {
          'email_login_enabled': 1,
          'phone_login_enabled': 1,
          'google_login_enabled': 0,
          'email_register_enabled': 0,
          'phone_register_enabled': 0,
          'google_register_enabled': 0,
          'default_method': 'email',
        },
      });
      expect(cfg.emailEnabled, isTrue);
      expect(cfg.phoneEnabled, isTrue);
      expect(cfg.anyRegisterEnabled, isFalse);
      expect(cfg.orderedRegisterMethods, isEmpty);
    });

    test('disabling email registration keeps email login enabled and shows only phone/google', () {
      final cfg = LoginMethodsConfig.fromJson({
        'settings': {
          'email_login_enabled': 1,
          'phone_login_enabled': 1,
          'google_login_enabled': 1,
          'email_register_enabled': 0,
          'phone_register_enabled': 1,
          'google_register_enabled': 1,
          'email_otp_enabled': 1,
          'phone_otp_enabled': 0,
          'default_method': 'email',
        },
      });
      expect(cfg.emailEnabled, isTrue);
      expect(cfg.emailRegisterEnabled, isFalse);
      expect(cfg.phoneOtpEnabled, isFalse);
      expect(cfg.orderedRegisterMethods, ['google', 'phone']);
    });

    test('legacy API response without *_register_enabled falls back to login flags', () {
      final cfg = LoginMethodsConfig.fromJson({
        'settings': {
          'email_login_enabled': 1,
          'phone_login_enabled': 0,
          'google_login_enabled': 0,
        },
      });
      expect(cfg.emailRegisterEnabled, isTrue);
      expect(cfg.phoneRegisterEnabled, isFalse);
      expect(cfg.googleRegisterEnabled, isFalse);
      expect(cfg.emailOtpEnabled, isTrue);
      expect(cfg.phoneOtpEnabled, isTrue);
    });
  });

  group('GoogleAuthConfig registration visibility', () {
    test('requires googleRegisterEnabled, enabled, showApp, registrationEnabled, and webClientId', () {
      final google = GoogleAuthConfig.fromJson({
        'settings': {
          'enabled': 1,
          'registration_enabled': 1,
          'show_app': 1,
          'web_client_id': '12345.apps.googleusercontent.com',
        },
      });
      final loginOnly = LoginMethodsConfig.fromJson({
        'settings': {
          'email_login_enabled': 1,
          'google_login_enabled': 1,
          'google_register_enabled': 0,
        },
      });
      final regEnabled = LoginMethodsConfig.fromJson({
        'settings': {
          'email_login_enabled': 1,
          'google_login_enabled': 0,
          'google_register_enabled': 1,
        },
      });
      expect(google.isAvailableInApp(loginOnly), isTrue);
      expect(google.isAvailableForRegistration(loginOnly), isFalse);
      expect(google.isAvailableInApp(regEnabled), isFalse);
      expect(google.isAvailableForRegistration(regEnabled), isTrue);
    });
  });

  group('Validators.normalizeE164Phone duplicate prefix protection', () {
    test('prevents duplicating country code when typed manually', () {
      expect(
        Validators.normalizeE164Phone('967777123456', countryCode: '+967'),
        '+967777123456',
      );
      expect(
        Validators.normalizeE164Phone('00967777123456', countryCode: '+967'),
        '+967777123456',
      );
      expect(
        Validators.normalizeE164Phone('+967 777-123-456', countryCode: '+967'),
        '+967777123456',
      );
      expect(
        Validators.normalizeE164Phone('0777123456', countryCode: '+967'),
        '+967777123456',
      );
    });

    test('works for Saudi dial code too', () {
      expect(
        Validators.normalizeE164Phone('966501234567', countryCode: '+966'),
        '+966501234567',
      );
      expect(
        Validators.normalizeE164Phone('0501234567', countryCode: '+966'),
        '+966501234567',
      );
    });
  });

  group('Validators.validatePassword policy alignment', () {
    test('medium requires letters and digits', () {
      expect(
        Validators.validatePassword(
          'abcdefghij',
          true,
          minLength: 8,
          policyCode: 'medium',
        ),
        isNotNull,
      );
      expect(
        Validators.validatePassword(
          'abcd1234',
          true,
          minLength: 8,
          policyCode: 'medium',
        ),
        isNull,
      );
    });

    test('complex requires upper, lower, digit, and symbol', () {
      expect(
        Validators.validatePassword(
          'Abcd12345678',
          true,
          minLength: 10,
          policyCode: 'complex',
        ),
        isNotNull,
      );
      expect(
        Validators.validatePassword(
          'Abcd1234!@#',
          true,
          minLength: 10,
          policyCode: 'complex',
        ),
        isNull,
      );
    });

    test('numeric accepts digits only even when minLength is 0', () {
      expect(
        Validators.validatePassword(
          '12ab',
          true,
          minLength: 0,
          policyCode: 'numeric',
        ),
        isNotNull,
      );
      expect(
        Validators.validatePassword(
          '123456',
          true,
          minLength: 0,
          policyCode: 'numeric',
        ),
        isNull,
      );
    });
  });

  group('Arabic auth error mapping', () {
    test(
      'maps Google conflict, disabled method, and offline errors clearly',
      () {
        expect(
          Validators.formatAuthErrorMessage(
            const ApiError(
              code: 'GOOGLE_EMAIL_EXISTS_SIGN_IN_TO_LINK',
              message: 'raw',
            ),
            true,
          ),
          contains('إعدادات الأمان'),
        );
        expect(
          Validators.formatAuthErrorMessage(
            const ApiError(code: 'GOOGLE_SIGN_IN_CANCELLED', message: 'raw'),
            true,
          ),
          contains('إلغاء'),
        );
        expect(
          Validators.formatAuthErrorMessage(
            const ApiError(code: 'NETWORK_OFFLINE', message: 'raw'),
            true,
          ),
          contains('الإنترنت'),
        );
      },
    );
  });

  group('GoogleRegisterOutcome modes', () {
    test(
      'completeRegistration exposes needsCompletion without requiresOtp',
      () {
        final out = GoogleRegisterOutcome.completeRegistration(
          email: 'new@example.com',
          emailVerified: true,
          fullName: 'أحمد علي',
        );
        expect(out.needsCompletion, isTrue);
        expect(out.requiresOtp, isFalse);
        expect(out.email, 'new@example.com');
      },
    );
  });
}
