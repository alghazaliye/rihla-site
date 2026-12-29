import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/core/network/api_error.dart';
import 'package:hayya_nsaffer/core/utils/validators.dart';
import 'package:hayya_nsaffer/domain/models/config_models.dart';
import 'package:hayya_nsaffer/domain/models/core_models.dart';
import 'package:hayya_nsaffer/presentation/widgets/auth_widgets.dart';

void main() {
  group('LoginMethodsConfig', () {
    test('falls back to email enabled when all flags are 0', () {
      final cfg = LoginMethodsConfig.fromJson({
        'email_login_enabled': 0,
        'phone_login_enabled': 0,
        'google_login_enabled': 0,
        'default_method': 'phone',
      });
      expect(cfg.emailEnabled, isTrue);
      expect(cfg.phoneEnabled, isFalse);
      expect(cfg.googleEnabled, isFalse);
      expect(cfg.orderedMethods, ['email']);
    });

    test('places defaultMethod first among enabled methods', () {
      final cfg = LoginMethodsConfig.fromJson({
        'settings': {
          'email_login_enabled': 1,
          'phone_login_enabled': 1,
          'google_login_enabled': 1,
          'default_method': 'phone',
        },
      });
      expect(cfg.orderedMethods, ['phone', 'google', 'email']);
    });
  });

  group('RegistrationSettings', () {
    test('parses all 7 fields and clamps password_min_length', () {
      final reg = RegistrationSettings.fromJson({
        'settings': {
          'email_visible': 0,
          'email_required': 'false',
          'phone_visible': 1,
          'phone_required': 1,
          'full_name_required': 0,
          'username_enabled': 1,
          'password_policy': {'min_length': 10},
        },
      });
      expect(reg.emailVisible, isFalse);
      expect(reg.emailRequired, isFalse);
      expect(reg.phoneVisible, isTrue);
      expect(reg.phoneRequired, isTrue);
      expect(reg.fullNameRequired, isFalse);
      expect(reg.usernameEnabled, isTrue);
      expect(reg.passwordMinLength, 10);

      final clampedLow = RegistrationSettings.fromJson({
        'password_min_length': 2,
      });
      expect(clampedLow.passwordMinLength, 6);

      final clampedHigh = RegistrationSettings.fromJson({
        'password_min_length': 64,
      });
      expect(clampedHigh.passwordMinLength, 32);
    });
  });

  group('GoogleAuthConfig & GoogleLinkStatus', () {
    test('isAvailableInApp requires enabled, showApp, googleEnabled, and webClientId', () {
      const methodsOn = LoginMethodsConfig(
        emailEnabled: true,
        phoneEnabled: true,
        googleEnabled: true,
      );
      const methodsOff = LoginMethodsConfig(
        emailEnabled: true,
        googleEnabled: false,
      );

      final valid = GoogleAuthConfig.fromJson({
        'enabled': 1,
        'show_app': 1,
        'registration_enabled': 1,
        'web_client_id': '12345.apps.googleusercontent.com',
        'button_text_ar': 'دخول بجوجل',
        'button_text_en': 'Sign in with Google',
      });
      expect(valid.isAvailableInApp(methodsOn), isTrue);
      expect(valid.isAvailableInApp(methodsOff), isFalse);
      expect(valid.localizedButtonText(true), 'دخول بجوجل');
      expect(valid.localizedButtonText(false), 'Sign in with Google');

      final missingClientId = GoogleAuthConfig.fromJson({
        'enabled': 1,
        'show_app': 1,
        'web_client_id': '',
      });
      expect(missingClientId.isAvailableInApp(methodsOn), isFalse);

      final hiddenInApp = GoogleAuthConfig.fromJson({
        'enabled': 1,
        'show_app': 0,
        'web_client_id': '12345.apps.googleusercontent.com',
      });
      expect(hiddenInApp.isAvailableInApp(methodsOn), isFalse);
    });

    test('parses GoogleLinkStatus with identity and nested settings', () {
      final status = GoogleLinkStatus.fromJson({
        'linked': 1,
        'identity': {
          'email': 'traveler@gmail.com',
          'display_name': 'Traveler',
          'linked_via': 'app',
          'last_login_at': '2026-12-28 10:00:00',
        },
        'settings': {
          'enabled': 1,
          'show_app': 1,
          'web_client_id': '12345.apps.googleusercontent.com',
        },
      });
      expect(status.linked, isTrue);
      expect(status.email, 'traveler@gmail.com');
      expect(status.displayName, 'Traveler');
      expect(status.linkedVia, 'app');
      expect(status.settings.enabled, isTrue);
      expect(status.settings.webClientId, '12345.apps.googleusercontent.com');
    });
  });

  group('OtpPublicSettings & OtpChallenge', () {
    test('parses OtpPublicSettings channels and clamps bounds', () {
      final otp = OtpPublicSettings.fromJson({
        'enabled': 1,
        'code_length': 4,
        'ttl_minutes': 10,
        'resend_after_seconds': 45,
        'max_attempts': 3,
        'default_channel': 'WhatsApp',
        'channels': {'whatsapp': 1, 'sms': 0, 'email': 'true'},
      });
      expect(otp.enabled, isTrue);
      expect(otp.codeLength, 4);
      expect(otp.ttlMinutes, 10);
      expect(otp.resendAfterSeconds, 45);
      expect(otp.maxAttempts, 3);
      expect(otp.defaultChannel, 'whatsapp');
      expect(otp.channels['whatsapp'], isTrue);
      expect(otp.channels['sms'], isFalse);
      expect(otp.channels['email'], isTrue);
    });

    test(
      'parses OtpChallenge expires_at and channelOptions objects and strings',
      () {
        final ch = OtpChallenge.fromJson({
          'challenge_id': 'chg_123',
          'masked_destination': '+967****456',
          'channel': 'whatsapp',
          'expires_at': '2026-12-28 15:45:00',
          'resend_after_seconds': 30,
          'available_channels': [
            {'channel': 'whatsapp', 'label_ar': 'واتساب'},
            'sms',
          ],
        }, 'registration_identity');
        expect(ch.challengeId, 'chg_123');
        expect(ch.expiresAt, '2026-12-28 15:45:00');
        expect(ch.resendAfterSeconds, 30);
        expect(ch.availableChannels, ['whatsapp', 'sms']);
        expect(ch.channelOptions.length, 2);
        expect(ch.channelOptions[0].localizedLabel(true), 'واتساب');
        expect(ch.channelOptions[1].localizedLabel(false), 'SMS');
      },
    );
  });

  group('Validators auth helpers', () {
    test('normalizeE164Phone handles +, 00, trunk 0, and formatting chars', () {
      expect(Validators.normalizeE164Phone('777 123-456'), '+967777123456');
      expect(Validators.normalizeE164Phone('0777123456'), '+967777123456');
      expect(
        Validators.normalizeE164Phone('+966 50 123 4567'),
        '+966501234567',
      );
      expect(Validators.normalizeE164Phone('00967777123456'), '+967777123456');
      expect(
        Validators.normalizeE164Phone('0501234567', countryCode: '966'),
        '+966501234567',
      );
      expect(Validators.normalizeE164Phone('   '), '');
    });

    test('formatAuthErrorMessage localizes critical auth error codes', () {
      const dupErr = ApiError(
        type: ApiErrorType.conflict,
        code: 'DUPLICATE_ACCOUNT',
        message: 'raw',
      );
      expect(
        Validators.formatAuthErrorMessage(dupErr, true),
        contains('مسجّل مسبقًا'),
      );

      const resendErr = ApiError(
        type: ApiErrorType.rateLimited,
        code: 'OTP_RESEND_WAIT',
        message: 'raw',
        details: {'retry_after': 42},
      );
      expect(
        Validators.formatAuthErrorMessage(resendErr, true),
        contains('42'),
      );
      expect(
        Validators.formatAuthErrorMessage(resendErr, false),
        contains('42s'),
      );

      const unlinkErr = ApiError(
        type: ApiErrorType.conflict,
        code: 'GOOGLE_UNLINK_BLOCKED',
        message: 'raw',
      );
      expect(
        Validators.formatAuthErrorMessage(unlinkErr, true),
        contains('كلمة مرور'),
      );

      const mismatchErr = ApiError(
        type: ApiErrorType.validation,
        code: 'REGISTRATION_VERIFICATION_MISMATCH',
        message: 'raw',
      );
      expect(
        Validators.formatAuthErrorMessage(mismatchErr, true),
        contains('لا تطابق'),
      );
      expect(
        Validators.formatAuthErrorMessage(mismatchErr, false),
        contains('does not match'),
      );
    });
  });

  group('Auth countdown helpers', () {
    test('parseServerExpiry handles SQL and ISO timestamps and ignores empty strings', () {
      expect(parseServerExpiry(''), isNull);
      expect(parseServerExpiry(null), isNull);
      final sqlDt = parseServerExpiry('2026-12-28 15:45:00');
      expect(sqlDt, isNotNull);
      expect(sqlDt!.year, 2026);
      expect(sqlDt.minute, 45);

      final isoDt = parseServerExpiry('2026-12-28T15:45:00Z');
      expect(isoDt, isNotNull);
    });

    test('formatCountdownMmSs formats mm:ss and clamps negative values', () {
      expect(formatCountdownMmSs(125), '02:05');
      expect(formatCountdownMmSs(9), '00:09');
      expect(formatCountdownMmSs(-10), '00:00');
    });
  });
}
