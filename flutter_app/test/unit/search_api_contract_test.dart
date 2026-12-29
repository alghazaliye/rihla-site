import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/core/network/api_client.dart';
import 'package:hayya_nsaffer/core/network/api_error.dart';
import 'package:hayya_nsaffer/core/security/secure_session_store.dart';
import 'package:hayya_nsaffer/data/repositories/hayya_repository.dart';
import 'package:hayya_nsaffer/domain/models/core_models.dart';
import 'package:hayya_nsaffer/presentation/state/booking_flow_controller.dart';

void main() {
  group('Search API contract (mocked HTTP; no production requests)', () {
    test('passes cities, travel date and server bus_type, then clears and re-searches', () async {
      var searchCount = 0;
      final (api, stub) = _makeApi((options) {
        if (options.queryParameters['route'] == 'trips/search') {
          searchCount++;
          if (searchCount == 1) {
            return _jsonResponse(options, 200, {
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'trip-1',
                    'company_name': 'شركة الاختبار',
                    'origin_city_name': 'صنعاء',
                    'destination_city_name': 'عدن',
                    'departure_at': '2026-12-31 08:00:00',
                    'arrival_at': '2026-12-31 14:00:00',
                    'min_price': '150',
                    'currency_code': 'SAR',
                    'available_seats': 8,
                    'bus_type': 'vip',
                  },
                ],
              },
            });
          }
          return _jsonResponse(options, 200, {
            'success': true,
            'data': {'items': []},
          });
        }
        return _jsonResponse(options, 404, {
          'success': false,
          'error_code': 'NOT_FOUND',
        });
      });
      final storage = _UnusedSessionStorage();
      final repository = HayyaRepository(api: api, storage: storage);
      final controller = BookingFlowController(repository: repository)
        ..setOrigin(const CityOption(id: '11', name: 'صنعاء'))
        ..setDestination(const CityOption(id: '22', name: 'عدن'))
        ..setTravelDate(DateTime(2026, 12, 31))
        ..setBusType('vip');

      expect(await controller.searchTrips(true), isTrue);
      expect(controller.searchResults.single.busClassLabel, 'vip');
      final firstRequest = stub.requests.first;
      expect(firstRequest.queryParameters['route'], 'trips/search');
      expect(firstRequest.queryParameters['origin_city_id'], '11');
      expect(firstRequest.queryParameters['destination_city_id'], '22');
      expect(firstRequest.queryParameters['date'], '2026-12-31');
      expect(firstRequest.queryParameters['bus_type'], 'vip');

      controller.setCarrierFilter('شركة الاختبار');
      controller.setBusType(null);
      expect(await controller.searchTrips(true), isTrue);
      expect(controller.carrierFilter, isNull);
      expect(controller.searchResults, isEmpty);
      expect(stub.requests, hasLength(2));
      expect(
        stub.requests.last.queryParameters.containsKey('bus_type'),
        isFalse,
      );
    });

    test(
      'surfaces the live-style cities 404 when all country city requests fail',
      () async {
        final (api, _) = _makeApi((options) {
          final route = options.queryParameters['route'];
          if (route == 'countries') {
            return _jsonResponse(options, 200, {
              'success': true,
              'data': {
                'items': [
                  {'id': '1', 'name_ar': 'بلد 1'},
                  {'id': '2', 'name_ar': 'بلد 2'},
                ],
              },
            });
          }
          return _jsonResponse(options, 404, {
            'success': false,
            'error_code': 'NOT_FOUND',
            'message': 'Route not found',
          });
        });
        final storage = _UnusedSessionStorage();
        final result = await HayyaRepository(
          api: api,
          storage: storage,
        ).getCities();

        expect(result.isFailure, isTrue);
        expect(result.error?.type, ApiErrorType.notFound);
        expect(result.error?.httpStatus, 404);
      },
    );
  });

  group('HTTP and transport error mapping', () {
    final expectedTypes = <int, ApiErrorType>{
      400: ApiErrorType.validation,
      401: ApiErrorType.sessionExpired,
      403: ApiErrorType.forbidden,
      404: ApiErrorType.notFound,
      422: ApiErrorType.validation,
      429: ApiErrorType.rateLimited,
      500: ApiErrorType.serverError,
      503: ApiErrorType.serverError,
    };

    for (final entry in expectedTypes.entries) {
      test('maps HTTP ${entry.key} to ${entry.value}', () async {
        final (api, _) = _makeApi(
          (options) => _jsonResponse(options, entry.key, {
            'success': false,
            'error_code': 'TEST_ERROR',
            'message': 'Test response',
          }),
        );

        final result = await api.getRoute('test');
        expect(result.isFailure, isTrue);
        expect(result.error?.type, entry.value);
        expect(result.error?.httpStatus, entry.key);
      });
    }

    test('rejects malformed JSON in a successful HTTP response', () async {
      final (api, _) = _makeApi(
        (options) => Response<String>(
          requestOptions: options,
          statusCode: 200,
          data: '<html>not JSON</html>',
          headers: Headers.fromMap({
            'content-type': ['text/html'],
          }),
        ),
      );

      final result = await api.getRoute('test');
      expect(result.isFailure, isTrue);
      expect(result.error?.type, ApiErrorType.serverError);
    });

    test(
      'maps receive timeout and connection loss to safe client errors',
      () async {
        final timeoutApi = _makeApi(
          (_) => null,
          exceptionType: DioExceptionType.receiveTimeout,
        ).$1;
        final networkApi = _makeApi(
          (_) => null,
          exceptionType: DioExceptionType.connectionError,
        ).$1;

        final timeout = await timeoutApi.getRoute('test');
        final network = await networkApi.getRoute('test');
        expect(timeout.error?.type, ApiErrorType.timeout);
        expect(network.error?.type, ApiErrorType.networkUnavailable);
      },
    );
  });
}

(ApiClient, _ResponseInterceptor) _makeApi(
  Response<String>? Function(RequestOptions options) responseFor, {
  DioExceptionType? exceptionType,
}) {
  const baseUrl = 'https://unit-test.invalid/api/v1/';
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      responseType: ResponseType.plain,
      validateStatus: (status) => status != null && status < 600,
    ),
  );
  final interceptor = _ResponseInterceptor(
    responseFor,
    exceptionType: exceptionType,
  );
  dio.interceptors.add(interceptor);
  final api = ApiClient(
    storage: _UnusedSessionStorage(),
    dio: dio,
    baseUrlOverride: baseUrl,
  );
  return (api, interceptor);
}

Response<String> _jsonResponse(
  RequestOptions options,
  int statusCode,
  Map<String, dynamic> body,
) => Response<String>(
  requestOptions: options,
  statusCode: statusCode,
  data: jsonEncode(body),
  headers: Headers.fromMap({
    'content-type': ['application/json; charset=utf-8'],
  }),
);

class _ResponseInterceptor extends Interceptor {
  _ResponseInterceptor(this.responseFor, {this.exceptionType});

  final Response<String>? Function(RequestOptions options) responseFor;
  final DioExceptionType? exceptionType;
  final List<RequestOptions> requests = [];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    requests.add(options);
    final failureType = exceptionType;
    if (failureType != null) {
      handler.reject(DioException(requestOptions: options, type: failureType));
      return;
    }
    final response = responseFor(options);
    if (response == null) {
      handler.reject(
        DioException(requestOptions: options, type: DioExceptionType.unknown),
      );
      return;
    }
    handler.resolve(response);
  }
}

class _UnusedSessionStorage implements SessionStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
