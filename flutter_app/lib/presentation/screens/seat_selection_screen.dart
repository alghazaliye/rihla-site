import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/models/booking_models.dart';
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;

    final passengerSeats = map?.seats
            .where((s) =>
                s.type != SeatType.aisle &&
                s.type != SeatType.empty &&
                s.type != SeatType.driver &&
                s.type != SeatType.door)
            .toList() ??
        const <BusSeat>[];
    final totalCount = passengerSeats.length;
    final availableCount =
        passengerSeats.where((s) => s.status == SeatStatus.available).length;
    final selectedCount = flow.selectedSeats.length;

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
                        // Website-style stats strip (.scs-stats)
                        Row(
                          children: [
                            Expanded(
                              child: _SeatStatCard(
                                label: isAr ? 'مقاعد الرحلة' : 'Total Seats',
                                value: '$totalCount',
                                accentColor: scheme.onSurface,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SeatStatCard(
                                label: isAr ? 'المتاح الآن' : 'Available',
                                value: '$availableCount',
                                accentColor: AppColors.success,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SeatStatCard(
                                label: isAr ? 'المختار' : 'Selected',
                                value: '$selectedCount',
                                accentColor: AppColors.brandBlue,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ),
                        if (flow.selectedSeats.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          // Selected seat chips bar (.seat-picked)
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkSurfaceAlt : AppColors.brandSkyTint,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.brandBlue.withOpacity(0.25),
                              ),
                            ),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  isAr ? 'مقاعدك المختارة:' : 'Selected seats:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                ...flow.selectedSeats.map(
                                  (seat) => InputChip(
                                    label: Text(
                                      seat.seatNumber,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                    backgroundColor: const Color(0xFF22C55E),
                                    deleteIconColor: Colors.white,
                                    onDeleted: () => flow.toggleSeat(seat),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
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
            color: scheme.surface,
            border: Border(
              top: BorderSide(color: scheme.outline.withOpacity(0.35)),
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
                        color: scheme.secondary,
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

class _SeatStatCard extends StatelessWidget {
  const _SeatStatCard({
    required this.label,
    required this.value,
    required this.accentColor,
    required this.isDark,
  });

  final String label;
  final String value;
  final Color accentColor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkOutline : AppColors.lightSurfaceBorder,
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
