import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../state/app_controller.dart';
import '../state/booking_flow_controller.dart';
import '../widgets/common_states.dart';
import '../widgets/trip_card.dart';

class TripResultsScreen extends StatelessWidget {
  const TripResultsScreen({super.key, required this.app, required this.flow});

  final AppController app;
  final BookingFlowController flow;

  @override
  Widget build(BuildContext context) {
    final isAr = app.isArabic;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'نتائج الرحلات ومقارنة الشركات' : 'Trip Results'),
      ),
      body: ListenableBuilder(
        listenable: flow,
        builder: (context, _) {
          final liveTrips = flow.filteredSortedResults;
          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    if (flow.selectedBusType != null &&
                        flow.selectedBusType!.isNotEmpty) ...[
                      InputChip(
                        avatar: const Icon(
                          Icons.directions_bus_rounded,
                          size: 16,
                        ),
                        label: Text(
                          BookingFlowController.formatBusTypeLabel(
                            flow.selectedBusType,
                            isAr,
                          ),
                        ),
                        selected: true,
                        onDeleted: () {
                          flow.setBusType(null);
                          flow.searchTrips(isAr);
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                    ChoiceChip(
                      label: Text(isAr ? 'الأقرب وقتًا' : 'Earliest'),
                      selected: flow.sortMode == TripSortMode.departureAsc,
                      onSelected: (_) =>
                          flow.setSortMode(TripSortMode.departureAsc),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(isAr ? 'الأقل سعرًا' : 'Lowest Price'),
                      selected: flow.sortMode == TripSortMode.priceAsc,
                      onSelected: (_) =>
                          flow.setSortMode(TripSortMode.priceAsc),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: isAr
                          ? 'تُرتّب الأسعار داخل كل عملة على حدة'
                          : 'Prices are sorted within each currency',
                      child: ChoiceChip(
                        label: Text(isAr ? 'الأعلى سعرًا' : 'Highest Price'),
                        selected: flow.sortMode == TripSortMode.priceDesc,
                        onSelected: (_) =>
                            flow.setSortMode(TripSortMode.priceDesc),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(isAr ? 'الأكثر مقاعد' : 'Most Seats'),
                      selected: flow.sortMode == TripSortMode.seatsDesc,
                      onSelected: (_) =>
                          flow.setSortMode(TripSortMode.seatsDesc),
                    ),
                    ...flow.availableCarriers.map(
                      (carrier) => Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: FilterChip(
                          label: Text(carrier),
                          selected: flow.carrierFilter == carrier,
                          onSelected: (selected) =>
                              flow.setCarrierFilter(selected ? carrier : null),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: flow.searchLoading
                    ? const TripCardSkeletonList()
                    : flow.searchError != null
                    ? ErrorStateView(
                        message: flow.searchError!,
                        retryLabel: isAr ? 'إعادة المحاولة' : 'Retry',
                        onRetry: () => flow.searchTrips(isAr),
                      )
                    : liveTrips.isEmpty
                    ? EmptyStateView(
                        icon: Icons.search_off_rounded,
                        title: isAr
                            ? 'لا توجد رحلات مطابقة لبحثك'
                            : 'No matching trips found',
                        actionLabel: isAr ? 'تعديل البحث' : 'Edit Search',
                        onAction: () => context.pop(),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: liveTrips.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final t = liveTrips[i];
                          return TripCard(
                            trip: t,
                            isArabic: isAr,
                            onTap: () {
                              flow.loadTripDetail(t.id);
                              context.push('/trips/${t.id}');
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class TripDetailsScreen extends StatelessWidget {
  const TripDetailsScreen({
    super.key,
    required this.app,
    required this.flow,
    required this.tripId,
  });

  final AppController app;
  final BookingFlowController flow;
  final String tripId;

  @override
  Widget build(BuildContext context) {
    final isAr = app.isArabic;
    final detail = flow.tripDetail;

    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'تفاصيل الرحلة' : 'Trip Details')),
      body: flow.detailLoading
          ? const Center(child: CircularProgressIndicator())
          : flow.detailError != null
          ? ErrorStateView(
              message: flow.detailError!,
              retryLabel: isAr ? 'إعادة المحاولة' : 'Retry',
              onRetry: () => flow.loadTripDetail(tripId),
            )
          : detail == null
          ? EmptyStateView(
              icon: Icons.info_outline_rounded,
              title: isAr ? 'الرحلة غير متاحة' : 'Trip unavailable',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TripCard(trip: detail.summary, isArabic: isAr, onTap: () {}),
                if (detail.segments.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    isAr ? 'اختر مقطع الرحلة' : 'Select Segment',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...detail.segments.map(
                    (seg) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: RadioListTile<String>(
                        value: seg.id,
                        groupValue: flow.selectedSegment?.id,
                        onChanged: (_) => flow.selectSegment(seg),
                        title: Text('${seg.fromStation} → ${seg.toStation}'),
                        subtitle: Text(
                          '${seg.priceAmount} ${seg.currencyCode}',
                        ),
                      ),
                    ),
                  ),
                ],
                if (detail.stops.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    isAr ? 'محطات التوقف' : 'Stops Timeline',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...detail.stops.map(
                    (s) => ListTile(
                      leading: CircleAvatar(
                        radius: 14,
                        child: Text('${s.orderIndex}'),
                      ),
                      title: Text(s.stationName),
                      subtitle: Text(s.cityName),
                    ),
                  ),
                ],
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: detail == null
                ? null
                : () {
                    flow.loadSeatMap(
                      tripId,
                      segmentId: flow.selectedSegment?.id,
                    );
                    context.push('/seats');
                  },
            child: Text(isAr ? 'اختيار المقاعد' : 'Select Seats'),
          ),
        ),
      ),
    );
  }
}
