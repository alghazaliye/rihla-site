import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/network_config.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/models/visual_layout_models.dart';
import '../state/app_controller.dart';
import '../state/booking_flow_controller.dart';
import '../widgets/app_drawer.dart';
import '../widgets/common_states.dart';
import '../widgets/trip_card.dart';
import '../widgets/visual_layout_section.dart';

class HomeSearchScreen extends StatefulWidget {
  const HomeSearchScreen({
    super.key,
    required this.app,
    required this.flow,
  });

  final AppController app;
  final BookingFlowController flow;

  @override
  State<HomeSearchScreen> createState() => _HomeSearchScreenState();
}

class _HomeSearchScreenState extends State<HomeSearchScreen> {
  bool _updateDialogShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.flow.cities.isEmpty) widget.flow.loadInitialHomeData();
      _maybeShowOptionalUpdate();
    });
  }

  void _maybeShowOptionalUpdate() {
    if (_updateDialogShown || !mounted) return;
    final ver = widget.app.appVersion;
    if (!ver.isOptional || widget.app.optionalUpdateDismissed) return;
    _updateDialogShown = true;
    final isAr = widget.app.isArabic;
    final link = NetworkConfig.resolveLinkUrl(ver.updateUrl ?? widget.app.appSettings.playStoreUrl);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'يتوفر تحديث جديد' : 'Update Available'),
        content: Text(
          ver.updateMessage.isNotEmpty
              ? ver.updateMessage
              : (isAr
                  ? 'يتوفر إصدار أحدث (${ver.latestVersion}) من تطبيق هيّا نسافر.'
                  : 'A newer version (${ver.latestVersion}) is available.'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              widget.app.dismissOptionalUpdate();
              Navigator.pop(ctx);
            },
            child: Text(isAr ? 'لاحقًا' : 'Later'),
          ),
          if (link != null)
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final uri = Uri.tryParse(link);
                if (uri != null && uri.scheme == 'https') {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              child: Text(isAr ? 'تحديث الآن' : 'Update Now'),
            ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.flow.travelDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 180)),
    );
    if (picked != null) widget.flow.setTravelDate(picked);
  }

  /// يُنفّذ الإجراء الآمن المربوط بعنصر من المصمم المرئي.
  /// لا ينفّذ أي منطق مالي؛ فقط تنقّل داخلي أو فتح رابط https خارجي.
  void _handleVisualAction(String action, String? actionUrl) {
    switch (action) {
      case VisualActions.trips:
      case VisualActions.search:
      case VisualActions.home:
        context.go('/home');
      case VisualActions.bookings:
        context.go('/bookings');
      case VisualActions.tickets:
        context.push('/tickets');
      case VisualActions.savedPassengers:
        context.push('/saved-passengers');
      case VisualActions.profile:
        context.go('/account');
      case VisualActions.settings:
        context.push('/settings');
      case VisualActions.notifications:
        context.push('/notifications');
      case VisualActions.security:
        context.push('/security');
      case VisualActions.support:
      case VisualActions.about:
      case VisualActions.faq:
      case VisualActions.privacy:
      case VisualActions.terms:
        context.push('/support');
      case VisualActions.externalUrl:
        openSafeExternalUrl(actionUrl);
      default:
        break;
    }
  }

  Future<void> _refreshAll() async {
    await widget.flow.loadInitialHomeData();
    await widget.app.refreshLayouts();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final flow = widget.flow;

    return Scaffold(
      drawer: AppSideDrawer(app: widget.app),
      appBar: AppBar(
        title: Text(isAr ? 'هيّا نسافر' : 'HAYYA NSAFFER'),
        actions: [
          IconButton(
            tooltip: isAr ? 'الإشعارات' : 'Notifications',
            onPressed: () => context.push('/notifications'),
            icon: Badge(
              isLabelVisible: widget.app.unreadNotifications > 0,
              label: Text('${widget.app.unreadNotifications}'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'رحلتك تبدأ من هنا' : 'Your journey starts here',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAr
                        ? 'قارن شركات النقل واحجز مقعدك بسهولة وأمان.'
                        : 'Compare carriers and reserve your seat effortlessly.',
                    style: const TextStyle(color: Colors.white70, fontSize: 13.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (widget.app.layoutFor('home') != null) ...[
              VisualLayoutSection(
                layout: widget.app.layoutFor('home'),
                isArabic: isAr,
                onAction: _handleVisualAction,
                liveTrips: flow.upcomingTrips,
                isLoadingTrips: flow.upcomingLoading,
                tripsError: flow.upcomingError,
                liveDestinations: flow.cities,
                isLoadingDestinations: flow.citiesLoading,
                destinationsError: flow.citiesError,
                onSelectTrip: (t) {
                  flow.loadTripDetail(t.id);
                  context.push('/trips/${t.id}');
                },
                onSelectDestination: (c) {
                  flow.setDestination(c);
                },
              ),
              const SizedBox(height: 16),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: flow.originCity?.id,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: isAr ? 'من' : 'From',
                              prefixIcon: const Icon(Icons.trip_origin_rounded),
                            ),
                            items: flow.cities
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text(c.localizedName(isAr)),
                                  ),
                                )
                                .toList(),
                            onChanged: (id) {
                              for (final x in flow.cities) {
                                if (x.id == id) {
                                  flow.setOrigin(x);
                                  break;
                                }
                              }
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: isAr ? 'تبديل المدينتين' : 'Swap cities',
                          onPressed: flow.swapCities,
                          icon: const Icon(Icons.swap_horiz_rounded),
                        ),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: flow.destinationCity?.id,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: isAr ? 'إلى' : 'To',
                              prefixIcon: const Icon(Icons.location_on_outlined),
                            ),
                            items: flow.cities
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text(c.localizedName(isAr)),
                                  ),
                                )
                                .toList(),
                            onChanged: (id) {
                              for (final x in flow.cities) {
                                if (x.id == id) {
                                  flow.setDestination(x);
                                  break;
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_today_rounded, size: 18),
                            label: Text(flow.formattedDate),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline.withOpacity(0.5),
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: isAr ? 'تقليل المسافرين' : 'Decrease',
                                onPressed: () => flow.setPassengersCount(flow.passengersCount - 1),
                                icon: const Icon(Icons.remove_rounded),
                              ),
                              Text('${flow.passengersCount}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              IconButton(
                                tooltip: isAr ? 'زيادة المسافرين' : 'Increase',
                                onPressed: () => flow.setPassengersCount(flow.passengersCount + 1),
                                icon: const Icon(Icons.add_rounded),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (flow.citiesError != null) ...[
                      const SizedBox(height: 10),
                      Text(flow.citiesError!, style: const TextStyle(color: AppColors.error, fontSize: 12.5)),
                    ],
                    if (flow.searchError != null) ...[
                      const SizedBox(height: 10),
                      Text(flow.searchError!, style: const TextStyle(color: AppColors.error, fontSize: 12.5)),
                    ],
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: flow.searchLoading
                          ? null
                          : () async {
                              final ok = await flow.searchTrips(isAr);
                              if (ok && context.mounted) context.push('/results');
                            },
                      icon: const Icon(Icons.search_rounded),
                      label: Text(isAr ? 'ابحث عن رحلة' : 'Search Trips'),
                    ),
                  ],
                ),
              ),
            ),
            if (widget.app.homeBanners.isNotEmpty) ...[
              const SizedBox(height: 18),
              SizedBox(
                height: 146,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.app.homeBanners.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final b = widget.app.homeBanners[i];
                    final imageUrl = NetworkConfig.resolveMediaUrl(b.imageUrl);
                    final target = NetworkConfig.resolveLinkUrl(b.linkUrl);
                    return SizedBox(
                      width: 280,
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: target == null
                              ? null
                              : () async {
                                  final uri = Uri.tryParse(target);
                                  if (uri != null && uri.scheme == 'https') {
                                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                                  }
                                },
                          child: Row(
                            children: [
                              if (imageUrl != null)
                                Image.network(
                                  imageUrl,
                                  width: 108,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const SizedBox(
                                    width: 108,
                                    child: Icon(Icons.campaign_rounded, size: 32),
                                  ),
                                ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        b.localizedTitle(isAr),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (b.localizedBody(isAr).isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          b.localizedBody(isAr),
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 22),
            Text(
              isAr ? 'الرحلات القادمة' : 'Upcoming Trips',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (flow.upcomingLoading)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
            else if (flow.upcomingError != null)
              ErrorStateView(
                message: flow.upcomingError!,
                retryLabel: isAr ? 'إعادة المحاولة' : 'Retry',
                onRetry: flow.loadUpcomingTrips,
              )
            else if (flow.upcomingTrips.isEmpty)
              EmptyStateView(
                icon: Icons.directions_bus_outlined,
                title: isAr ? 'لا توجد رحلات قادمة حاليًا' : 'No upcoming trips right now',
              )
            else
              ...flow.upcomingTrips.map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TripCard(
                    trip: t,
                    isArabic: isAr,
                    onTap: () {
                      flow.loadTripDetail(t.id);
                      context.push('/trips/${t.id}');
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
