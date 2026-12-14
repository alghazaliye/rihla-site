import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rihla_mobile/app_state.dart';
import 'package:rihla_mobile/core/api_client.dart';
import 'package:rihla_mobile/models.dart';

class MemorySecureStore implements SecureStore {
  final Map<String, String> _map = {};

  @override
  Future<void> delete(String key) async => _map.remove(key);

  @override
  Future<String?> read(String key) async => _map[key];

  @override
  Future<void> write(String key, String value) async => _map[key] = value;
}

void main() {
  test('bootstrap persists PHPSESSID & csrf and login exchanges auth/token', () async {
    final recorded = <http.Request>[];
    final client = MockClient((request) async {
      recorded.add(request);
      final route = request.url.queryParameters['route'];
      if (route == 'health') {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'ok',
            'data': {'status': 'ok', 'csrf_token': 'csrf-1'},
          }),
          200,
          headers: {
            'set-cookie': 'PHPSESSID=sess123; path=/; HttpOnly',
          },
        );
      }
      if (route == 'countries') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {'id': 1, 'name_ar': 'اليمن'}
              ]
            },
          }),
          200,
        );
      }
      if (route == 'cities') {
        expect(request.url.queryParameters['country_id'], '1');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {'id': 1, 'name_ar': 'صنعاء', 'country_id': 1},
                {'id': 3, 'name_ar': 'عدن', 'country_id': 1},
              ]
            },
          }),
          200,
        );
      }
      if (route == 'payment-options') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'settings': {
                'allow_bank_transfer': 1,
                'allow_company_payment': 1,
                'allow_agent_payment': 0,
              },
              'banks': [
                {
                  'id': 4,
                  'name_ar': 'بنك الكريمي',
                  'account_name_ar': 'شركة رِحلة',
                  'account_number': '300112233',
                }
              ],
              'gateway': {
                'providers': [
                  {'code': 'moyasar', 'display_name_ar': 'الدفع الإلكتروني'}
                ]
              }
            }
          }),
          200,
        );
      }
      if (route == 'trips/upcoming') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 27,
                  'trip_number': 'TR-000027',
                  'route_type': 'indirect',
                  'company_name': 'شركة المتصدار',
                  'bus_type': 'سياحي',
                  'origin_name': 'صنعاء',
                  'destination_name': 'جدة',
                  'attendance_time': '21:44:00',
                  'departure_at': '2026-12-13 22:14:00',
                  'available_seats': 40,
                  'total_seats': 40,
                  'amount': 50000,
                  'currency_symbol': 'ر.ي',
                  'logo_path': 'uploads/logo.png',
                  'gallery_images': ['uploads/1.jpg', 'uploads/2.jpg'],
                }
              ]
            }
          }),
          200,
        );
      }
      if (route == 'auth/login') {
        expect(request.headers['Cookie'], contains('PHPSESSID=sess123'));
        expect(request.headers['X-CSRF-Token'], 'csrf-1');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'csrf_token': 'csrf-2',
              'user': {'id': 7, 'full_name': 'مسافر رحلة'},
            },
          }),
          200,
        );
      }
      if (route == 'auth/token') {
        expect(request.headers['X-CSRF-Token'], 'csrf-2');
        expect(request.headers['Cookie'], contains('PHPSESSID=sess123'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['name'], 'تطبيق رحلة Android');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'token': 'bearer-xyz'},
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
    });

    final store = MemorySecureStore();
    final api = ApiClient(
      baseUrl: 'http://100.88.166.4:8081/rihla-site/api/v1/index.php',
      httpClient: client,
      secureStore: store,
      enforceHttpsInRelease: false,
    );
    final state = AppState(api);

    await state.bootstrap();
    expect(state.serverHealthy, isTrue);
    expect(state.cities.length, 2);
    expect(state.paymentOptions.map((e) => e.code).toList(), ['bank_transfer', 'company', 'gateway']);
    expect(state.banks.single.bankName, 'بنك الكريمي');
    expect(state.upcomingTrips.length, 1);
    final upcoming = state.upcomingTrips.single;
    expect(upcoming.tripNumber, 'TR-000027');
    expect(upcoming.routeTypeLabel, 'غير مباشر');
    expect(upcoming.ratingLabel, 'لا توجد تقييمات بعد');
    expect(upcoming.waitDurationTitle, 'مدة الانتظار');
    expect(upcoming.waitDurationValue, '30 د');
    expect(upcoming.price, '50,000 ر.ي');
    expect(upcoming.logoUrl(apiBaseUrl: api.baseUrl), 'http://100.88.166.4:8081/rihla-site/uploads/logo.png');
    expect(upcoming.galleryUrls(apiBaseUrl: api.baseUrl).length, 2);

    final loggedIn = await state.login('traveler@rihla.test', 'secret123');
    expect(loggedIn, isTrue);
    expect(await api.readToken(), 'bearer-xyz');
    expect(state.user?.name, 'مسافر رحلة');
  });

  test('seats sends segment_id, parses seat_is_available/is_booked, and createBooking sends bank_id & reference_number', () async {
    late http.Request seatReq;
    late http.Request bookingReq;
    final client = MockClient((request) async {
      final route = request.url.queryParameters['route'];
      if (route == 'trips/10') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'item': {
                'id': 10,
                'company_name': 'نقل رِحلة',
                'origin_name': 'صنعاء',
                'destination_name': 'عدن',
                'departure_at': '2026-12-20 07:00',
                'amount': 25000,
                'segment_id': 5,
                'is_air_conditioned': 1,
                'has_wifi': 1,
              }
            },
          }),
          200,
        );
      }
      if (route == 'trips/10/seats') {
        seatReq = request;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'segment_id': 5,
              'items': [
                {'id': 1, 'seat_code': '1A', 'seat_row': 1, 'column_code': 'A', 'seat_is_available': true, 'is_booked': false},
                {'id': 2, 'seat_code': '1B', 'seat_row': 1, 'column_code': 'B', 'seat_is_available': false, 'is_booked': true},
              ],
            },
          }),
          200,
        );
      }
      if (route == 'bookings') {
        bookingReq = request;
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'تم الحجز',
            'data': {
              'booking': {'id': 99, 'booking_number': 'RHL-99', 'status': 'pending'}
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
    });

    final store = MemorySecureStore();
    await store.write('rihla_bearer_token', 'bearer-xyz');
    await store.write('rihla_csrf_token', 'csrf-99');

    final api = ApiClient(
      baseUrl: 'http://100.88.166.4:8081/rihla-site/api/v1/index.php',
      httpClient: client,
      secureStore: store,
      enforceHttpsInRelease: false,
    );
    final state = AppState(api);

    final tripDetail = await state.fetchTripDetail(10);
    expect(tripDetail.segmentId, '5');
    expect(tripDetail.amenities, contains('تكييف'));

    final seatMap = await state.fetchTripSeats(10, segmentId: '5');
    expect(seatReq.url.queryParameters['segment_id'], '5');
    expect(seatMap.seats.length, 2);
    expect(seatMap.seats[0].isAvailable, isTrue);
    expect(seatMap.seats[1].isAvailable, isFalse);

    final booking = await state.createBooking(
      tripId: 10,
      segmentId: '5',
      seats: const ['1A'],
      paymentChannel: 'bank_transfer',
      bankAccountId: '4',
      transferReference: 'REF-100',
      passengers: const [
        {
          'seat_id': '1A',
          'full_name_ar': 'أحمد صالح',
          'gender': 'male',
          'phone_country_code': '+967',
          'phone': '777000000',
          'passport_number': 'P12345',
          'birth_date': '1995-05-01',
          'birth_place': 'صنعاء',
          'passport_issue_date': '2023-01-10',
          'passport_issue_place': 'صنعاء',
        },
      ],
    );
    expect(bookingReq.headers['Authorization'], 'Bearer bearer-xyz');
    expect(bookingReq.headers['X-CSRF-Token'], 'csrf-99');
    final decoded = jsonDecode(bookingReq.body) as Map<String, dynamic>;
    expect(decoded['trip_id'], 10);
    expect(decoded['segment_id'], 5);
    expect(decoded['bank_id'], 4);
    expect(decoded['reference_number'], 'REF-100');
    expect(decoded['seats'], ['1A']);
    expect(booking.bookingNumber, 'RHL-99');
  });

  test('login 202 triggers pendingOtp, 422 parses details, and 403 CSRF_VALIDATION_FAILED retries via health', () async {
    var resetAttempt = 0;
    final routes = <String?>[];
    final client = MockClient((request) async {
      final route = request.url.queryParameters['route'];
      routes.add(route);
      if (route == 'auth/login') {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'مطلوب رمز تحقق',
            'data': {
              'otp_required': true,
              'challenge_id': 'ch-202',
              'destination': '+96777***11',
            },
          }),
          202,
        );
      }
      if (route == 'auth/password/reset') {
        resetAttempt++;
        if (resetAttempt == 1) {
          return http.Response(
            jsonEncode({
              'success': false,
              'error_code': 'CSRF_VALIDATION_FAILED',
              'message': 'CSRF expired',
            }),
            403,
          );
        }
        expect(request.headers['X-CSRF-Token'], 'fresh-csrf');
        return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
      }
      if (route == 'health') {
        return http.Response(
          jsonEncode({'success': true, 'data': {'status': 'ok', 'csrf_token': 'fresh-csrf'}}),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'success': false,
          'error_code': 'VALIDATION_ERROR',
          'message': 'بيانات غير صالحة',
          'details': {'code': 'الرمز غير صحيح'},
        }),
        422,
      );
    });

    final api = ApiClient(
      baseUrl: 'http://100.88.166.4:8081/rihla-site/api/v1/index.php',
      httpClient: client,
      secureStore: MemorySecureStore(),
      enforceHttpsInRelease: false,
    );
    final state = AppState(api);

    final ok = await state.login('user@rihla.test', 'pass');
    expect(ok, isFalse);
    expect(state.pendingOtp?.challengeId, 'ch-202');

    final verified = await state.verifyOtp('0000');
    expect(verified, isFalse);
    expect(state.error, contains('بيانات غير صالحة'));
    expect(state.error, contains('الرمز غير صحيح'));

    await api.request('auth/password/reset', method: 'POST', body: {'challenge_id': 'ch-202', 'password': 'NewPassword123'});
    expect(routes.where((r) => r == 'health').length, 1);
  });

  test('SeatMapData parses seat_gender, booked vs unavailable states, and builds 2+2 coach rows', () {
    final map = SeatMapData.fromPayload({
      'segment_id': 8,
      'rows': 2,
      'columns': 4,
      'items': [
        {'id': 1, 'seat_code': '1', 'seat_row': 1, 'column_code': 'A', 'seat_is_available': true, 'is_booked': false},
        {'id': 2, 'seat_code': '2', 'seat_row': 1, 'column_code': 'C', 'seat_is_available': false, 'is_booked': true, 'seat_gender': 'male'},
        {'id': 3, 'seat_code': '3', 'seat_row': 1, 'column_code': 'D', 'seat_is_available': false, 'is_booked': true, 'seat_gender': 'female'},
        {'id': 48, 'seat_code': '48', 'seat_row': 2, 'column_code': '1', 'seat_is_available': false, 'is_booked': false},
        {'id': 49, 'seat_code': '49', 'seat_row': 2, 'column_code': '2', 'seat_is_available': true, 'is_booked': false},
        {'id': 50, 'seat_code': '50', 'seat_row': 2, 'column_code': '3', 'seat_is_available': true, 'is_booked': false},
        {'id': 51, 'seat_code': '51', 'seat_row': 2, 'column_code': '4', 'seat_is_available': true, 'is_booked': false},
        {'id': 52, 'seat_code': '52', 'seat_row': 2, 'column_code': '5', 'seat_is_available': true, 'is_booked': false},
      ],
    });

    expect(map.seats[1].normalizedGender, 'male');
    expect(map.seats[1].isBooked, isTrue);
    expect(map.seats[2].normalizedGender, 'female');
    expect(map.seats[3].isAvailable, isFalse);
    expect(map.seats[3].isBooked, isFalse);

    final rows = map.coachRows();
    expect(rows.length, 2);
    expect(rows[0].length, 5);
    expect(rows[0][0]?.label, '1');
    expect(rows[0][1], isNull);
    expect(rows[0][2], isNull);
    expect(rows[0][3]?.label, '2');
    expect(rows[0][4]?.label, '3');
    expect(rows[1].whereType<SeatItem>().length, 5);

    final fiveColAisleMap = SeatMapData.fromPayload({
      'rows': 1,
      'columns': 5,
      'items': [
        {'id': 1, 'seat_code': '1', 'seat_row': 1, 'column_code': 'A', 'seat_is_available': true},
        {'id': 2, 'seat_code': '2', 'seat_row': 1, 'column_code': 'D', 'seat_is_available': true},
        {'id': 3, 'seat_code': '3', 'seat_row': 1, 'column_code': 'E', 'seat_is_available': true},
      ],
    });
    final fiveColRows = fiveColAisleMap.coachRows();
    expect(fiveColRows[0][0]?.label, '1');
    expect(fiveColRows[0][1], isNull);
    expect(fiveColRows[0][2], isNull);
    expect(fiveColRows[0][3]?.label, '2');
    expect(fiveColRows[0][4]?.label, '3');
  });
}
