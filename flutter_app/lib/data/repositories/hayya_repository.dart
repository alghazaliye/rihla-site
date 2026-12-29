import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_error.dart';
import '../../core/security/secure_session_store.dart';
import '../../domain/models/booking_models.dart';
import '../../domain/models/config_models.dart';
import '../../domain/models/core_models.dart';
import '../../domain/models/visual_layout_models.dart';

/// Unified repository speaking directly to the production PHP API
/// (`https://hayyansaffer.mihosting.site/api/v1/index.php?route=...`).
class HayyaRepository {
  HayyaRepository({required this.api, required this.storage});

  final ApiClient api;
  final SessionStorage storage;

  // --- Health & Remote Config ---
  Future<ApiResult<bool>> checkHealth() async {
    final res = await api.getRoute('health');
    if (res.isFailure) return ApiResult.failure(res.error!);
    final data = res.data!;
    final csrf = data['csrf_token']?.toString();
    if (csrf != null && csrf.isNotEmpty) {
      await storage.saveCsrfToken(csrf);
    }
    return ApiResult.success(true);
  }

  Future<ApiResult<AppStatusInfo>> getAppStatus() async {
    final res = await api.getRoute('app/status');
    return res.fold(
      onSuccess: (data) => ApiResult.success(AppStatusInfo.fromJson(data)),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<AppRemoteSettings>> getAppSettings() async {
    final res = await api.getRoute('settings/android-app');
    return res.fold(
      onSuccess: (data) => ApiResult.success(AppRemoteSettings.fromJson(data)),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<AppVersionInfo>> checkAppVersion(
    String currentVersion,
  ) async {
    final res = await api.getRoute(
      'app/version',
      query: {'current': currentVersion},
    );
    return res.fold(
      onSuccess: (data) => ApiResult.success(AppVersionInfo.fromJson(data)),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<HomeBannerItem>>> getHomeBanners({
    String? category,
  }) async {
    final res = await api.getRoute(
      'settings/android-app/home',
      query: {
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
    return res.fold(
      onSuccess: (data) {
        final items =
            _extractList(data, [
                'items',
                'elements',
                'banners',
              ]).map(HomeBannerItem.fromJson).toList()
              ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        return ApiResult.success(items);
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<HomeBannerItem>>> getAppMedia({
    String? category,
  }) async {
    final res = await api.getRoute(
      'settings/android-app/media',
      query: {
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
    return res.fold(
      onSuccess: (data) {
        final items =
            _extractList(data, [
                'items',
                'elements',
                'banners',
              ]).map(HomeBannerItem.fromJson).toList()
              ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        return ApiResult.success(items);
      },
      onFailure: ApiResult.failure,
    );
  }

  /// حزمة المزامنة الموحّدة: تجلب الإعدادات + الأقسام + التصاميم المنشورة.
  ///
  /// يدعم `since_revision`: عند مطابقته لنسخة الخادم تُعاد استجابة خفيفة
  /// (`up_to_date = true`) بدون تصاميم، فيُحتفظ بالنسخة المخزّنة.
  ///
  /// ملاحظة: لنقل التحديثات فورًا حتى لو لم يُرفع `config_revision` على الخادم،
  /// يمرّر `force` قيمة 0 لجلب الحزمة الكاملة عند التحديث اليدوي.
  Future<ApiResult<AppLayoutBundle>> syncAppConfig({
    int sinceRevision = 0,
    bool force = false,
    String? currentVersion,
  }) async {
    final res = await api.getRoute(
      'settings/android-app/sync',
      query: {
        'since_revision': force ? 0 : sinceRevision,
        if (currentVersion != null && currentVersion.isNotEmpty)
          'current': currentVersion,
      },
    );
    return res.fold(
      onSuccess: (data) => ApiResult.success(AppLayoutBundle.fromJson(data)),
      onFailure: ApiResult.failure,
    );
  }

  /// يجلب تصاميم مصمم التطبيق المرئي المنشورة فقط (يتجاهل المسودات).
  Future<ApiResult<List<VisualLayoutScreen>>> getPublishedLayouts({
    String? screenKey,
  }) async {
    final res = await api.getRoute(
      'settings/android-app/layouts',
      query: {
        if (screenKey != null && screenKey.isNotEmpty) 'screen': screenKey,
      },
    );
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items'])
            .map(VisualLayoutScreen.fromJson)
            .where((s) => s.screenKey.isNotEmpty)
            .toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  // --- Auth Settings ---
  Future<ApiResult<LoginMethodsConfig>> getLoginMethods() async {
    final res = await api.getRoute('settings/login-methods');
    return res.fold(
      onSuccess: (data) => ApiResult.success(LoginMethodsConfig.fromJson(data)),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<PhoneCountryOption>>> getPhoneCountries() async {
    final res = await api.getRoute('settings/phone-countries');
    return res.fold(
      onSuccess: (data) {
        final list = _extractList(data, ['items', 'countries'])
            .map(PhoneCountryOption.fromJson)
            .where((c) => c.code.isNotEmpty)
            .toList();
        return ApiResult.success(list);
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<GoogleAuthConfig>> getGoogleAuthSettings() async {
    final res = await api.getRoute('auth/google/settings');
    return res.fold(
      onSuccess: (data) => ApiResult.success(GoogleAuthConfig.fromJson(data)),
      onFailure: ApiResult.failure,
    );
  }

  // --- Auth & Account ---
  Future<ApiResult<UserProfile>> getCurrentUser() async {
    final res = await api.getRoute('auth/me');
    return res.fold(
      onSuccess: (data) {
        final userMap = data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : data;
        return ApiResult.success(UserProfile.fromJson(userMap));
      },
      onFailure: ApiResult.failure,
    );
  }

  /// Signs in via `POST auth/login` with `otp_mode: true` (matching website flow).
  /// Returns either direct authenticated user (HTTP 200) or OTP challenge (HTTP 202).
  Future<ApiResult<LoginOutcome>> login(
    String identifier,
    String password, {
    bool otpMode = true,
  }) async {
    final res = await api.postRoute(
      'auth/login',
      body: {
        'identifier': identifier.trim(),
        'password': password,
        'otp_mode': otpMode,
      },
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    return _parseLoginOutcome(res.data!, defaultPurpose: 'login');
  }

  /// Signs in via `POST auth/google/login` sending only Google `id_token` (never any client secret).
  Future<ApiResult<LoginOutcome>> loginWithGoogle({
    required String idToken,
    String channel = 'app',
  }) async {
    final res = await api.postRoute(
      'auth/google/login',
      body: {'id_token': idToken.trim(), 'channel': channel},
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    return _parseLoginOutcome(res.data!, defaultPurpose: 'login');
  }

  Future<ApiResult<LoginOutcome>> _parseLoginOutcome(
    Map<String, dynamic> data, {
    required String defaultPurpose,
  }) async {
    final csrf = data['csrf_token']?.toString();
    if (csrf != null && csrf.isNotEmpty) {
      await storage.saveCsrfToken(csrf);
    }
    final token = (data['token'] ?? data['access_token'] ?? '').toString();
    if (token.isNotEmpty) {
      await storage.saveBearerToken(token);
    }
    final status = int.tryParse((data['_http_status'] ?? '').toString()) ?? 200;
    final challengeId = (data['challenge_id'] ?? '').toString().trim();
    if (_toBool(data['otp_required']) ||
        (status == 202 && challengeId.isNotEmpty) ||
        challengeId.isNotEmpty) {
      return ApiResult.success(
        LoginOutcome.otpRequired(OtpChallenge.fromJson(data, defaultPurpose)),
      );
    }
    final userMap = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : data;
    return ApiResult.success(
      LoginOutcome.authenticated(UserProfile.fromJson(userMap)),
    );
  }

  /// Step B of progressive registration: verify ownership of email or E.164 phone via OTP.
  Future<ApiResult<OtpChallenge>> startRegistrationIdentity({
    required String method,
    String? email,
    String? phone,
    String? channel,
  }) async {
    final normalizedMethod = method.trim().toLowerCase() == 'phone'
        ? 'phone'
        : 'email';
    final body = <String, dynamic>{
      'method': normalizedMethod,
      if (normalizedMethod == 'email') 'email': (email ?? '').trim(),
      if (normalizedMethod == 'phone') 'phone': (phone ?? '').trim(),
      if (channel != null && channel.trim().isNotEmpty)
        'channel': channel.trim().toLowerCase(),
    };
    final res = await api.postRoute('auth/registration/identity', body: body);
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        OtpChallenge.fromJson(data, 'registration_identity'),
      ),
      onFailure: ApiResult.failure,
    );
  }

  /// Step 4 (Google registration): sends ONLY `id_token` to `POST auth/google/register`.
  /// Returns `authenticated` / `otp_required` (existing sub) or `complete_registration` (new user).
  /// Email conflicts return HTTP 409 `GOOGLE_EMAIL_EXISTS_SIGN_IN_TO_LINK` (no auto-link).
  Future<ApiResult<GoogleRegisterOutcome>> startGoogleRegistration({
    required String idToken,
    String channel = 'app',
  }) async {
    final res = await api.postRoute(
      'auth/google/register',
      body: {'id_token': idToken.trim(), 'channel': channel},
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final data = res.data!;
    final csrf = data['csrf_token']?.toString();
    if (csrf != null && csrf.isNotEmpty) {
      await storage.saveCsrfToken(csrf);
    }
    final token = (data['token'] ?? data['access_token'] ?? '').toString();
    if (token.isNotEmpty) {
      await storage.saveBearerToken(token);
    }
    final mode = (data['mode'] ?? '').toString().trim().toLowerCase();
    final status = int.tryParse((data['_http_status'] ?? '').toString()) ?? 200;
    final challengeId = (data['challenge_id'] ?? '').toString().trim();
    if (mode == 'complete_registration') {
      return ApiResult.success(
        GoogleRegisterOutcome.completeRegistration(
          email: (data['email'] ?? '').toString().trim(),
          emailVerified: _toBool(data['email_verified']),
          fullName: (data['full_name'] ?? '').toString().trim(),
          pictureUrl: (data['picture'] ?? '').toString().trim(),
          expiresIn:
              int.tryParse((data['expires_in'] ?? '1800').toString()) ?? 1800,
        ),
      );
    }
    if (mode == 'otp_required' ||
        _toBool(data['otp_required']) ||
        (status == 202 && challengeId.isNotEmpty)) {
      return ApiResult.success(
        GoogleRegisterOutcome.otpRequired(OtpChallenge.fromJson(data, 'login')),
      );
    }
    final userMap = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : data;
    return ApiResult.success(
      GoogleRegisterOutcome.authenticated(UserProfile.fromJson(userMap)),
    );
  }

  /// Step C of progressive registration: completes account creation after identity verification.
  /// On the phone registration path, `email` is ALWAYS passed as empty string `''`.
  Future<ApiResult<UserProfile>> completeRegistration({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    String? passwordConfirmation,
    String? method,
    String? countryId,
    String? cityId,
  }) async {
    final normalizedMethod = (method ?? '').trim().toLowerCase();
    final body = <String, dynamic>{
      'full_name': fullName.trim(),
      'email': normalizedMethod == 'phone' ? '' : email.trim(),
      'phone': phone.trim(),
      'password': password,
      if (passwordConfirmation != null)
        'password_confirmation': passwordConfirmation,
      if (normalizedMethod.isNotEmpty) 'method': normalizedMethod,
      if (countryId != null && countryId.trim().isNotEmpty)
        'country_id': int.tryParse(countryId.trim()) ?? countryId.trim(),
      if (cityId != null && cityId.trim().isNotEmpty)
        'city_id': int.tryParse(cityId.trim()) ?? cityId.trim(),
    };
    final res = await api.postRoute('auth/registration/complete', body: body);
    if (res.isFailure) return ApiResult.failure(res.error!);
    final data = res.data!;
    final csrf = data['csrf_token']?.toString();
    if (csrf != null && csrf.isNotEmpty) {
      await storage.saveCsrfToken(csrf);
    }
    final token = (data['token'] ?? data['access_token'] ?? '').toString();
    if (token.isNotEmpty) {
      await storage.saveBearerToken(token);
    }
    final userMap = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : data;
    return ApiResult.success(UserProfile.fromJson(userMap));
  }

  Future<ApiResult<GoogleLinkStatus>> getGoogleLinkStatus() async {
    final res = await api.getRoute('auth/google/status');
    return res.fold(
      onSuccess: (data) => ApiResult.success(GoogleLinkStatus.fromJson(data)),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> linkGoogleAccount({required String idToken}) async {
    final res = await api.postRoute(
      'auth/google/link',
      body: {'id_token': idToken.trim()},
    );
    return res.fold(
      onSuccess: (data) => ApiResult.success(_toBool(data['linked'] ?? true)),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> unlinkGoogleAccount() async {
    final res = await api.deleteRoute('auth/google/link');
    return res.fold(
      onSuccess: (_) => ApiResult.success(true),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<UserProfile>> register({
    required String fullName,
    required String email,
    required String phoneCountryCode,
    required String phone,
    required String countryId,
    required String cityId,
    required String password,
  }) async {
    final res = await api.postRoute(
      'auth/register',
      body: {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'phone_country_code': phoneCountryCode.trim(),
        'phone': phone.trim(),
        'country_id': countryId,
        'city_id': cityId,
        'password': password,
      },
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final data = res.data!;
    final token = (data['token'] ?? data['access_token'] ?? '').toString();
    if (token.isNotEmpty) {
      await storage.saveBearerToken(token);
    }
    final userMap = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : data;
    return ApiResult.success(UserProfile.fromJson(userMap));
  }

  Future<ApiResult<OtpChallenge>> requestOtp({
    required String route,
    required Map<String, dynamic> body,
    required String purpose,
  }) async {
    final res = await api.postRoute(route, body: body);
    return res.fold(
      onSuccess: (data) =>
          ApiResult.success(OtpChallenge.fromJson(data, purpose)),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<Map<String, dynamic>>> verifyOtp({
    required String challengeId,
    required String code,
  }) async {
    final res = await api.postRoute(
      'auth/otp/verify',
      body: {'challenge_id': challengeId, 'code': code.trim()},
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final data = res.data!;
    final token = (data['token'] ?? data['access_token'] ?? '').toString();
    if (token.isNotEmpty) {
      await storage.saveBearerToken(token);
    }
    return ApiResult.success(data);
  }

  Future<ApiResult<bool>> resetPassword({
    required String challengeId,
    required String newPassword,
  }) async {
    final res = await api.postRoute(
      'auth/password/reset',
      body: {'challenge_id': challengeId, 'password': newPassword},
    );
    return res.fold(
      onSuccess: (_) => ApiResult.success(true),
      onFailure: ApiResult.failure,
    );
  }

  Future<void> logout() async {
    await api.postRoute('auth/logout');
    await storage.clearSession();
  }

  Future<ApiResult<UserProfile>> updateProfile({
    required String fullName,
    required String email,
    required String phoneCountryCode,
    required String phone,
  }) async {
    final res = await api.putRoute(
      'auth/me',
      body: {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'phone_country_code': phoneCountryCode.trim(),
        'phone': phone.trim(),
      },
    );
    return res.fold(
      onSuccess: (data) {
        final userMap = data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : data;
        return ApiResult.success(UserProfile.fromJson(userMap));
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<UserProfile>> uploadProfileImage(
    String filePath,
    String fileName,
  ) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    final res = await api.postRoute(
      'auth/me/profile-image',
      body: form,
      isMultipart: true,
    );
    return res.fold(
      onSuccess: (data) {
        final userMap = data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : data;
        return ApiResult.success(UserProfile.fromJson(userMap));
      },
      onFailure: ApiResult.failure,
    );
  }

  // --- Locations & Trips ---
  Future<ApiResult<List<CountryOption>>> getCountries() async {
    final res = await api.getRoute('countries');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(CountryOption.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<CityOption>>> getCities({String? countryId}) async {
    if (countryId != null && countryId.isNotEmpty) {
      final res = await api.getRoute(
        'cities',
        query: {'country_id': countryId},
      );
      return res.fold(
        onSuccess: (data) => ApiResult.success(
          _extractList(data, ['items']).map(CityOption.fromJson).toList(),
        ),
        onFailure: ApiResult.failure,
      );
    }
    final countriesRes = await getCountries();
    if (countriesRes.isFailure) return ApiResult.failure(countriesRes.error!);
    final all = <CityOption>[];
    ApiError? firstError;
    var successfulCountryRequests = 0;
    for (final c in countriesRes.data!) {
      final r = await getCities(countryId: c.id);
      if (r.isSuccess) {
        successfulCountryRequests++;
        all.addAll(r.data ?? const []);
      } else {
        firstError ??= r.error;
      }
    }
    if (countriesRes.data!.isNotEmpty &&
        successfulCountryRequests == 0 &&
        firstError != null) {
      return ApiResult.failure(firstError);
    }
    return ApiResult.success(all);
  }

  /// Fetches real active carriers from `GET companies` including server-aggregated `bus_types`.
  Future<ApiResult<List<CompanyItem>>> getCompanies() async {
    final res = await api.getRoute('companies');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items', 'companies'])
            .map(CompanyItem.fromJson)
            .where((c) => c.displayName.isNotEmpty)
            .toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<TripSummary>>> getUpcomingTrips({
    int limit = 20,
  }) async {
    final res = await api.getRoute('trips/upcoming', query: {'limit': limit});
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(TripSummary.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<TripSummary>>> searchTrips({
    required String originCityId,
    required String destinationCityId,
    required String date,
    String? busType,
  }) async {
    final res = await api.getRoute(
      'trips/search',
      query: {
        'origin_city_id': originCityId,
        'destination_city_id': destinationCityId,
        'date': date,
        if (busType != null && busType.isNotEmpty) 'bus_type': busType,
      },
    );
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(TripSummary.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<TripDetail>> getTripDetail(String tripId) async {
    final res = await api.getRoute('trips/$tripId');
    return res.fold(
      onSuccess: (data) {
        final item = data['item'] is Map<String, dynamic>
            ? data['item'] as Map<String, dynamic>
            : data;
        final stops = _extractList(item, [
          'stops',
        ]).map(TripStop.fromJson).toList();
        final segments = _extractList(item, [
          'segments',
        ]).map(TripSegment.fromJson).toList();
        final amenities = <String>[];
        final rawFeatures = item['features'] ?? item['amenities'];
        if (rawFeatures is List) {
          for (final f in rawFeatures) {
            amenities.add(
              f is Map
                  ? (f['name_ar'] ?? f['name'] ?? '').toString()
                  : f.toString(),
            );
          }
        }
        final summary = TripSummary.fromJson({
          ...item,
          if (segments.isNotEmpty && item['default_segment_id'] == null)
            'default_segment_id': segments.first.id,
          if (segments.isNotEmpty &&
              (item['min_price'] == null || item['min_price'] == 0))
            'min_price': segments.first.priceAmount,
        });
        return ApiResult.success(
          TripDetail(
            summary: summary,
            stops: stops,
            segments: segments,
            amenities: amenities.where((e) => e.isNotEmpty).toList(),
          ),
        );
      },
      onFailure: ApiResult.failure,
    );
  }

  /// Resolves missing `segmentId` automatically from `trips/{id}` to prevent HTTP 422.
  Future<ApiResult<SeatMapData>> getSeatMap({
    required String tripId,
    String? segmentId,
  }) async {
    var resolvedSegment = segmentId?.trim();
    if (resolvedSegment == null || resolvedSegment.isEmpty) {
      final detailRes = await getTripDetail(tripId);
      if (detailRes.isSuccess) {
        final d = detailRes.data!;
        resolvedSegment =
            d.summary.defaultSegmentId ??
            (d.segments.isNotEmpty ? d.segments.first.id : null);
      }
    }
    final res = await api.getRoute(
      'trips/$tripId/seats',
      query: {
        if (resolvedSegment != null && resolvedSegment.isNotEmpty)
          'segment_id': resolvedSegment,
      },
    );
    return res.fold(
      onSuccess: (data) {
        final seats = _extractList(data, [
          'seats',
          'items',
        ]).map(BusSeat.fromJson).toList();
        return ApiResult.success(
          SeatMapData(
            tripId: tripId,
            segmentId: resolvedSegment,
            seats: seats,
            columns: int.tryParse((data['columns'] ?? '4').toString()) ?? 4,
            currencyCode: (data['currency_code'] ?? 'SAR').toString(),
          ),
        );
      },
      onFailure: ApiResult.failure,
    );
  }

  // --- Bookings, Payments & Tickets ---
  Future<ApiResult<List<PaymentChannelOption>>> getPaymentOptions() async {
    final res = await api.getRoute('payment-options');
    return res.fold(
      onSuccess: (data) {
        final rawChannels = _extractList(data, [
          'channels',
          'items',
          'payment_options',
        ]);
        final bankRaw = _extractList(data, ['banks', 'bank_accounts']);
        final banks = bankRaw
            .map(
              (b) => BankAccountOption(
                id: (b['id'] ?? '').toString(),
                bankName: (b['name_ar'] ?? b['bank_name'] ?? b['name'] ?? '')
                    .toString(),
                accountHolder:
                    (b['account_name_ar'] ??
                            b['account_holder'] ??
                            b['account_name'] ??
                            '')
                        .toString(),
                accountNumber: (b['account_number'] ?? '').toString(),
                iban: b['iban']?.toString(),
              ),
            )
            .toList();
        if (rawChannels.isNotEmpty) {
          final list = rawChannels.map((c) {
            final code = (c['code'] ?? c['channel'] ?? 'bank_transfer')
                .toString();
            return PaymentChannelOption(
              code: code,
              name: (c['name_ar'] ?? c['name'] ?? code).toString(),
              requiresReceiptUpload:
                  _toBool(c['requires_receipt_upload']) ||
                  code.toLowerCase().contains('bank'),
              requiresTransferReference:
                  _toBool(c['requires_transfer_reference']) ||
                  code.toLowerCase().contains('bank'),
              bankAccounts: code.toLowerCase().contains('bank')
                  ? banks
                  : const [],
            );
          }).toList();
          return ApiResult.success(list);
        }

        // Spec §8.1 shape: settings flags + banks[] + gateway.providers[]
        final settings = data['settings'] is Map<String, dynamic>
            ? data['settings'] as Map<String, dynamic>
            : const <String, dynamic>{};
        final gateway = data['gateway'] is Map<String, dynamic>
            ? data['gateway'] as Map<String, dynamic>
            : const <String, dynamic>{};
        final providers = _extractList(gateway, ['providers']);
        final synthesized = <PaymentChannelOption>[];
        if (providers.isNotEmpty) {
          final first = providers.first;
          synthesized.add(
            PaymentChannelOption(
              code: 'gateway',
              name:
                  (first['display_name_ar'] ??
                          first['provider_name'] ??
                          'الدفع الإلكتروني')
                      .toString(),
            ),
          );
        }
        if (_toBool(settings['allow_bank_transfer']) || banks.isNotEmpty) {
          synthesized.add(
            PaymentChannelOption(
              code: 'bank_transfer',
              name: 'تحويل بنكي',
              requiresReceiptUpload: true,
              requiresTransferReference: true,
              bankAccounts: banks,
            ),
          );
        }
        if (_toBool(settings['allow_company_payment'])) {
          synthesized.add(
            const PaymentChannelOption(
              code: 'company',
              name: 'الدفع لدى الشركة',
            ),
          );
        }
        if (_toBool(settings['allow_agent_payment'])) {
          synthesized.add(
            const PaymentChannelOption(code: 'agent', name: 'الدفع عبر الوكيل'),
          );
        }
        return ApiResult.success(synthesized);
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<BookingRecord>> createBooking({
    required String tripId,
    required String segmentId,
    required List<String> seatIds,
    required List<PassengerFormData> passengers,
    required String paymentChannel,
    String? bankId,
    String? referenceNumber,
  }) async {
    final res = await api.postRoute(
      'bookings',
      body: {
        'trip_id': int.tryParse(tripId) ?? tripId,
        'segment_id': int.tryParse(segmentId) ?? segmentId,
        'seats': seatIds,
        'passengers': passengers.map((p) => p.toApiJson()).toList(),
        'payment_channel': paymentChannel,
        if (bankId != null && bankId.isNotEmpty)
          'bank_id': int.tryParse(bankId) ?? bankId,
        if (referenceNumber != null && referenceNumber.trim().isNotEmpty)
          'reference_number': referenceNumber.trim(),
      },
    );
    return res.fold(
      onSuccess: (data) {
        final b = data['booking'] is Map<String, dynamic>
            ? data['booking'] as Map<String, dynamic>
            : data;
        return ApiResult.success(BookingRecord.fromJson(b));
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> uploadReceipt({
    required String bookingId,
    required String filePath,
    required String fileName,
    String? paymentChannel,
    String? bankId,
    String? referenceNumber,
  }) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
      if (paymentChannel != null) 'payment_channel': paymentChannel,
      if (bankId != null) 'bank_id': bankId,
      if (referenceNumber != null && referenceNumber.isNotEmpty)
        'reference_number': referenceNumber,
    });
    final res = await api.postRoute(
      'bookings/$bookingId/receipt',
      body: form,
      isMultipart: true,
    );
    return res.fold(
      onSuccess: (_) => ApiResult.success(true),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<HostedPaymentAttempt>> startHostedPayment(
    String bookingId,
  ) async {
    final res = await api.postRoute('bookings/$bookingId/payments/hosted');
    return res.fold(
      onSuccess: (data) {
        final p = data['attempt'] is Map<String, dynamic>
            ? data['attempt'] as Map<String, dynamic>
            : data;
        return ApiResult.success(
          HostedPaymentAttempt(
            id: (p['id'] ?? '').toString(),
            state: (p['state'] ?? p['status'] ?? 'created').toString(),
            checkoutUrl: p['checkout_url']?.toString(),
            bookingId: bookingId,
          ),
        );
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<BookingRecord>>> getBookings() async {
    final res = await api.getRoute('bookings');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(BookingRecord.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<BookingRecord>> getBookingDetail(String bookingId) async {
    final res = await api.getRoute('bookings/$bookingId');
    return res.fold(
      onSuccess: (data) {
        final b = data['booking'] is Map<String, dynamic>
            ? data['booking'] as Map<String, dynamic>
            : data;
        return ApiResult.success(BookingRecord.fromJson(b));
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> cancelBooking(String bookingId, String reason) async {
    final res = await api.postRoute(
      'bookings/$bookingId/cancel',
      body: {'reason': reason.trim()},
    );
    return res.fold(
      onSuccess: (_) => ApiResult.success(true),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> submitBookingReview(
    String bookingId,
    int rating,
    String comment,
  ) async {
    final res = await api.postRoute(
      'bookings/$bookingId/review',
      body: {'rating': rating, 'comment': comment.trim()},
    );
    return res.fold(
      onSuccess: (_) => ApiResult.success(true),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<TicketRecord>>> getTickets() async {
    final res = await api.getRoute('tickets');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(TicketRecord.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<TicketRecord>> verifyTicketQr(String qrToken) async {
    final res = await api.getRoute(
      'tickets/verify/${Uri.encodeComponent(qrToken.trim())}',
    );
    return res.fold(
      onSuccess: (data) {
        final t = data['ticket'] is Map<String, dynamic>
            ? data['ticket'] as Map<String, dynamic>
            : data;
        return ApiResult.success(TicketRecord.fromJson(t));
      },
      onFailure: ApiResult.failure,
    );
  }

  // --- Notifications, Saved Passengers, Security & Support ---
  Future<ApiResult<List<AppNotification>>> getNotifications() async {
    final res = await api.getRoute('notifications');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(AppNotification.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> markNotificationRead(String id) async {
    final res = await api.putRoute('notifications/$id/read');
    return res.fold(
      onSuccess: (_) => ApiResult.success(true),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<SavedPassenger>>> getSavedPassengers() async {
    final res = await api.getRoute('me/passengers');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, [
          'items',
          'passengers',
        ]).map(SavedPassenger.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> createSavedPassenger(
    Map<String, dynamic> payload,
  ) async {
    final res = await api.postRoute('me/passengers', body: payload);
    return res.fold(
      onSuccess: (_) => ApiResult.success(true),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> deleteSavedPassenger(String id) async {
    final res = await api.deleteRoute('me/passengers/$id');
    return res.fold(
      onSuccess: (_) => ApiResult.success(true),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<UserSessionItem>>> getSessions() async {
    final res = await api.getRoute('auth/me/sessions');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(UserSessionItem.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> revokeOtherSessions() async {
    final res = await api.postRoute('auth/me/sessions/revoke-others');
    return res.fold(
      onSuccess: (_) => ApiResult.success(true),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<TrustedDeviceItem>>> getTrustedDevices() async {
    final res = await api.getRoute('me/devices');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, [
          'items',
          'devices',
        ]).map(TrustedDeviceItem.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<ContactChannelItem>>> getContactChannels() async {
    final res = await api.getRoute('contact-channels');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(ContactChannelItem.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<CmsPageItem>>> getCmsPages() async {
    final res = await api.getRoute('cms/pages');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(CmsPageItem.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<CmsPageItem>> getCmsPage(String slug) async {
    final res = await api.getRoute('cms/pages/$slug');
    return res.fold(
      onSuccess: (data) {
        final p = data['page'] is Map<String, dynamic>
            ? data['page'] as Map<String, dynamic>
            : data;
        return ApiResult.success(CmsPageItem.fromJson(p));
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> sendContactMessage({
    required String name,
    required String contact,
    required String message,
  }) async {
    final res = await api.postRoute(
      'contact-messages',
      body: {
        'name': name.trim(),
        'email': contact.trim(),
        'message': message.trim(),
      },
    );
    return res.fold(
      onSuccess: (_) => ApiResult.success(true),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<TimezoneOption>>> getTimezones() async {
    final res = await api.getRoute('timezones');
    return res.fold(
      onSuccess: (data) {
        final items = _extractList(data, ['items', 'timezones']);
        return ApiResult.success(
          items
              .map(
                (t) => TimezoneOption(
                  id: (t['id'] ?? t['name'] ?? t['timezone'] ?? 'Asia/Riyadh')
                      .toString(),
                  labelAr: (t['label_ar'] ?? t['name_ar'] ?? t['id'] ?? '')
                      .toString(),
                  labelEn: (t['label_en'] ?? t['name_en'] ?? t['id'] ?? '')
                      .toString(),
                ),
              )
              .toList(),
        );
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> updateMyTimezone(String tz) async {
    final res = await api.putRoute('me/timezone', body: {'timezone': tz});
    if (res.isFailure) return ApiResult.failure(res.error!);
    await storage.setTimezone(tz);
    return ApiResult.success(true);
  }

  Future<void> setServerLanguage(String code) async {
    await api.postRoute('language/set', body: {'language': code});
  }

  // --- Extended Parity Endpoints ---
  Future<ApiResult<List<AppSectionItem>>> getAppSections() async {
    final res = await api.getRoute('settings/android-app/sections');
    if (res.isFailure) return ApiResult.failure(res.error!);
    final list = _extractList(res.data!, ['items', 'sections']);
    return ApiResult.success(list.map(AppSectionItem.fromJson).toList());
  }

  Future<ApiResult<RegistrationSettings>> getRegistrationSettings() async {
    final res = await api.getRoute('settings/registration');
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(RegistrationSettings.fromJson(res.data!));
  }

  Future<ApiResult<List<PassengerFieldRule>>> getPassengerFields() async {
    final res = await api.getRoute(
      'settings/passenger-fields',
      query: {'channel': 'app'},
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final list = _extractList(res.data!, ['fields', 'items']);
    return ApiResult.success(list.map(PassengerFieldRule.fromJson).toList());
  }

  Future<ApiResult<FeePolicy>> getFeePolicy({String? companyId}) async {
    final res = await api.getRoute(
      'fee-policy',
      query: {
        if (companyId != null && companyId.isNotEmpty) 'company_id': companyId,
      },
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final d = res.data!['policy'] is Map<String, dynamic>
        ? res.data!['policy'] as Map<String, dynamic>
        : res.data!;
    return ApiResult.success(FeePolicy.fromJson(d));
  }

  Future<ApiResult<List<BookingRequestRecord>>> getBookingRequests() async {
    final res = await api.getRoute('booking-requests');
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(
      _extractList(res.data!, [
        'items',
        'requests',
      ]).map(BookingRequestRecord.fromJson).toList(),
    );
  }

  Future<ApiResult<bool>> createBookingRequest({
    required String bookingId,
    required String requestType,
    required String reason,
  }) async {
    final res = await api.postRoute(
      'booking-requests',
      body: {
        'booking_id': int.tryParse(bookingId) ?? bookingId,
        'request_type': requestType,
        'reason': reason.trim(),
      },
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(true);
  }

  Future<ApiResult<HostedPaymentAttempt>> getPaymentAttempt(
    String attemptId,
  ) async {
    final res = await api.getRoute('payments/attempts/$attemptId');
    if (res.isFailure) return ApiResult.failure(res.error!);
    final p = res.data!['attempt'] is Map<String, dynamic>
        ? res.data!['attempt'] as Map<String, dynamic>
        : res.data!;
    return ApiResult.success(
      HostedPaymentAttempt(
        id: (p['id'] ?? attemptId).toString(),
        state: (p['state'] ?? p['status'] ?? 'pending').toString(),
        checkoutUrl: p['checkout_url']?.toString(),
        bookingId: (p['booking_id'] ?? '').toString(),
      ),
    );
  }

  Future<ApiResult<String>> uploadPassportDocument({
    required String filePath,
    required String fileName,
    String? passengerId,
    String? bookingId,
  }) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
      if (passengerId != null && passengerId.isNotEmpty)
        'passenger_id': passengerId,
      if (bookingId != null && bookingId.isNotEmpty) 'booking_id': bookingId,
    });
    final res = await api.postRoute(
      'documents/passport',
      body: form,
      isMultipart: true,
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final path = (res.data!['path'] ?? res.data!['file_path'] ?? '').toString();
    return ApiResult.success(path);
  }

  Future<ApiResult<bool>> updateSavedPassenger(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final res = await api.putRoute('me/passengers/$id', body: payload);
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(true);
  }

  Future<ApiResult<OtpChannelsBundle>> getOtpChannelsBundle({
    String? email,
    String? phone,
  }) async {
    final res = await api.getRoute(
      'auth/otp/channels',
      query: {
        if (email != null && email.isNotEmpty) 'email': email,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final data = res.data!;
    final settingsMap = data['settings'] is Map<String, dynamic>
        ? data['settings'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final settings = OtpPublicSettings.fromJson(settingsMap);
    final raw = data['channels'] ?? data['items'];
    final out = <OtpChannelOption>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map &&
            item['enabled'] != null &&
            !_toBool(item['enabled'])) {
          continue;
        }
        final opt = OtpChannelOption.fromJson(item);
        if (opt.channel.isNotEmpty) out.add(opt);
      }
    }
    return ApiResult.success(
      OtpChannelsBundle(settings: settings, channels: out),
    );
  }

  Future<ApiResult<List<String>>> getOtpChannels({
    String? email,
    String? phone,
  }) async {
    final bundle = await getOtpChannelsBundle(email: email, phone: phone);
    if (bundle.isFailure) return ApiResult.failure(bundle.error!);
    return ApiResult.success(
      bundle.data!.channels.map((e) => e.channel).toList(),
    );
  }

  Future<ApiResult<OtpChallenge>> resendOtp(
    String challengeId, {
    String? channel,
  }) async {
    final res = await api.postRoute(
      'auth/otp/resend',
      body: {
        'challenge_id': challengeId,
        if (channel != null && channel.isNotEmpty) 'channel': channel,
      },
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(OtpChallenge.fromJson(res.data!, 'resend'));
  }

  Future<ApiResult<OtpChallenge>> requestVerification(
    String field, {
    String? value,
  }) async {
    final cleanField = field.trim().toLowerCase();
    final res = await api.postRoute(
      'auth/me/verification/request',
      body: {
        'field': cleanField,
        if (value != null && value.trim().isNotEmpty) 'value': value.trim(),
      },
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(
      OtpChallenge.fromJson(
        res.data!,
        cleanField == 'phone' ? 'phone_change' : 'email_change',
      ),
    );
  }

  Future<ApiResult<CustomerSavedProfile>> getCustomerProfile() async {
    final res = await api.getRoute('auth/me/customer-profile');
    if (res.isFailure) return ApiResult.failure(res.error!);
    final p = res.data!['profile'] is Map<String, dynamic>
        ? res.data!['profile'] as Map<String, dynamic>
        : res.data!;
    return ApiResult.success(CustomerSavedProfile.fromJson(p));
  }

  Future<ApiResult<bool>> updateCustomerProfile(
    CustomerSavedProfile profile,
  ) async {
    final res = await api.putRoute(
      'auth/me/customer-profile',
      body: profile.toJson(),
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(true);
  }

  Future<ApiResult<List<UserActivityItem>>> getActivity() async {
    final res = await api.getRoute('auth/me/activity');
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(
      _extractList(res.data!, [
        'items',
        'activity',
      ]).map(UserActivityItem.fromJson).toList(),
    );
  }

  Future<ApiResult<bool>> revokeSession(String sessionId) async {
    final res = await api.postRoute('auth/me/sessions/$sessionId/revoke');
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(true);
  }

  Future<ApiResult<DeviceStatusResult>> getDeviceStatus({
    String? deviceIdentifier,
  }) async {
    final id = (deviceIdentifier != null && deviceIdentifier.trim().isNotEmpty)
        ? deviceIdentifier.trim()
        : await storage.getDeviceIdentifier();
    final res = await api.postRoute(
      'me/devices/status',
      body: {'device_identifier': id},
    );
    return res.fold(
      onSuccess: (data) => ApiResult.success(DeviceStatusResult.fromJson(data)),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> trustCurrentDevice({
    String label = 'Mobile Device',
    String deviceType = 'mobile',
    String platform = 'android',
  }) async {
    final deviceId = await storage.getDeviceIdentifier();
    final res = await api.postRoute(
      'me/devices/trust',
      body: {
        'device_identifier': deviceId,
        'device_name': label,
        'device_type': deviceType,
        'platform': platform,
      },
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final deviceMap = res.data!['device'] is Map<String, dynamic>
        ? res.data!['device'] as Map<String, dynamic>
        : res.data!;
    final trustToken = deviceMap['trust_token']?.toString();
    final trustExpires = deviceMap['trust_expires_at']?.toString();
    if (trustToken != null && trustToken.isNotEmpty) {
      await storage.saveTrustToken(trustToken);
    }
    if (trustExpires != null && trustExpires.isNotEmpty) {
      await storage.saveTrustExpiresAt(trustExpires);
    }
    return ApiResult.success(true);
  }

  Future<ApiResult<bool>> untrustDevice(String deviceIdentifier) async {
    final res = await api.postRoute(
      'me/devices/untrust',
      body: {'device_identifier': deviceIdentifier},
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(true);
  }

  // --- Auth Tokens, Session Refresh & OTP Status (§3.8, §3.19, §3.20) ---
  Future<ApiResult<Map<String, dynamic>>> getOtpStatus(
    String challengeId,
  ) async {
    final res = await api.getRoute(
      'auth/otp/status',
      query: {'challenge_id': challengeId.trim()},
    );
    return res.fold(onSuccess: ApiResult.success, onFailure: ApiResult.failure);
  }

  Future<ApiResult<String>> createApiToken({
    String name = 'Hayya Android App',
  }) async {
    final res = await api.postRoute('auth/token', body: {'name': name.trim()});
    if (res.isFailure) return ApiResult.failure(res.error!);
    final token = (res.data!['token'] ?? '').toString();
    if (token.isNotEmpty) {
      await storage.saveBearerToken(token);
    }
    return ApiResult.success(token);
  }

  Future<ApiResult<UserProfile>> refreshSession() async {
    final res = await api.postRoute('auth/refresh');
    if (res.isFailure) return ApiResult.failure(res.error!);
    final data = res.data!;
    final csrf = data['csrf_token']?.toString();
    if (csrf != null && csrf.isNotEmpty) {
      await storage.saveCsrfToken(csrf);
    }
    final userMap = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : data;
    return ApiResult.success(UserProfile.fromJson(userMap));
  }

  // --- Additional Documented Public & Reference Routes (§4, §8.4, §11, §12) ---
  Future<ApiResult<List<VisaTypeOption>>> getVisaTypes() async {
    final res = await api.getRoute('settings/visa-types');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(VisaTypeOption.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<PassportRulesBundle>> getPassportRules() async {
    final res = await api.getRoute('settings/passport-rules');
    return res.fold(
      onSuccess: (data) =>
          ApiResult.success(PassportRulesBundle.fromJson(data)),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<Map<String, dynamic>>> getTicketTemplate({
    String channel = 'app',
  }) async {
    final res = await api.getRoute(
      'settings/ticket-template',
      query: {'channel': channel},
    );
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        data['template'] is Map<String, dynamic>
            ? data['template'] as Map<String, dynamic>
            : data,
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<HostedPaymentAttempt>> getPaymentReturn(
    String idempotencyKey,
  ) async {
    final res = await api.getRoute(
      'payments/return',
      query: {'key': idempotencyKey.trim()},
    );
    return res.fold(
      onSuccess: (data) {
        final p = data['attempt'] is Map<String, dynamic>
            ? data['attempt'] as Map<String, dynamic>
            : data;
        return ApiResult.success(
          HostedPaymentAttempt(
            id: (p['id'] ?? '').toString(),
            state: (p['state'] ?? p['status'] ?? 'processing').toString(),
            checkoutUrl: p['checkout_url']?.toString(),
            bookingId: (p['booking_id'] ?? '').toString(),
          ),
        );
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<CurrencyOption>>> getCurrencies() async {
    final res = await api.getRoute('currencies');
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(CurrencyOption.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<StationOption>>> getStations(String cityId) async {
    final res = await api.getRoute(
      'stations',
      query: {'city_id': cityId.trim()},
    );
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        _extractList(data, ['items']).map(StationOption.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<Map<String, dynamic>>> getLanguageContext() async {
    final res = await api.getRoute('language/context');
    return res.fold(onSuccess: ApiResult.success, onFailure: ApiResult.failure);
  }

  Future<ApiResult<Map<String, dynamic>>> getSiteSettings() async {
    final res = await api.getRoute('site-settings');
    return res.fold(onSuccess: ApiResult.success, onFailure: ApiResult.failure);
  }

  Future<ApiResult<Map<String, dynamic>>> getTripDisplayPublic() async {
    final res = await api.getRoute('trip-display-public');
    return res.fold(onSuccess: ApiResult.success, onFailure: ApiResult.failure);
  }

  Future<ApiResult<Map<String, dynamic>>> getCmsMenus() async {
    final res = await api.getRoute('cms/menus');
    return res.fold(onSuccess: ApiResult.success, onFailure: ApiResult.failure);
  }

  Future<ApiResult<List<ContactBranchItem>>> getContactBranches() async {
    final res = await api.getRoute('cms/contact-branches');
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(
      _extractList(res.data!, [
        'items',
        'branches',
      ]).map(ContactBranchItem.fromJson).toList(),
    );
  }

  Future<ApiResult<bool>> submitErrorReport(
    Map<String, dynamic> payload,
  ) async {
    final res = await api.postRoute('app/error-reports', body: payload);
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(true);
  }

  List<Map<String, dynamic>> _extractList(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    for (final k in keys) {
      final v = map[k];
      if (v is List) {
        return v.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }

  bool _toBool(Object? v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = (v ?? '').toString().toLowerCase().trim();
    return s == '1' || s == 'true' || s == 'yes';
  }
}

class OtpChannelsBundle {
  const OtpChannelsBundle({required this.settings, required this.channels});

  final OtpPublicSettings settings;
  final List<OtpChannelOption> channels;
}
