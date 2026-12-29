import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/domain/models/booking_models.dart';
import 'package:hayya_nsaffer/domain/models/config_models.dart';
import 'package:hayya_nsaffer/presentation/widgets/bus_seat_map.dart';

void main() {
  group('AppStatusInfo & TrustedDevicePolicy', () {
    test('parses server_time_utc and nested trusted_device_policy', () {
      final status = AppStatusInfo.fromJson({
        'maintenance_mode': false,
        'app_name': 'هيّا نسافر',
        'server_time_utc': '2026-12-29T00:00:00Z',
        'trusted_device_policy': {
          'trusted_devices_enabled': true,
          'trust_days': 45,
          'session_days': 60,
          'require_otp_new_device': true,
          'reverify_on_security_event': false,
        },
      });
      expect(status.maintenanceMode, isFalse);
      expect(status.serverTimeUtc, '2026-12-29T00:00:00Z');
      expect(status.trustedDevicePolicy.trustedDevicesEnabled, isTrue);
      expect(status.trustedDevicePolicy.trustDays, 45);
      expect(status.trustedDevicePolicy.sessionDays, 60);
      expect(status.trustedDevicePolicy.requireOtpNewDevice, isTrue);
      expect(status.trustedDevicePolicy.reverifyOnSecurityEvent, isFalse);
    });
  });

  group('AppVersionInfo', () {
    test('unwraps nested version object including min_supported_version', () {
      final info = AppVersionInfo.fromJson({
        'version': {
          'update_type': 'forced',
          'latest_version': '2.1.0',
          'min_supported_version': '2.0.0',
          'update_message': 'يرجى التحديث للمتابعة',
          'update_url':
              'https://play.google.com/store/apps/details?id=com.example',
          'force_update': true,
        },
      });
      expect(info.isForced, isTrue);
      expect(info.latestVersion, '2.1.0');
      expect(info.minSupportedVersion, '2.0.0');
      expect(info.updateUrl, isNotNull);
    });
  });

  group('AppRemoteSettings', () {
    test('parses theme hex colors, language, timeouts, seat map and numbering flags', () {
      final settings = AppRemoteSettings.fromJson({
        'settings': {
          'app_name': 'Hayya',
          'primary_color': '#0B2D5D',
          'secondary_color': 'invalid-hex',
          'background_color': '#F5F7FA',
          'default_language': 'en',
          'push_notifications_enabled': false,
          'api_version': 'v2',
          'connect_timeout_seconds': 2,
          'response_timeout_seconds': 999,
          'seat_map_style': 'coach',
          'seat_map_template': 'coach_shell',
          'seat_map_orientation': 'landscape',
          'seat_map_max_columns': 9,
          'seat_map_show_legend': false,
          'seat_map_show_prices': true,
          'seat_map_show_gender': false,
          'seat_map_show_vehicle_shell': true,
          'seat_numbering_visible': true,
          'seat_numbering_format': 'arabic',
          'seat_numbering_prefix': 'A',
          'seat_numbering_start': 5,
          'seat_numbering_order': 'column_major',
          'seat_numbering_show_row_label': true,
        },
      });
      expect(settings.primaryColor, '#0B2D5D');
      expect(settings.secondaryColor, isNull);
      expect(settings.backgroundColor, '#F5F7FA');
      expect(settings.defaultLanguage, 'en');
      expect(settings.pushNotificationsEnabled, isFalse);
      expect(settings.apiVersion, 'v2');
      expect(settings.connectTimeoutSeconds, 5);
      expect(settings.responseTimeoutSeconds, 120);
      expect(settings.seatMapStyle, 'coach');
      expect(settings.seatMapTemplate, 'coach_shell');
      expect(settings.seatMapOrientation, 'landscape');
      expect(settings.seatMapMaxColumns, 6);
      expect(settings.seatMapShowLegend, isFalse);
      expect(settings.seatMapShowPrices, isTrue);
      expect(settings.seatMapShowGender, isFalse);
      expect(settings.seatMapShowVehicleShell, isTrue);
      expect(settings.seatNumberingFormat, 'arabic');
      expect(settings.seatNumberingPrefix, 'A');
      expect(settings.seatNumberingStart, 5);
      expect(settings.seatNumberingOrder, 'column_major');
      expect(settings.seatNumberingShowRowLabel, isTrue);
    });
  });

  group('BusSeat & TicketRecord & SavedPassenger', () {
    test(
      'BusSeat.fromJson supports official spec keys and column_code mapping',
      () {
        final seat = BusSeat.fromJson({
          'id': 11,
          'seat_code': 'B2',
          'seat_row': 2,
          'column_code': 'B',
          'seat_is_available': 1,
          'is_booked': 0,
          'seat_type': 'female_only',
          'seat_gender': 'female',
          'price': '150.5',
        });
        expect(seat.seatNumber, 'B2');
        expect(seat.row, 2);
        expect(seat.column, 1);
        expect(seat.status, SeatStatus.available);
        expect(seat.type, SeatType.ladies);
        expect(seat.occupantGender, 'female');
        expect(seat.priceAmount, 150.5);
      },
    );

    test('BusSeat.fromJson marks booked and disabled seats properly', () {
      final booked = BusSeat.fromJson({
        'seat_code': 'A1',
        'is_booked': 1,
        'seat_is_available': 1,
        'seat_type': 'disabled',
      });
      expect(booked.status, SeatStatus.reserved);
      expect(booked.type, SeatType.accessible);
      expect(booked.isSelectable, isFalse);
    });

    test('SavedPassenger prefers passport_number_masked and tracks has_passport_image', () {
      final p = SavedPassenger.fromJson({
        'id': 7,
        'full_name_ar': 'أحمد علي',
        'passport_number': 'P12345678',
        'passport_number_masked': '****5678',
        'has_passport_image': 1,
      });
      expect(p.displayPassport, '****5678');
      expect(p.hasPassportImage, isTrue);
    });

    test('TicketRecord prefers seat_code and route_label', () {
      final t = TicketRecord.fromJson({
        'id': 1,
        'ticket_number': 'TK-100',
        'booking_id': 9,
        'seat_code': 'C4',
        'route_label': 'صنعاء - الرياض',
      });
      expect(t.seatNumber, 'C4');
      expect(t.routeSummary, 'صنعاء - الرياض');
    });
  });

  group('DeviceStatusResult, VisaTypeOption, PassportRulesBundle', () {
    test('DeviceStatusResult parses wrapped status and policy', () {
      final res = DeviceStatusResult.fromJson({
        'status': {
          'device_identifier': 'dev-abc',
          'known': true,
          'trusted': true,
          'blocked': false,
          'trust_expires_at': '2027-02-01T00:00:00Z',
          'requires_otp': false,
          'policy': {'trusted_devices_enabled': true, 'trust_days': 30},
        },
      });
      expect(res.deviceIdentifier, 'dev-abc');
      expect(res.trusted, isTrue);
      expect(res.policy.trustedDevicesEnabled, isTrue);
    });

    test('VisaTypeOption parses fields', () {
      final v = VisaTypeOption.fromJson({
        'id': 3,
        'code': 'RES',
        'name_ar': 'إقامة',
        'name_en': 'Residence',
        'requires_visa_number': 1,
        'is_resident': 1,
      });
      expect(v.requiresVisaNumber, isTrue);
      expect(v.isResident, isTrue);
      expect(v.localizedName(true), 'إقامة');
    });

    test('PassportRulesBundle.ruleFor selects enabled country rule or falls back to general', () {
      final bundle = PassportRulesBundle.fromJson({
        'rules': {
          'general': {'min_length': 6, 'max_length': 18},
          'by_country': [
            {
              'country_code': 'YE',
              'is_enabled': true,
              'min_length': 8,
              'max_length': 10,
            },
            {
              'country_code': 'SA',
              'is_enabled': false,
              'min_length': 9,
              'max_length': 9,
            },
          ],
        },
      });
      expect(bundle.ruleFor('ye').minLength, 8);
      expect(bundle.ruleFor('SA').minLength, 6);
      expect(bundle.ruleFor('EG').maxLength, 18);
    });
  });

  group('BusSeatMap numbering helpers', () {
    final seats = const [
      BusSeat(
        id: 's1',
        seatNumber: '1',
        row: 1,
        column: 0,
        status: SeatStatus.available,
        type: SeatType.standard,
      ),
      BusSeat(
        id: 's2',
        seatNumber: '2',
        row: 1,
        column: 1,
        status: SeatStatus.available,
        type: SeatType.standard,
      ),
      BusSeat(
        id: 's3',
        seatNumber: '3',
        row: 2,
        column: 0,
        status: SeatStatus.available,
        type: SeatType.standard,
      ),
      BusSeat(
        id: 'aisle',
        seatNumber: '',
        row: 1,
        column: 2,
        status: SeatStatus.unavailable,
        type: SeatType.aisle,
      ),
    ];

    test(
      'computes row_major and column_major order skipping structural cells',
      () {
        final rowMajor = BusSeatMap.computeNumberingIndices(
          seats,
          order: 'row_major',
        );
        expect(rowMajor['s1'], 0);
        expect(rowMajor['s2'], 1);
        expect(rowMajor['s3'], 2);
        expect(rowMajor.containsKey('aisle'), isFalse);

        final colMajor = BusSeatMap.computeNumberingIndices(
          seats,
          order: 'column_major',
        );
        expect(colMajor['s1'], 0);
        expect(colMajor['s3'], 1);
        expect(colMajor['s2'], 2);
      },
    );

    test('formats labels with prefix, row label, arabic-indic digits, and hidden flag', () {
      const cfg = AppRemoteSettings(
        seatNumberingVisible: true,
        seatNumberingFormat: 'arabic',
        seatNumberingPrefix: 'S',
        seatNumberingStart: 10,
        seatNumberingShowRowLabel: true,
      );
      expect(
        BusSeatMap.formatSeatLabel(
          seat: seats[0],
          displayIndex: 0,
          settings: cfg,
        ),
        'R١-S١٠',
      );
      const hiddenCfg = AppRemoteSettings(seatNumberingVisible: false);
      expect(
        BusSeatMap.formatSeatLabel(
          seat: seats[0],
          displayIndex: 0,
          settings: hiddenCfg,
        ),
        '',
      );
      expect(
        BusSeatMap.formatSeatLabel(
          seat: seats[0],
          displayIndex: 0,
          settings: null,
        ),
        '1',
      );
    });
  });
}
