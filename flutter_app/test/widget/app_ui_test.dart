import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/core/theme/app_theme.dart';
import 'package:hayya_nsaffer/domain/models/booking_models.dart';
import 'package:hayya_nsaffer/domain/models/core_models.dart';
import 'package:hayya_nsaffer/presentation/widgets/bus_seat_map.dart';
import 'package:hayya_nsaffer/presentation/widgets/trip_card.dart';

Widget _wrapArabic(Widget child) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets(
    'TripCard renders carrier, price, and available seats in Arabic RTL',
    (tester) async {
      const trip = TripSummary(
        id: '77',
        carrierName: 'شركة النخبة',
        originCityName: 'صنعاء',
        destinationCityName: 'عدن',
        departureTime: '2026-12-27 08:00:00',
        arrivalTime: '2026-12-27 14:30:00',
        priceAmount: 180,
        currencyCode: 'SAR',
        availableSeats: 9,
        totalSeats: 40,
      );

      await tester.pumpWidget(
        _wrapArabic(TripCard(trip: trip, isArabic: true, onTap: () {})),
      );

      expect(find.text('شركة النخبة'), findsOneWidget);
      expect(find.text('9 مقعد متاح'), findsOneWidget);
      expect(find.text('180 ر.س'), findsOneWidget);
    },
  );

  testWidgets(
    'BusSeatMap allows selecting available seats and blocks reserved seats',
    (tester) async {
      String? toggled;
      const seatMap = SeatMapData(
        tripId: '77',
        segmentId: '2',
        columns: 2,
        seats: [
          BusSeat(
            id: '1',
            seatNumber: '1A',
            row: 0,
            column: 0,
            status: SeatStatus.available,
            type: SeatType.standard,
          ),
          BusSeat(
            id: '2',
            seatNumber: '1B',
            row: 0,
            column: 1,
            status: SeatStatus.reserved,
            type: SeatType.standard,
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapArabic(
          BusSeatMap(
            seatMap: seatMap,
            selectedSeatIds: const {},
            isArabic: true,
            onToggleSeat: (s) => toggled = s.id,
          ),
        ),
      );

      await tester.tap(find.text('1A'));
      expect(toggled, '1');

      toggled = null;
      await tester.tap(find.text('1B'));
      expect(toggled, isNull);
    },
  );
}
