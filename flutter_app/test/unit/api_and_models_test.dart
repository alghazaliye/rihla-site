import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/core/config/network_config.dart';
import 'package:hayya_nsaffer/core/network/api_client.dart';
import 'package:hayya_nsaffer/core/utils/formatters.dart';
import 'package:hayya_nsaffer/core/utils/validators.dart';
import 'package:hayya_nsaffer/domain/models/booking_models.dart';
import 'package:hayya_nsaffer/domain/models/config_models.dart';
import 'package:hayya_nsaffer/domain/models/core_models.dart';

void main() {
  group('NetworkConfig security enforcement', () {
    test(
      'rejects legacy HTTP and local hosts in favor of production HTTPS',
      () {
        expect(
          NetworkConfig.sanitizeBaseUrl(
            'http://100.88.166.4:8081/rihla-site/api/v1',
          ),
          NetworkConfig.defaultProductionBaseUrl,
        );
        expect(
          NetworkConfig.sanitizeBaseUrl('http://10.0.2.2/api/v1'),
          NetworkConfig.defaultProductionBaseUrl,
        );
        expect(
          NetworkConfig.sanitizeBaseUrl('https://rihla.kesug.com/api/v1'),
          NetworkConfig.defaultProductionBaseUrl,
        );
        expect(
          NetworkConfig.sanitizeBaseUrl(
            'https://hayyansaffer.mihosting.site/api/v1',
          ),
          'https://hayyansaffer.mihosting.site/api/v1/',
        );
      },
    );

    test('blocks unsafe URL schemes for external links', () {
      expect(NetworkConfig.resolveLinkUrl('javascript:alert(1)'), isNull);
      expect(NetworkConfig.resolveLinkUrl('data:text/html,test'), isNull);
      expect(
        NetworkConfig.resolveLinkUrl('/uploads/logo.png'),
        'https://hayyansaffer.mihosting.site/uploads/logo.png',
      );
    });
  });

  group('CSRF retry safety', () {
    test('never replays POST bookings or hosted payment requests', () {
      expect(ApiClient.isSafeForCsrfRetry('POST', 'bookings'), isFalse);
      expect(
        ApiClient.isSafeForCsrfRetry('POST', 'bookings/12/payments/hosted'),
        isFalse,
      );
      expect(ApiClient.isSafeForCsrfRetry('GET', 'trips/upcoming'), isTrue);
      expect(ApiClient.isSafeForCsrfRetry('POST', 'auth/token'), isTrue);
    });
  });

  group('Formatters & model parsing', () {
    test('maps booking and payment statuses cleanly to Arabic and English', () {
      expect(
        BookingFormatters.bookingStatusLabel(BookingStatus.confirmed, true),
        'مؤكد',
      );
      expect(
        BookingFormatters.bookingStatusLabel(BookingStatus.pending, true),
        'قيد الانتظار',
      );
      expect(BookingFormatters.paymentStatusLabel('paid', true), 'مدفوع');
      expect(
        BookingFormatters.paymentChannelLabel('bank_transfer', true),
        'تحويل بنكي',
      );
    });

    test('parses trip gallery_images whether strings or objects', () {
      final trip = TripSummary.fromJson({
        'id': 77,
        'company_name': 'النقل السريع',
        'origin_city_name': 'صنعاء',
        'destination_city_name': 'عدن',
        'departure_at': '2026-12-27 08:00:00',
        'arrival_at': '2026-12-27 14:30:00',
        'min_price': '150',
        'currency_code': 'SAR',
        'available_seats': '12',
        'gallery_images': [
          '/uploads/a.jpg',
          {'image_path': '/uploads/b.jpg'},
        ],
      });
      expect(trip.id, '77');
      expect(trip.priceAmount, 150);
      expect(trip.availableSeats, 12);
      expect(trip.galleryImages.length, 2);
    });

    test('validates email and phone formats', () {
      expect(Validators.isValidEmail('user@example.com'), isTrue);
      expect(Validators.isValidEmail('bad-email'), isFalse);
      expect(Validators.isValidPhone('777123456'), isTrue);
      expect(Validators.isValidPhone('12'), isFalse);
    });

    test('parses FeePolicy and BookingRequestRecord', () {
      final policy = FeePolicy.fromJson({
        'cancellation_fee_percent': '12.5',
        'cancellation_free_hours': '48',
        'change_fee_percent': 5,
        'notes_ar': 'إلغاء مجاني قبل 48 ساعة',
      });
      expect(policy.cancellationFeePercent, 12.5);
      expect(policy.cancellationFreeHours, 48);
      expect(policy.changeFeePercent, 5.0);
      expect(policy.notes, 'إلغاء مجاني قبل 48 ساعة');

      final req = BookingRequestRecord.fromJson({
        'id': 9,
        'booking_id': 42,
        'request_type': 'cancel',
        'status': 'pending',
        'reason': 'تعديل موعد السفر',
      });
      expect(req.id, '9');
      expect(req.bookingId, '42');
      expect(req.requestType, 'cancel');
      expect(req.status, 'pending');
    });

    test('parses AppSectionItem and PassengerFieldRule visibility flags', () {
      final section = AppSectionItem.fromJson({
        'section_key': 'FAQ',
        'title_ar': 'الأسئلة الشائعة',
        'is_visible': 1,
        'show_in_nav': 'false',
        'sort_order': '3',
      });
      expect(section.sectionKey, 'faq');
      expect(section.isVisible, isTrue);
      expect(section.showInNav, isFalse);
      expect(section.sortOrder, 3);

      final rule = PassengerFieldRule.fromJson({
        'field_key': 'passport_number',
        'label_ar': 'رقم الجواز',
        'is_required': '1',
        'is_visible': 1,
      });
      expect(rule.key, 'passport_number');
      expect(rule.required, isTrue);
      expect(rule.visible, isTrue);
    });

    test('serializes CustomerSavedProfile round-trip', () {
      const profile = CustomerSavedProfile(
        fullNameAr: 'أحمد علي',
        fullNameEn: 'Ahmed Ali',
        gender: 'male',
        phoneCountryCode: '+967',
        phone: '777123456',
        passportNumber: 'P123456',
        nationality: 'YE',
        birthDate: '1995-05-12',
      );
      final restored = CustomerSavedProfile.fromJson(profile.toJson());
      expect(restored.fullNameAr, 'أحمد علي');
      expect(restored.fullNameEn, 'Ahmed Ali');
      expect(restored.passportNumber, 'P123456');
      expect(restored.nationality, 'YE');
      expect(restored.birthDate, '1995-05-12');
    });

    test('RegistrationSettings defaults enforce 8-char password minimum', () {
      const settings = RegistrationSettings();
      expect(settings.passwordMinLength, 8);
      expect(settings.emailRequired, isTrue);
      expect(settings.phoneRequired, isTrue);
    });

    test(
      'parses CompanyItem with pipe-separated bus_types from GET companies',
      () {
        final company = CompanyItem.fromJson({
          'id': 4,
          'trade_name': 'شركة البركة للنقل البري',
          'logo_path': '/uploads/companies/4/logo.png',
          'bus_types': 'vip|normal|tourist|vip',
          'company_rating': '4.7',
          'company_rating_count': 28,
        });
        expect(company.id, '4');
        expect(company.displayName, 'شركة البركة للنقل البري');
        expect(company.busTypes, ['vip', 'normal', 'tourist']);
        expect(company.rating, 4.7);
        expect(company.ratingCount, 28);
      },
    );

    test('AppThemeSetting defaults to light to match reference UI', () {
      expect(AppThemeSetting.fromCode(null), AppThemeSetting.light);
      expect(AppThemeSetting.fromCode('dark'), AppThemeSetting.dark);
      expect(AppThemeSetting.fromCode('system'), AppThemeSetting.system);
    });
  });
}
