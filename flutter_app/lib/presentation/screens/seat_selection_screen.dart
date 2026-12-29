import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../state/app_controller.dart';
import '../state/booking_flow_controller.dart';
import '../widgets/bus_seat_map.dart';
import '../widgets/common_states.dart';

class SeatSelectionScreen extends StatelessWidget {
  const SeatSelectionScreen({
    super.key,
    required this.app,
    required this.flow,
  });

  final AppController app;
  final BookingFlowController flow;

  @override
  Widget build(BuildContext context) {
    final isAr = app.isArabic;
    final map = flow.seatMap;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'اختيار المقاعد' : 'Select Seats'),
        actions: [
          IconButton(
            tooltip: isAr ? 'تحديث المقاعد' : 'Refresh seats',
            onPressed: () {
              final tripId = flow.tripDetail?.summary.id;
              if (tripId != null) flow.loadSeatMap(tripId);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: flow.seatMapLoading
          ? const Center(child: CircularProgressIndicator())
          : flow.seatMapError != null
              ? ErrorStateView(
                  message: flow.seatMapError!,
                  retryLabel: isAr ? 'إعادة المحاولة' : 'Retry',
                  onRetry: () {
                    final tripId = flow.tripDetail?.summary.id;
                    if (tripId != null) flow.loadSeatMap(tripId);
                  },
                )
              : map == null || map.seats.isEmpty
                  ? EmptyStateView(
                      icon: Icons.event_seat_outlined,
                      title: isAr ? 'خريطة المقاعد غير متاحة حاليًا' : 'Seat map unavailable',
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        BusSeatMap(
                          seatMap: map,
                          selectedSeatIds: flow.selectedSeats.map((s) => s.id).toSet(),
                          isArabic: isAr,
                          onToggleSeat: flow.toggleSeat,
                          settings: app.appSettings,
                        ),
                      ],
                    ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(color: Theme.of(context).colorScheme.outline.withOpacity(0.35)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabicCount(flow.selectedSeats.length, isAr),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      BookingFormatters.formatPrice(flow.estimatedTotal, flow.currencyCode, isAr),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.secondary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 170,
                child: ElevatedButton(
                  onPressed: flow.selectedSeats.isEmpty
                      ? null
                      : () {
                          flow.preparePassengers(currentUser: app.currentUser);
                          context.push('/passengers');
                        },
                  child: Text(isAr ? 'بيانات المسافرين' : 'Passengers'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String isArabicCount(int count, bool isAr) =>
      isAr ? '$count مقعد مختار' : '$count seat(s) selected';
}
