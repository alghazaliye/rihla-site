import 'package:flutter/foundation.dart';

import '../../core/network/api_error.dart';
import '../../data/repositories/hayya_repository.dart';
import '../../domain/models/booking_models.dart';
import '../../domain/models/core_models.dart';

enum TripSortMode { departureAsc, priceAsc, priceDesc, seatsDesc }

class BookingFlowController extends ChangeNotifier {
  BookingFlowController({required this.repository});

  final HayyaRepository repository;

  List<CityOption> cities = const [];
  bool citiesLoading = false;
  String? citiesError;

  CityOption? originCity;
  CityOption? destinationCity;
  DateTime travelDate = DateTime.now().add(const Duration(days: 1));
  int passengersCount = 1;

  List<TripSummary> upcomingTrips = const [];
  bool upcomingLoading = false;
  String? upcomingError;

  List<TripSummary> searchResults = const [];
  bool searchLoading = false;
  String? searchError;
  TripSortMode sortMode = TripSortMode.departureAsc;
  String? carrierFilter;

  TripDetail? tripDetail;
  bool detailLoading = false;
  String? detailError;
  TripSegment? selectedSegment;

  SeatMapData? seatMap;
  bool seatMapLoading = false;
  String? seatMapError;
  final List<BusSeat> selectedSeats = [];

  final List<PassengerFormData> passengers = [];
  List<PaymentChannelOption> paymentChannels = const [];
  PaymentChannelOption? selectedChannel;
  BankAccountOption? selectedBank;
  String transferReference = '';
  String? receiptFilePath;
  String? receiptFileName;

  bool submittingBooking = false;
  String? bookingSubmitError;
  BookingRecord? createdBooking;
  HostedPaymentAttempt? lastPaymentAttempt;

