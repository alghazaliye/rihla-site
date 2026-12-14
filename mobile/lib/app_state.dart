import 'package:flutter/material.dart';
import 'core/api_client.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  AppState(this.api) {
    _loading = false;
  }

  final ApiClient api;

  AppUser? user;
  ThemeMode themeMode = ThemeMode.system;
  String languageCode = 'ar';
  bool get isArabic => languageCode == 'ar';
  bool get dark =>
      themeMode == ThemeMode.dark ||
      (themeMode == ThemeMode.system &&
          WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark);
  bool _loading = false;
  bool get loading => _loading;
  set loading(bool value) => _loading = value;

  bool bootstrapped = false;
  bool serverHealthy = false;
  String? error;
  String? successMessage;

  List<Country> countries = [];
  Country? selectedCountry;
  List<City> cities = [];
  List<City> destinations = [];
  List<Trip> upcomingTrips = [];
  List<Trip> trips = [];
  List<PaymentMethodOption> paymentOptions = [];
  List<BookingItem> bookings = [];
  List<TicketItem> tickets = [];
  List<NotificationItem> notifications = [];

  OtpChallenge? pendingOtp;

  void clearMessages() {
    error = null;
    successMessage = null;
  }

  Future<void> bootstrap() async {
    _loading = true;
    error = null;
    notifyListeners();

    try {
      await api.request('health');
      serverHealthy = true;
    } catch (e) {
      serverHealthy = false;
      error = e.toString();
    }

    if (await api.hasToken()) {
      try {
        final me = await api.request('auth/me', auth: true);
        if (me is Map) {
          final userMap = me['user'] is Map
              ? Map<String, dynamic>.from(me['user'] as Map)
              : Map<String, dynamic>.from(me);
          user = AppUser(userMap);
        }
      } catch (_) {
        user = null;
      }
    }

    await loadCountriesAndCities();
    await loadUpcomingTrips();
    await loadPaymentOptions();
    if (user != null) {
      await loadNotifications(silent: true);
    }

    bootstrapped = true;
    _loading = false;
    notifyListeners();
  }

  Future<void> loadUpcomingTrips({int limit = 20}) async {
    try {
      final d = await api.request('trips/upcoming', query: {'limit': limit});
      upcomingTrips = extractMapList(d, keys: const ['items', 'trips'])
          .map(Trip.fromJson)
          .toList();
    } catch (_) {
      // Non-fatal on bootstrap if offline or empty.
    }
    notifyListeners();
  }

  Future<void> loadCountriesAndCities({Country? country}) async {
    try {
      if (countries.isEmpty) {
        final cPayload = await api.request('countries');
        countries = extractMapList(cPayload, keys: const ['countries', 'items'])
            .map(Country.fromJson)
            .where((c) => c.id > 0)
            .toList();
      }
      if (country != null) {
        selectedCountry = country;
      } else if (selectedCountry == null && countries.isNotEmpty) {
        selectedCountry = countries.first;
      }

      if (selectedCountry != null) {
        final citiesPayload = await api.request(
          'cities',
          query: {'country_id': selectedCountry!.id},
        );
        cities = extractMapList(citiesPayload, keys: const ['cities', 'items'])
            .map(City.fromJson)
            .where((c) => c.id > 0)
            .toList();
      }
    } catch (e) {
      error ??= e.toString();
    }
    notifyListeners();
  }

  Future<void> loadPaymentOptions() async {
    try {
      final payload = await api.request('payment-options');
      paymentOptions = PaymentMethodOption.parseOptionsPayload(payload);
    } catch (_) {
      // Payment options may fail when offline before search; surfaced during checkout if empty.
    }
  }

  Future<bool> login(String identifier, String password) async {
    _loading = true;
    clearMessages();
    notifyListeners();

    try {
      final res = await api.requestEnvelope(
        'auth/login',
        method: 'POST',
        body: {'identifier': identifier.trim(), 'password': password},
      );

      if (res.isOtpRequired) {
        var challenge = OtpChallenge.fromJson(
          res.data,
          purpose: 'login',
          message: res.message,
        );
        if (challenge.challengeId.isEmpty) {
          final otpRes = await api.requestEnvelope(
            'auth/otp/login/request',
            method: 'POST',
            body: {'identifier': identifier.trim()},
          );
          challenge = OtpChallenge.fromJson(
            otpRes.data,
            purpose: 'login',
            message: otpRes.message,
          );
        }
        pendingOtp = challenge;
        _loading = false;
        notifyListeners();
        return false;
      }

      await _exchangeAndroidTokenAndLoadUser(res.data);
      successMessage = res.message ?? 'تم تسجيل الدخول بنجاح.';
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String phoneCountryCode,
    required String phone,
    int? countryId,
    int? cityId,
    required String email,
    required String password,
  }) async {
    _loading = true;
    clearMessages();
    notifyListeners();

    try {
      final payload = <String, dynamic>{
        'full_name': fullName.trim(),
        'phone_country_code': phoneCountryCode.trim(),
        'phone': phone.trim(),
        'email': email.trim(),
        'password': password,
      };
      if (countryId != null) {
        payload['country_id'] = countryId;
      }
      if (cityId != null) {
        payload['city_id'] = cityId;
      }

      final res = await api.requestEnvelope(
        'auth/register',
        method: 'POST',
        body: payload,
      );

      if (res.isOtpRequired) {
        var challenge = OtpChallenge.fromJson(
          res.data,
          purpose: 'registration',
          message: res.message,
        );
        if (challenge.challengeId.isEmpty) {
          final otpRes = await api.requestEnvelope(
            'auth/otp/registration/request',
            method: 'POST',
            body: {'identifier': email.trim().isNotEmpty ? email.trim() : phone.trim()},
          );
          challenge = OtpChallenge.fromJson(
            otpRes.data,
            purpose: 'registration',
            message: otpRes.message,
          );
        }
        pendingOtp = challenge;
        _loading = false;
        notifyListeners();
        return false;
      }

      await _exchangeAndroidTokenAndLoadUser(res.data);
      successMessage = res.message ?? 'تم إنشاء الحساب وتسجيل الدخول بنجاح.';
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> requestOtpLogin(String identifier) async {
    _loading = true;
    clearMessages();
    notifyListeners();

    try {
      final res = await api.requestEnvelope(
        'auth/otp/login/request',
        method: 'POST',
        body: {'identifier': identifier.trim()},
      );
      pendingOtp = OtpChallenge.fromJson(
        res.data,
        purpose: 'login',
        message: res.message,
      );
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> verifyOtp(String code) async {
    final challenge = pendingOtp;
    if (challenge == null || challenge.challengeId.isEmpty) {
      error = 'بيانات التحقق غير مكتملة.';
      notifyListeners();
      return false;
    }

    _loading = true;
    clearMessages();
    notifyListeners();

    try {
      final res = await api.requestEnvelope(
        'auth/otp/verify',
        method: 'POST',
        body: {
          'challenge_id': challenge.challengeId,
          'code': code.trim(),
        },
      );
      await _exchangeAndroidTokenAndLoadUser(res.data);
      pendingOtp = null;
      successMessage = res.message ?? 'تم التحقق وتسجيل الدخول بنجاح.';
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _exchangeAndroidTokenAndLoadUser(dynamic authData) async {
    // Always exchange PHP session + CSRF for the dedicated 30-day Android Bearer token
    final tokenData = await api.request(
      'auth/token',
      method: 'POST',
      body: {'name': 'تطبيق رحلة Android'},
    );
    String? bearer;
    if (tokenData is Map && tokenData['token'] != null) {
      bearer = tokenData['token'].toString();
    } else if (authData is Map && authData['token'] != null) {
      bearer = authData['token'].toString();
    }
    if (bearer != null && bearer.isNotEmpty) {
      await api.saveToken(bearer);
    }

    if (authData is Map && authData['user'] is Map) {
      user = AppUser(Map<String, dynamic>.from(authData['user'] as Map));
    } else {
      final me = await api.request('auth/me', auth: true);
      if (me is Map) {
        final userMap = me['user'] is Map
            ? Map<String, dynamic>.from(me['user'] as Map)
            : Map<String, dynamic>.from(me);
        user = AppUser(userMap);
      }
    }
    await loadNotifications(silent: true);
  }

  Future<void> logout() async {
    _loading = true;
    clearMessages();
    notifyListeners();
    try {
      await api.request('auth/logout', method: 'POST', auth: true);
    } catch (_) {
      // Clear local session regardless of server response
    } finally {
      await api.clearSession();
      user = null;
      bookings = [];
      tickets = [];
      notifications = [];
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> search(int from, int to, String date, {int passengers = 1}) async {
    _loading = true;
    clearMessages();
    notifyListeners();
    try {
      final d = await api.request(
        'trips/search',
        query: {
          'origin_city_id': from,
          'destination_city_id': to,
          'date': date,
          'passengers': passengers,
        },
      );
      trips = extractMapList(d, keys: const ['items', 'trips'])
          .map(Trip.fromJson)
          .toList();
    } catch (e) {
      error = e.toString();
    }
    _loading = false;
    notifyListeners();
  }

  Future<Trip> fetchTripDetail(int tripId) async {
    final data = await api.request('trips/$tripId');
    if (data is Map) {
      final unwrapped = data['item'] is Map
          ? Map<String, dynamic>.from(data['item'] as Map)
          : (data['trip'] is Map
              ? Map<String, dynamic>.from(data['trip'] as Map)
              : Map<String, dynamic>.from(data));
      return Trip.fromJson(unwrapped);
    }
    throw ApiException('تعذر قراءة تفاصيل الرحلة.', 500);
  }

  Future<SeatMapData> fetchTripSeats(int tripId, {required String segmentId}) async {
    final data = await api.request(
      'trips/$tripId/seats',
      query: {'segment_id': segmentId},
    );
    return SeatMapData.fromPayload(data, fallbackSegmentId: segmentId);
  }

  Future<BookingItem> createBooking({
    required int tripId,
    required String segmentId,
    required List<String> seats,
    required List<Map<String, dynamic>> passengers,
    String? paymentChannel,
    String? bankAccountId,
    String? transferReference,
  }) async {
    final body = <String, dynamic>{
      'trip_id': tripId,
      'segment_id': int.tryParse(segmentId) ?? segmentId,
      'seats': seats,
      'passengers': passengers,
    };
    if (paymentChannel != null && paymentChannel.trim().isNotEmpty) {
      body['payment_channel'] = paymentChannel.trim();
    }
    if (bankAccountId != null && bankAccountId.trim().isNotEmpty) {
      body['bank_id'] = int.tryParse(bankAccountId) ?? bankAccountId;
    }
    if (transferReference != null && transferReference.trim().isNotEmpty) {
      body['reference_number'] = transferReference.trim();
    }

    final res = await api.requestEnvelope(
      'bookings',
      method: 'POST',
      body: body,
      auth: true,
    );
    final data = res.data;
    final map = data is Map
        ? (data['booking'] is Map
            ? Map<String, dynamic>.from(data['booking'] as Map)
            : Map<String, dynamic>.from(data))
        : <String, dynamic>{};
    successMessage = res.message ?? 'تم إنشاء طلب الحجز بنجاح.';
    return BookingItem.fromJson(map);
  }

  Future<void> loadBookings() async {
    _loading = true;
    clearMessages();
    notifyListeners();
    try {
      final d = await api.request('bookings', auth: true);
      bookings = extractMapList(d, keys: const ['items', 'bookings'])
          .map(BookingItem.fromJson)
          .toList();
    } catch (e) {
      error = e.toString();
    }
    _loading = false;
    notifyListeners();
  }

  Future<BookingItem> fetchBookingDetail(String bookingId) async {
    final d = await api.request('bookings/$bookingId', auth: true);
    if (d is Map) {
      final map = d['booking'] is Map
          ? Map<String, dynamic>.from(d['booking'] as Map)
          : Map<String, dynamic>.from(d);
      return BookingItem.fromJson(map);
    }
    throw ApiException('تعذر تحميل تفاصيل الحجز.', 500);
  }

  Future<void> loadTickets() async {
    _loading = true;
    clearMessages();
    notifyListeners();
    try {
      final d = await api.request('tickets', auth: true);
      tickets = extractMapList(d, keys: const ['items', 'tickets'])
          .map(TicketItem.fromJson)
          .toList();
    } catch (e) {
      error = e.toString();
    }
    _loading = false;
    notifyListeners();
  }

  int get unreadNotificationsCount =>
      notifications.where((n) => !n.isRead).length;

  Future<void> loadNotifications({bool silent = false}) async {
    if (!silent) {
      _loading = true;
      clearMessages();
      notifyListeners();
    }
    try {
      final d = await api.request('notifications', auth: true);
      notifications = extractMapList(d, keys: const ['items', 'notifications'])
          .map(NotificationItem.fromJson)
          .toList();
    } catch (e) {
      if (!silent) {
        error = e.toString();
      }
    }
    if (!silent) {
      _loading = false;
    }
    notifyListeners();
  }

  Future<void> markNotificationRead(String id) async {
    final idx = notifications.indexWhere((n) => n.id == id);
    if (idx == -1 || notifications[idx].isRead) return;
    notifications = [
      for (final item in notifications)
        if (item.id == id) item.copyAsRead() else item,
    ];
    notifyListeners();
    try {
      await api.request('notifications/$id/read', method: 'PUT', auth: true);
    } catch (_) {
      // Keep optimistic read state on UI; next refresh syncs with server.
    }
  }

  Future<void> markAllNotificationsRead() async {
    final unreadIds = notifications.where((n) => !n.isRead).map((n) => n.id).toList();
    if (unreadIds.isEmpty) return;
    notifications = notifications.map((n) => n.copyAsRead()).toList();
    notifyListeners();
    for (final id in unreadIds) {
      try {
        await api.request('notifications/$id/read', method: 'PUT', auth: true);
      } catch (_) {}
    }
  }

  void setThemeMode(ThemeMode mode) {
    if (themeMode == mode) return;
    themeMode = mode;
    notifyListeners();
  }

  void cycleThemeMode() {
    switch (themeMode) {
      case ThemeMode.system:
        setThemeMode(ThemeMode.light);
      case ThemeMode.light:
        setThemeMode(ThemeMode.dark);
      case ThemeMode.dark:
        setThemeMode(ThemeMode.system);
    }
  }

  void toggleTheme() {
    setThemeMode(dark ? ThemeMode.light : ThemeMode.dark);
  }

  void setLanguage(String code) {
    if (languageCode == code) return;
    languageCode = code;
    notifyListeners();
  }
}
