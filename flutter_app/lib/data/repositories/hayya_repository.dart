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
  HayyaRepository({
    required this.api,
    required this.storage,
  });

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
      onSuccess: (data) => ApiResult.success(
        AppStatusInfo(
          maintenanceMode: _toBool(data['maintenance_mode']),
          maintenanceMessage: (data['maintenance_message'] ?? '').toString(),
          appName: (data['app_name'] ?? 'هيّا نسافر').toString(),
        ),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<AppRemoteSettings>> getAppSettings() async {
    final res = await api.getRoute('settings/android-app');
    return res.fold(
      onSuccess: (data) {
        final s = data['settings'] is Map<String, dynamic>
            ? data['settings'] as Map<String, dynamic>
            : data;
        final splashPolicyMap = s['splash_policy'] is Map<String, dynamic>
            ? s['splash_policy'] as Map<String, dynamic>
            : s;
        return ApiResult.success(
          AppRemoteSettings(
            appName: (s['app_name'] ?? 'هيّا نسافر').toString(),
            introText: (s['intro_text'] ?? '').toString(),
            supportEmail: (s['support_email'] ?? '').toString(),
            supportPhone: (s['support_phone'] ?? '').toString(),
            privacyUrl: s['privacy_url']?.toString(),
            termsUrl: s['terms_url']?.toString(),
            playStoreUrl: s['play_store_url']?.toString(),
            logoPath: s['logo_path']?.toString(),
            splashLogoPath: s['splash_logo_path']?.toString(),
            splashImagePath: s['splash_image_path']?.toString(),
            splashPolicy: SplashDisplaySettings.fromJson(splashPolicyMap),
            allowGuestBrowsing: s['allow_guest_browsing'] == null
                ? true
                : _toBool(s['allow_guest_browsing']),
            showSupportContact: s['show_support_contact'] == null
                ? true
                : _toBool(s['show_support_contact']),
            maintenanceMode: _toBool(s['maintenance_mode']),
            maintenanceMessage: (s['maintenance_message'] ?? '').toString(),
            seatMapMaxColumns: int.tryParse((s['seat_map_max_columns'] ?? '4').toString()) ?? 4,
            seatMapShowLegend: s['seat_map_show_legend'] == null
                ? true
                : _toBool(s['seat_map_show_legend']),
            seatMapShowPrices: s['seat_map_show_prices'] == null
                ? true
                : _toBool(s['seat_map_show_prices']),
          ),
        );
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<AppVersionInfo>> checkAppVersion(String currentVersion) async {
    final res = await api.getRoute('app/version', query: {'current': currentVersion});
    return res.fold(
      onSuccess: (data) => ApiResult.success(
        AppVersionInfo(
          updateType: (data['update_type'] ?? 'none').toString(),
          latestVersion: (data['latest_version'] ?? '').toString(),
          updateMessage: (data['update_message'] ?? data['message'] ?? '').toString(),
          updateUrl: data['update_url']?.toString(),
          forceUpdate: _toBool(data['force_update']),
        ),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<HomeBannerItem>>> getHomeBanners({String? category}) async {
    final res = await api.getRoute(
      'settings/android-app/home',
      query: {
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
    return res.fold(
      onSuccess: (data) {
        final items = _extractList(data, ['items', 'elements', 'banners'])
            .map(HomeBannerItem.fromJson)
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        return ApiResult.success(items);
      },
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<List<HomeBannerItem>>> getAppMedia({String? category}) async {
    final res = await api.getRoute(
      'settings/android-app/media',
      query: {
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
    return res.fold(
      onSuccess: (data) {
        final items = _extractList(data, ['items', 'elements', 'banners'])
            .map(HomeBannerItem.fromJson)
            .toList()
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
        if (currentVersion != null && currentVersion.isNotEmpty) 'current': currentVersion,
      },
    );
    return res.fold(
      onSuccess: (data) => ApiResult.success(AppLayoutBundle.fromJson(data)),
      onFailure: ApiResult.failure,
    );
  }

  /// يجلب تصاميم مصمم التطبيق المرئي المنشورة فقط (يتجاهل المسودات).
  Future<ApiResult<List<VisualLayoutScreen>>> getPublishedLayouts({String? screenKey}) async {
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

  Future<ApiResult<UserProfile>> login(String identifier, String password) async {
    final res = await api.postRoute(
      'auth/token',
      body: {
        'identifier': identifier.trim(),
        'email': identifier.trim(),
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
      onSuccess: (data) => ApiResult.success(OtpChallenge.fromJson(data, purpose)),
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

  /// إعدادات تسجيل الدخول باستخدام Google العامة (بلا أسرار) لإظهار الزر.
  Future<ApiResult<GoogleAuthConfig>> getGoogleAuthSettings() async {
    final res = await api.getRoute('auth/google/settings');
    return res.fold(
      onSuccess: (data) {
        final s = data['settings'] is Map<String, dynamic>
            ? data['settings'] as Map<String, dynamic>
            : data;
        return ApiResult.success(GoogleAuthConfig.fromJson(s));
      },
      onFailure: ApiResult.failure,
    );
  }

  /// تسجيل الدخول باستخدام رمز تعريف Google (id_token).
  ///
  /// يُتحقَّق من الرمز على الخادم (التوقيع وجهة الإصدار والجمهور)، ثم يُنشئ الخادم
  /// جلسة (كوكي) أو يعيد `otp_required` عند الحاجة لتحقق إضافي لجهاز جديد.
  /// لا يُرسَل أي Client Secret من التطبيق.
  Future<ApiResult<GoogleLoginOutcome>> loginWithGoogle({
    required String idToken,
    String channel = 'app',
  }) async {
    final res = await api.postRoute(
      'auth/google/login',
      body: {'id_token': idToken, 'channel': channel},
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final data = res.data!;
    if (data['otp_required'] == true) {
      return ApiResult.success(
        GoogleLoginOutcome(
          otpRequired: true,
          challengeId: (data['challenge_id'] ?? '').toString(),
        ),
      );
    }
    final userMap = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : <String, dynamic>{};
    return ApiResult.success(
      GoogleLoginOutcome(otpRequired: false, user: UserProfile.fromJson(userMap)),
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

  Future<ApiResult<UserProfile>> uploadProfileImage(String filePath, String fileName) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    final res = await api.postRoute('auth/me/profile-image', body: form, isMultipart: true);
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
      final res = await api.getRoute('cities', query: {'country_id': countryId});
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
    for (final c in countriesRes.data!) {
      final r = await getCities(countryId: c.id);
      if (r.isSuccess) all.addAll(r.data ?? const []);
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

  Future<ApiResult<List<TripSummary>>> getUpcomingTrips({int limit = 20}) async {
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
        final stops = _extractList(item, ['stops']).map(TripStop.fromJson).toList();
        final segments = _extractList(item, ['segments']).map(TripSegment.fromJson).toList();
        final amenities = <String>[];
        final rawFeatures = item['features'] ?? item['amenities'];
        if (rawFeatures is List) {
          for (final f in rawFeatures) {
            amenities.add(f is Map ? (f['name_ar'] ?? f['name'] ?? '').toString() : f.toString());
          }
        }
        final summary = TripSummary.fromJson({
          ...item,
          if (segments.isNotEmpty && item['default_segment_id'] == null)
            'default_segment_id': segments.first.id,
          if (segments.isNotEmpty && (item['min_price'] == null || item['min_price'] == 0))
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
        resolvedSegment = d.summary.defaultSegmentId ??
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
        final seats = _extractList(data, ['seats', 'items'])
            .map(BusSeat.fromJson)
            .toList();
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
        final rawChannels = _extractList(data, ['channels', 'items', 'payment_options']);
        final bankRaw = _extractList(data, ['banks', 'bank_accounts']);
        final banks = bankRaw
            .map(
              (b) => BankAccountOption(
                id: (b['id'] ?? '').toString(),
                bankName: (b['bank_name'] ?? b['name'] ?? '').toString(),
                accountHolder: (b['account_holder'] ?? b['account_name'] ?? '').toString(),
                accountNumber: (b['account_number'] ?? '').toString(),
                iban: b['iban']?.toString(),
              ),
            )
            .toList();
        final list = rawChannels.map((c) {
          final code = (c['code'] ?? c['channel'] ?? 'bank_transfer').toString();
          return PaymentChannelOption(
            code: code,
            name: (c['name_ar'] ?? c['name'] ?? code).toString(),
            requiresReceiptUpload: _toBool(c['requires_receipt_upload']) ||
                code.toLowerCase().contains('bank'),
            requiresTransferReference: _toBool(c['requires_transfer_reference']) ||
                code.toLowerCase().contains('bank'),
            bankAccounts: code.toLowerCase().contains('bank') ? banks : const [],
          );
        }).toList();
        return ApiResult.success(list);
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
        if (bankId != null && bankId.isNotEmpty) 'bank_id': int.tryParse(bankId) ?? bankId,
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

  Future<ApiResult<HostedPaymentAttempt>> startHostedPayment(String bookingId) async {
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
    final res = await api.getRoute('tickets/verify/${Uri.encodeComponent(qrToken.trim())}');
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
        _extractList(data, ['items', 'passengers']).map(SavedPassenger.fromJson).toList(),
      ),
      onFailure: ApiResult.failure,
    );
  }

  Future<ApiResult<bool>> createSavedPassenger(Map<String, dynamic> payload) async {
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
        _extractList(data, ['items', 'devices']).map(TrustedDeviceItem.fromJson).toList(),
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
      body: {'name': name.trim(), 'email': contact.trim(), 'message': message.trim()},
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
                  id: (t['id'] ?? t['name'] ?? t['timezone'] ?? 'Asia/Riyadh').toString(),
                  labelAr: (t['label_ar'] ?? t['name_ar'] ?? t['id'] ?? '').toString(),
                  labelEn: (t['label_en'] ?? t['name_en'] ?? t['id'] ?? '').toString(),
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
    final d = res.data!;
    final policy = d['password_policy'] is Map<String, dynamic>
        ? d['password_policy'] as Map<String, dynamic>
        : d;
    return ApiResult.success(
      RegistrationSettings(
        passwordMinLength:
            int.tryParse((policy['min_length'] ?? d['password_min_length'] ?? '8').toString()) ?? 8,
        emailRequired: d['email_required'] == null ? true : _toBool(d['email_required']),
        phoneRequired: d['phone_required'] == null ? true : _toBool(d['phone_required']),
      ),
    );
  }

  Future<ApiResult<List<PassengerFieldRule>>> getPassengerFields() async {
    final res = await api.getRoute('settings/passenger-fields', query: {'channel': 'app'});
    if (res.isFailure) return ApiResult.failure(res.error!);
    final list = _extractList(res.data!, ['fields', 'items']);
    return ApiResult.success(list.map(PassengerFieldRule.fromJson).toList());
  }

  Future<ApiResult<FeePolicy>> getFeePolicy({String? companyId}) async {
    final res = await api.getRoute(
      'fee-policy',
      query: {if (companyId != null && companyId.isNotEmpty) 'company_id': companyId},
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
      _extractList(res.data!, ['items', 'requests']).map(BookingRequestRecord.fromJson).toList(),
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

  Future<ApiResult<HostedPaymentAttempt>> getPaymentAttempt(String attemptId) async {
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
      if (passengerId != null && passengerId.isNotEmpty) 'passenger_id': passengerId,
      if (bookingId != null && bookingId.isNotEmpty) 'booking_id': bookingId,
    });
    final res = await api.postRoute('documents/passport', body: form, isMultipart: true);
    if (res.isFailure) return ApiResult.failure(res.error!);
    final path = (res.data!['path'] ?? res.data!['file_path'] ?? '').toString();
    return ApiResult.success(path);
  }

  Future<ApiResult<bool>> updateSavedPassenger(String id, Map<String, dynamic> payload) async {
    final res = await api.putRoute('me/passengers/$id', body: payload);
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(true);
  }

  Future<ApiResult<List<String>>> getOtpChannels({String? email, String? phone}) async {
    final res = await api.getRoute(
      'auth/otp/channels',
      query: {
        if (email != null && email.isNotEmpty) 'email': email,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final raw = res.data!['channels'] ?? res.data!['items'];
    final out = <String>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map && _toBool(item['enabled'] ?? true)) {
          out.add((item['id'] ?? item['channel'] ?? '').toString());
        } else if (item is String) {
          out.add(item);
        }
      }
    }
    return ApiResult.success(out.where((e) => e.isNotEmpty).toList());
  }

  Future<ApiResult<OtpChallenge>> resendOtp(String challengeId, {String? channel}) async {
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

  Future<ApiResult<OtpChallenge>> requestVerification(String field) async {
    final res = await api.postRoute(
      'auth/me/verification/request',
      body: {'field': field},
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(OtpChallenge.fromJson(res.data!, 'verification'));
  }

  Future<ApiResult<CustomerSavedProfile>> getCustomerProfile() async {
    final res = await api.getRoute('auth/me/customer-profile');
    if (res.isFailure) return ApiResult.failure(res.error!);
    final p = res.data!['profile'] is Map<String, dynamic>
        ? res.data!['profile'] as Map<String, dynamic>
        : res.data!;
    return ApiResult.success(CustomerSavedProfile.fromJson(p));
  }

  Future<ApiResult<bool>> updateCustomerProfile(CustomerSavedProfile profile) async {
    final res = await api.putRoute('auth/me/customer-profile', body: profile.toJson());
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(true);
  }

  Future<ApiResult<List<UserActivityItem>>> getActivity() async {
    final res = await api.getRoute('auth/me/activity');
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(
      _extractList(res.data!, ['items', 'activity']).map(UserActivityItem.fromJson).toList(),
    );
  }

  Future<ApiResult<bool>> revokeSession(String sessionId) async {
    final res = await api.postRoute('auth/me/sessions/$sessionId/revoke');
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(true);
  }

  Future<ApiResult<bool>> trustCurrentDevice({String label = 'Mobile Device'}) async {
    final deviceId = await storage.getDeviceIdentifier();
    final res = await api.postRoute(
      'me/devices/trust',
      body: {'device_identifier': deviceId, 'device_name': label},
    );
    if (res.isFailure) return ApiResult.failure(res.error!);
    final trustToken = res.data!['trust_token']?.toString();
    if (trustToken != null && trustToken.isNotEmpty) {
      await storage.saveTrustToken(trustToken);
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

  Future<ApiResult<List<ContactBranchItem>>> getContactBranches() async {
    final res = await api.getRoute('cms/contact-branches');
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(
      _extractList(res.data!, ['items', 'branches']).map(ContactBranchItem.fromJson).toList(),
    );
  }

  Future<ApiResult<bool>> submitErrorReport(Map<String, dynamic> payload) async {
    final res = await api.postRoute('app/error-reports', body: payload);
    if (res.isFailure) return ApiResult.failure(res.error!);
    return ApiResult.success(true);
  }

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> map, List<String> keys) {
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