  String get formattedDate {
    final y = travelDate.year.toString().padLeft(4, '0');
    final m = travelDate.month.toString().padLeft(2, '0');
    final d = travelDate.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  List<String> get availableCarriers =>
      searchResults.map((t) => t.carrierName).where((n) => n.isNotEmpty).toSet().toList()..sort();

  List<TripSummary> get filteredSortedResults {
    var list = List<TripSummary>.from(searchResults);
    if (carrierFilter != null && carrierFilter!.isNotEmpty) {
      list = list.where((t) => t.carrierName == carrierFilter).toList();
    }
    switch (sortMode) {
      case TripSortMode.departureAsc:
        list.sort((a, b) => a.departureTime.compareTo(b.departureTime));
      case TripSortMode.priceAsc:
        list.sort((a, b) => a.priceAmount.compareTo(b.priceAmount));
      case TripSortMode.priceDesc:
        list.sort((a, b) => b.priceAmount.compareTo(a.priceAmount));
      case TripSortMode.seatsDesc:
        list.sort((a, b) => b.availableSeats.compareTo(a.availableSeats));
    }
    return list;
  }

  double get estimatedTotal {
    final unit = selectedSegment?.priceAmount ?? tripDetail?.summary.priceAmount ?? 0.0;
    return selectedSeats.fold<double>(
      0.0,
      (sum, seat) => sum + (seat.priceAmount != null && seat.priceAmount! > 0 ? seat.priceAmount! : unit),
    );
  }

  String get currencyCode =>
      selectedSegment?.currencyCode ?? tripDetail?.summary.currencyCode ?? 'SAR';

  Future<void> loadInitialHomeData() async {
    await Future.wait([loadCities(), loadUpcomingTrips()]);
  }

  Future<void> loadCities() async {
    citiesLoading = true;
    citiesError = null;
    notifyListeners();
    final res = await repository.getCities();
    citiesLoading = false;
    res.fold(
      onSuccess: (data) => cities = data,
      onFailure: (e) => citiesError = e.message,
    );
    notifyListeners();
  }

  Future<void> loadUpcomingTrips() async {
    upcomingLoading = true;
    upcomingError = null;
    notifyListeners();
    final res = await repository.getUpcomingTrips(limit: 20);
    upcomingLoading = false;
    res.fold(
      onSuccess: (data) => upcomingTrips = data,
      onFailure: (e) => upcomingError = e.message,
    );
    notifyListeners();
  }

  void setOrigin(CityOption city) {
    originCity = city;
    notifyListeners();
  }

  void setDestination(CityOption city) {
    destinationCity = city;
    notifyListeners();
  }

  void swapCities() {
    final tmp = originCity;
    originCity = destinationCity;
    destinationCity = tmp;
    notifyListeners();
  }

  void setTravelDate(DateTime date) {
    travelDate = date;
    notifyListeners();
  }

  void setPassengersCount(int count) {
    passengersCount = count.clamp(1, 8);
    notifyListeners();
  }

  void setSortMode(TripSortMode mode) {
    sortMode = mode;
    notifyListeners();
  }

  void setCarrierFilter(String? carrier) {
    carrierFilter = carrier;
    notifyListeners();
  }

  Future<bool> searchTrips(bool isArabic) async {
    if (originCity == null || destinationCity == null) {
      searchError = isArabic
          ? 'يرجى اختيار مدينة الانطلاق والوصول.'
          : 'Please select origin and destination cities.';
      notifyListeners();
      return false;
    }
    searchLoading = true;
    searchError = null;
    carrierFilter = null;
    notifyListeners();

    final res = await repository.searchTrips(
      originCityId: originCity!.id,
      destinationCityId: destinationCity!.id,
      date: formattedDate,
    );
    searchLoading = false;
    return res.fold(
      onSuccess: (items) {
        searchResults = items;
        notifyListeners();
        return true;
      },
      onFailure: (e) {
        searchError = e.message;
        notifyListeners();
        return false;
      },
    );
  }

  Future<void> loadTripDetail(String tripId) async {
    detailLoading = true;
    detailError = null;
    notifyListeners();
    final res = await repository.getTripDetail(tripId);
    detailLoading = false;
    res.fold(
      onSuccess: (detail) {
        tripDetail = detail;
        selectedSegment = detail.segments.isNotEmpty ? detail.segments.first : null;
      },
      onFailure: (e) => detailError = e.message,
    );
    notifyListeners();
  }

  void selectSegment(TripSegment segment) {
    selectedSegment = segment;
    selectedSeats.clear();
    notifyListeners();
  }

  Future<void> loadSeatMap(String tripId, {String? segmentId}) async {
    seatMapLoading = true;
    seatMapError = null;
    selectedSeats.clear();
    notifyListeners();
    final res = await repository.getSeatMap(
      tripId: tripId,
      segmentId: segmentId ?? selectedSegment?.id,
    );
    seatMapLoading = false;
    res.fold(
      onSuccess: (map) => seatMap = map,
      onFailure: (e) => seatMapError = e.message,
    );
    notifyListeners();
  }

  void toggleSeat(BusSeat seat) {
    if (!seat.isSelectable) return;
    final idx = selectedSeats.indexWhere((s) => s.id == seat.id);
    if (idx >= 0) {
      selectedSeats.removeAt(idx);
    } else if (selectedSeats.length < 8) {
      selectedSeats.add(seat);
    }
    notifyListeners();
  }

  void preparePassengers({UserProfile? currentUser}) {
    final next = selectedSeats.asMap().entries.map((entry) {
      final seat = entry.value;
      final matches = passengers.where((p) => p.seatId == seat.id);
      final existing = matches.isNotEmpty ? matches.first : null;
      if (existing != null) return existing;
      final prefill = entry.key == 0 && currentUser != null;
      return PassengerFormData(
        seatId: seat.id,
        seatNumber: seat.seatNumber,
        fullNameAr: prefill ? currentUser.fullName : '',
        phoneCountryCode: prefill && currentUser.phoneCountryCode.isNotEmpty
            ? currentUser.phoneCountryCode
            : '+967',
        phone: prefill ? currentUser.phone : '',
      );
    }).toList();
    passengers
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  void applySavedPassenger(int index, SavedPassenger saved) {
    if (index < 0 || index >= passengers.length) return;
    passengers[index]
      ..fullNameAr = saved.fullNameAr
      ..gender = saved.gender
      ..phoneCountryCode = saved.phoneCountryCode
      ..phone = saved.phone
      ..passportNumber = saved.passportNumber
      ..birthDate = saved.birthDate
      ..nationalityCode = saved.nationalityCode.isNotEmpty ? saved.nationalityCode : 'YE';
    notifyListeners();
  }

  Future<void> loadPaymentOptions() async {
    final res = await repository.getPaymentOptions();
    if (res.isSuccess) {
      paymentChannels = res.data ?? const [];
      if (selectedChannel == null && paymentChannels.isNotEmpty) {
        selectedChannel = paymentChannels.first;
        selectedBank = selectedChannel!.bankAccounts.isNotEmpty
            ? selectedChannel!.bankAccounts.first
            : null;
      }
      notifyListeners();
    }
  }

  void selectPaymentChannel(PaymentChannelOption channel) {
    selectedChannel = channel;
    selectedBank = channel.bankAccounts.isNotEmpty ? channel.bankAccounts.first : null;
    notifyListeners();
  }

  void selectBank(BankAccountOption bank) {
    selectedBank = bank;
    notifyListeners();
  }

  void setReceipt(String? path, String? name) {
    receiptFilePath = path;
    receiptFileName = name;
    notifyListeners();
  }

  /// Guards strictly against duplicate booking submissions and seat conflicts.
  Future<ApiResult<BookingRecord>> submitBooking() async {
    if (submittingBooking) {
      return ApiResult.failure(
        const ApiError(
          type: ApiErrorType.conflict,
          message: 'طلب الحجز قيد الإرسال بالفعل.',
        ),
      );
    }
    if (createdBooking != null) {
      return ApiResult.success(createdBooking!);
    }
    final tripId = tripDetail?.summary.id ?? '';
    final segmentId = selectedSegment?.id ?? tripDetail?.summary.defaultSegmentId ?? '';
    if (tripId.isEmpty || segmentId.isEmpty || selectedSeats.isEmpty) {
      return ApiResult.failure(
        const ApiError(
          type: ApiErrorType.validation,
          message: 'بيانات الرحلة أو المقاعد غير مكتملة.',
        ),
      );
    }

    submittingBooking = true;
    bookingSubmitError = null;
    notifyListeners();

    final res = await repository.createBooking(
      tripId: tripId,
      segmentId: segmentId,
      seatIds: selectedSeats.map((s) => s.id).toList(),
      passengers: passengers,
      paymentChannel: selectedChannel?.code ?? 'bank_transfer',
      bankId: selectedBank?.id,
      referenceNumber: transferReference,
    );

    if (res.isSuccess) {
      createdBooking = res.data;
      if (receiptFilePath != null && receiptFileName != null) {
        await repository.uploadReceipt(
          bookingId: createdBooking!.id,
          filePath: receiptFilePath!,
          fileName: receiptFileName!,
          paymentChannel: selectedChannel?.code,
          bankId: selectedBank?.id,
          referenceNumber: transferReference,
        );
      }
    } else {
      bookingSubmitError = res.error?.message;
    }

    submittingBooking = false;
    notifyListeners();
    return res;
  }

  void resetFlow() {
    selectedSeats.clear();
    passengers.clear();
    transferReference = '';
    receiptFilePath = null;
    receiptFileName = null;
    createdBooking = null;
    bookingSubmitError = null;
    lastPaymentAttempt = null;
    notifyListeners();
  }
}
