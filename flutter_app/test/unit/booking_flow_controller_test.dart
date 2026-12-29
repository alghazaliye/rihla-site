import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/core/network/api_client.dart';
import 'package:hayya_nsaffer/core/security/secure_session_store.dart';
import 'package:hayya_nsaffer/data/repositories/hayya_repository.dart';
import 'package:hayya_nsaffer/domain/models/core_models.dart';
import 'package:hayya_nsaffer/presentation/state/booking_flow_controller.dart';

/// اختبارات حقيقية لتدفق الحجز على مستوى منطق العميل (بدون أي كتابة على الخادم).
///
/// لا تُنشئ أي حجز ولا تلمس النظام المالي؛ تتحقق من الضوابط والترتيب والفلترة.
void main() {
  BookingFlowController makeController() {
    final storage = SecureSessionStore();
    final api = ApiClient(storage: storage);
    return BookingFlowController(
      repository: HayyaRepository(api: api, storage: storage),
    );
  }

  TripSummary trip(
    String id,
    String carrier,
    double price,
    int seats,
    String departure, {
    String currency = 'SAR',
  }) => TripSummary(
    id: id,
    carrierName: carrier,
    originCityName: 'صنعاء',
    destinationCityName: 'عدن',
    departureTime: departure,
    arrivalTime: departure,
    priceAmount: price,
    currencyCode: currency,
    availableSeats: seats,
    totalSeats: 40,
  );

  test('يرفض البحث دون تحديد مدينتي الانطلاق والوصول (بالعربية)', () async {
    final c = makeController();
    final ok = await c.searchTrips(true);
    expect(ok, isFalse);
    expect(c.searchError, 'يرجى اختيار مدينة الانطلاق والوصول.');
    expect(c.searchResults, isEmpty);
  });

  test('يرفض البحث دون تحديد المدن بالإنجليزية', () async {
    final c = makeController();
    final ok = await c.searchTrips(false);
    expect(ok, isFalse);
    expect(c.searchError, 'Please select origin and destination cities.');
  });

  test('تبديل المدينتين يعكس الانطلاق والوصول', () {
    final c = makeController();
    const a = CityOption(id: '1', name: 'صنعاء');
    const b = CityOption(id: '2', name: 'عدن');
    c.setOrigin(a);
    c.setDestination(b);
    c.swapCities();
    expect(c.originCity?.id, '2');
    expect(c.destinationCity?.id, '1');
  });

  test('عدد المسافرين محصور بين 1 و8', () {
    final c = makeController();
    c.setPassengersCount(0);
    expect(c.passengersCount, 1);
    c.setPassengersCount(50);
    expect(c.passengersCount, 8);
    c.setPassengersCount(4);
    expect(c.passengersCount, 4);
  });

  test('تاريخ السفر يُنسَّق YYYY-MM-DD كما يتوقّعه الـ API', () {
    final c = makeController();
    c.setTravelDate(DateTime(2026, 12, 5));
    expect(c.formattedDate, '2026-12-05');
  });

  test('الترتيب والفلترة يعملان على نتائج البحث الحقيقية', () {
    final c = makeController();
    c.searchResults = [
      trip('1', 'الأمانة', 200, 5, '2026-12-27 10:00:00'),
      trip('2', 'النخبة', 150, 12, '2026-12-27 08:00:00'),
      trip('3', 'الأمانة', 180, 9, '2026-12-27 12:00:00'),
    ];

    c.setSortMode(TripSortMode.priceAsc);
    expect(c.filteredSortedResults.map((t) => t.id).toList(), ['2', '3', '1']);

    c.setSortMode(TripSortMode.seatsDesc);
    expect(c.filteredSortedResults.map((t) => t.id).toList(), ['2', '3', '1']);

    c.setSortMode(TripSortMode.departureAsc);
    expect(c.filteredSortedResults.map((t) => t.id).toList(), ['2', '1', '3']);

    expect(c.availableCarriers, ['الأمانة', 'النخبة']);

    c.setCarrierFilter('الأمانة');
    expect(c.filteredSortedResults.map((t) => t.id).toList(), ['1', '3']);
    c.setCarrierFilter(null);
    expect(c.filteredSortedResults, hasLength(3));
  });

  test('يرتب السعر تصاعديًا وتنازليًا داخل كل عملة دون خلط القيم', () {
    final c = makeController();
    c.searchResults = [
      trip('sar-high', 'A', 300, 1, '2026-12-27 10:00:00', currency: 'SAR'),
      trip('usd-high', 'B', 200, 1, '2026-12-27 10:00:00', currency: 'USD'),
      trip('sar-low', 'C', 20, 1, '2026-12-27 10:00:00', currency: 'SAR'),
      trip('usd-low', 'D', 10, 1, '2026-12-27 10:00:00', currency: 'USD'),
    ];

    c.setSortMode(TripSortMode.priceAsc);
    expect(c.filteredSortedResults.map((t) => t.id).toList(), [
      'sar-low',
      'sar-high',
      'usd-low',
      'usd-high',
    ]);

    c.setSortMode(TripSortMode.priceDesc);
    expect(c.filteredSortedResults.map((t) => t.id).toList(), [
      'sar-high',
      'sar-low',
      'usd-high',
      'usd-low',
    ]);
  });

  test('يعيد empty state عند عدم وجود نتائج بعد تطبيق مرشح', () {
    final c = makeController();
    c.searchResults = [trip('1', 'الأمانة', 100, 4, '2026-12-27 10:00:00')];
    c.setCarrierFilter('شركة غير موجودة');
    expect(c.filteredSortedResults, isEmpty);
    c.setCarrierFilter(null);
    expect(c.filteredSortedResults, hasLength(1));
  });

  test('يرفض البحث عند تطابق مدينة الانطلاق والوصول', () async {
    final c = makeController();
    const city = CityOption(id: '1', name: 'صنعاء');
    c.setOrigin(city);
    c.setDestination(city);
    final ok = await c.searchTrips(true);
    expect(ok, isFalse);
    expect(c.searchError, 'يجب أن تختلف مدينة الانطلاق عن مدينة الوصول.');
  });

  test(
    'يستخرج أنواع الباصات ديناميكيًا من بيانات الشركات والرحلات الحقيقية فقط',
    () {
      final c = makeController();
      expect(c.availableBusTypes, isEmpty);

      c.companies = const [
        CompanyItem(id: '1', tradeName: 'البركة', busTypes: ['vip', 'normal']),
        CompanyItem(
          id: '2',
          tradeName: 'المتصدر',
          busTypes: ['VIP', 'tourist'],
        ),
      ];
      c.upcomingTrips = [
        TripSummary(
          id: '10',
          companyId: '1',
          carrierName: 'البركة',
          originCityName: 'صنعاء',
          destinationCityName: 'مكة',
          departureTime: '2026-12-29 06:00:00',
          arrivalTime: '2026-12-29 18:00:00',
          priceAmount: 300,
          currencyCode: 'SAR',
          availableSeats: 10,
          busClassLabel: 'luxury',
        ),
      ];

      expect(c.availableBusTypes, ['luxury', 'normal', 'tourist', 'vip']);
      c.setBusType('vip');
      expect(c.selectedBusType, 'vip');
      c.setBusType('   ');
      expect(c.selectedBusType, isNull);
      expect(
        BookingFlowController.formatBusTypeLabel(null, true),
        'جميع الأنواع',
      );
      expect(
        c.upcomingTripsForCompany(c.companies.first).map((t) => t.id).toList(),
        ['10'],
      );
    },
  );
}
