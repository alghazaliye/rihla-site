import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/network_config.dart';
import '../../core/media/app_media_cache.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/models/config_models.dart';
import '../../domain/models/core_models.dart';
import '../../domain/models/visual_layout_models.dart';
import '../state/app_controller.dart';
import '../state/booking_flow_controller.dart';
import '../widgets/app_drawer.dart';
import '../widgets/common_states.dart';
import '../widgets/trip_card.dart';
import '../widgets/visual_layout_section.dart';

class HomeSearchScreen extends StatefulWidget {
  const HomeSearchScreen({super.key, required this.app, required this.flow});

  final AppController app;
  final BookingFlowController flow;

  @override
  State<HomeSearchScreen> createState() => _HomeSearchScreenState();
}

class _HomeSearchScreenState extends State<HomeSearchScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchCardKey = GlobalKey();
  final _heroPageController = PageController();
  int _heroPage = 0;
  double _swapTurns = 0;
  bool _updateDialogShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.flow.cities.isEmpty || widget.flow.companies.isEmpty) {
        widget.flow.loadInitialHomeData();
      }
      _maybeShowOptionalUpdate();
    });
  }

  @override
  void dispose() {
    _heroPageController.dispose();
    super.dispose();
  }

  void _maybeShowOptionalUpdate() {
    if (_updateDialogShown || !mounted) return;
    final ver = widget.app.appVersion;
    if (!ver.isOptional || widget.app.optionalUpdateDismissed) return;
    _updateDialogShown = true;
    final isAr = widget.app.isArabic;
    final link = NetworkConfig.resolveLinkUrl(
      ver.updateUrl ?? widget.app.appSettings.playStoreUrl,
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'يتوفر تحديث جديد' : 'Update Available'),
        content: Text(
          ver.updateMessage.isNotEmpty
              ? ver.updateMessage
              : (isAr
                    ? 'يتوفر إصدار أحدث (${ver.latestVersion}) من تطبيق هيا نسافر.'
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

  void _scrollToSearch() {
    final ctx = _searchCardKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: 0.08,
      );
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = widget.flow.travelDate.isBefore(today)
        ? today
        : widget.flow.travelDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 180)),
    );
    if (picked != null) widget.flow.setTravelDate(picked);
  }

  Future<void> _pickCity({required bool isOrigin}) async {
    final isAr = widget.app.isArabic;
    final flow = widget.flow;
    if (flow.cities.isEmpty && !flow.citiesLoading) {
      unawaited(flow.loadCities());
    }
    final selected = await showModalBottomSheet<CityOption>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _CityPickerSheet(
        title: isOrigin
            ? (isAr ? 'اختر مدينة الانطلاق' : 'Select Origin City')
            : (isAr ? 'اختر مدينة الوصول' : 'Select Destination City'),
        cities: flow.cities,
        selectedId: isOrigin ? flow.originCity?.id : flow.destinationCity?.id,
        isLoading: flow.citiesLoading,
        errorMessage: flow.citiesError,
        isArabic: isAr,
      ),
    );
    if (selected != null) {
      if (isOrigin) {
        flow.setOrigin(selected);
      } else {
        flow.setDestination(selected);
      }
    }
  }

  Future<void> _pickBusType() async {
    final isAr = widget.app.isArabic;
    final flow = widget.flow;
    if (flow.companies.isEmpty && !flow.companiesLoading) {
      unawaited(flow.loadCompanies());
    }
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _BusTypePickerSheet(
        isArabic: isAr,
        selectedBusType: flow.selectedBusType,
        availableBusTypes: flow.availableBusTypes,
        isLoading: flow.companiesLoading && flow.upcomingLoading,
      ),
    );
    if (chosen != null) {
      flow.setBusType(chosen.isEmpty ? null : chosen);
    }
  }

  void _openCompanySheet(CompanyItem company) {
    final isAr = widget.app.isArabic;
    final trips = widget.flow.upcomingTripsForCompany(company);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _CompanyDetailsSheet(
        company: company,
        trips: trips,
        isArabic: isAr,
        onSelectTrip: (trip) {
          Navigator.pop(ctx);
          widget.flow.loadTripDetail(trip.id);
          context.push('/trips/${trip.id}');
        },
      ),
    );
  }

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
    return ListenableBuilder(
      listenable: Listenable.merge([widget.app, widget.flow]),
      builder: (context, _) {
        final isAr = widget.app.isArabic;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final flow = widget.flow;
        final heroBanners = widget.app.activeHeroBanners;
        final homeAdsAfterSearch = widget.app.homeAdsFor('home_after_search');
        final homeAdsAfterCarriers = widget.app.homeAdsFor(
          'home_after_carriers',
        );
        final homeAdsBeforeTrips = widget.app.homeAdsFor('home_before_trips');
        final activeOffers = widget.app.activeOffers;
        final totalHeroSlides = 1 + heroBanners.length;
        final safeHeroPage = _heroPage.clamp(0, totalHeroSlides - 1);

        return Scaffold(
          key: _scaffoldKey,
          drawer: AppSideDrawer(app: widget.app),
          backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
          body: Container(
            decoration: isDark
                ? null
                : const BoxDecoration(
                    gradient: AppColors.lightScaffoldGradient,
                  ),
            child: Column(
              children: [
                _HomeTopHeader(
                  isArabic: isAr,
                  isDark: isDark,
                  unreadNotifications: widget.app.unreadNotifications,
                  onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                  onNotificationsTap: () => context.push('/notifications'),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refreshAll,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 118),
                      children: [
                        // 1. Hero Banner (Tourist bus on mountain road + Makkah Clock Tower — NO airplanes)
                        _HeroBannerCarousel(
                          controller: _heroPageController,
                          currentPage: safeHeroPage,
                          totalSlides: totalHeroSlides,
                          isArabic: isAr,
                          isDark: isDark,
                          introText: widget.app.appSettings.introText,
                          banners: heroBanners,
                          onPageChanged: (p) => setState(() => _heroPage = p),
                          onCtaTap: _scrollToSearch,
                        ),
                        const SizedBox(height: 16),

                        // 2. Search Engine Card («ابحث عن رحلتك»)
                        _SearchEngineCard(
                          key: _searchCardKey,
                          isArabic: isAr,
                          isDark: isDark,
                          flow: flow,
                          swapTurns: _swapTurns,
                          onPickOrigin: () => _pickCity(isOrigin: true),
                          onPickDestination: () => _pickCity(isOrigin: false),
                          onSwap: () {
                            setState(() => _swapTurns += 0.5);
                            flow.swapCities();
                          },
                          onPickBusType: _pickBusType,
                          onPickDate: _pickDate,
                          onSearch: () async {
                            final ok = await flow.searchTrips(isAr);
                            if (ok && context.mounted) context.push('/results');
                          },
                        ),
                        if (homeAdsAfterSearch.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _PromoMediaStrip(
                            key: const ValueKey('home_ads_after_search_strip'),
                            items: homeAdsAfterSearch,
                            isArabic: isAr,
                            isDark: isDark,
                            onFallbackTap: _scrollToSearch,
                          ),
                        ],
                        const SizedBox(height: 22),

                        // 3. Real Carriers Section («شركات النقل المتاحة»)
                        _CarriersSection(
                          isArabic: isAr,
                          isDark: isDark,
                          companies: flow.companies,
                          isLoading: flow.companiesLoading,
                          errorMessage: flow.companiesError,
                          onRetry: flow.loadCompanies,
                          onTapCompany: _openCompanySheet,
                        ),

                        if (homeAdsAfterCarriers.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          _PromoMediaStrip(
                            key: const ValueKey(
                              'home_ads_after_carriers_strip',
                            ),
                            items: homeAdsAfterCarriers,
                            isArabic: isAr,
                            isDark: isDark,
                            onFallbackTap: _scrollToSearch,
                          ),
                        ],

                        if (activeOffers.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          _OfferCampaignStrip(
                            key: const ValueKey('home_offers_campaign_strip'),
                            items: activeOffers,
                            isArabic: isAr,
                            isDark: isDark,
                            onFallbackTap: _scrollToSearch,
                          ),
                        ],

                        // 4. Published Visual Builder layout (only when published on server)
                        if (widget.app.layoutFor('home') != null) ...[
                          const SizedBox(height: 20),
                          VisualLayoutSection(
                            layout: widget.app.layoutFor('home'),
                            isArabic: isAr,
                            horizontalPadding: 0,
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
                            onSelectDestination: (c) => flow.setDestination(c),
                          ),
                        ],

                        if (homeAdsBeforeTrips.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          _PromoMediaStrip(
                            key: const ValueKey('home_ads_before_trips_strip'),
                            items: homeAdsBeforeTrips,
                            isArabic: isAr,
                            isDark: isDark,
                            onFallbackTap: _scrollToSearch,
                          ),
                        ],

                        // 5. Upcoming Trips Section (preserved real trips list)
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkSurfaceAlt
                                    : AppColors.brandSkyTint,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.schedule_rounded,
                                size: 18,
                                color: isDark
                                    ? const Color(0xFF5CADFF)
                                    : AppColors.brandNavy,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isAr ? 'الرحلات القادمة' : 'Upcoming Trips',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? AppColors.darkText
                                        : AppColors.brandNavy,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (flow.upcomingLoading && flow.upcomingTrips.isEmpty)
                          const TripCardSkeletonList(count: 2)
                        else if (flow.upcomingError != null &&
                            flow.upcomingTrips.isEmpty)
                          ErrorStateView(
                            message: flow.upcomingError!,
                            retryLabel: isAr ? 'إعادة المحاولة' : 'Retry',
                            onRetry: flow.loadUpcomingTrips,
                          )
                        else if (flow.upcomingTrips.isEmpty)
                          EmptyStateView(
                            icon: Icons.directions_bus_outlined,
                            title: isAr
                                ? 'لا توجد رحلات قادمة حاليًا'
                                : 'No upcoming trips right now',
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
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Top Header matching the reference screenshot:
/// Menu button (start/right in RTL) | Centered Logo + Brand | Notifications bell with unread dot (end/left in RTL).
/// Intentionally contains NO Login button.
class _HomeTopHeader extends StatelessWidget {
  const _HomeTopHeader({
    required this.isArabic,
    required this.isDark,
    required this.unreadNotifications,
    required this.onMenuTap,
    required this.onNotificationsTap,
  });

  final bool isArabic;
  final bool isDark;
  final int unreadNotifications;
  final VoidCallback onMenuTap;
  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    final buttonBg = isDark
        ? AppColors.darkSurface
        : Colors.white.withOpacity(0.92);
    final iconColor = isDark ? AppColors.darkText : AppColors.brandNavy;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            _HeaderCircleButton(
              key: const ValueKey('home_menu_button'),
              tooltip: isArabic ? 'القائمة الجانبية' : 'Menu',
              backgroundColor: buttonBg,
              isDark: isDark,
              onTap: onMenuTap,
              child: Icon(Icons.menu_rounded, color: iconColor, size: 24),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/hayya_icon.png',
                      width: 42,
                      height: 42,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.brandNavy,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.directions_bus_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic ? 'هيا نسافر' : 'HAYYA NSAFFER',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkText
                                : AppColors.brandNavy,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            height: 1.05,
                            letterSpacing: -0.2,
                          ),
                        ),
                        Text(
                          'HAYYA NSAFFER',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkTextMuted
                                : AppColors.brandNavy.withOpacity(0.82),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _HeaderCircleButton(
              key: const ValueKey('home_notifications_button'),
              tooltip: isArabic ? 'الإشعارات' : 'Notifications',
              backgroundColor: isDark
                  ? AppColors.darkSurface
                  : AppColors.brandSkyTint.withOpacity(0.88),
              isDark: isDark,
              onTap: onNotificationsTap,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    Icons.notifications_rounded,
                    color: isDark
                        ? const Color(0xFF5CADFF)
                        : AppColors.brandNavy,
                    size: 23,
                  ),
                  if (unreadNotifications > 0)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkSurface
                                : Colors.white,
                            width: 1.6,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    super.key,
    required this.tooltip,
    required this.backgroundColor,
    required this.isDark,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final Color backgroundColor;
  final bool isDark;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkOutline
                        : AppColors.lightSurfaceBorder.withOpacity(0.9),
                  ),
                  boxShadow: isDark
                      ? const []
                      : [
                          BoxShadow(
                            color: AppColors.brandNavy.withOpacity(0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroBannerCarousel extends StatelessWidget {
  const _HeroBannerCarousel({
    required this.controller,
    required this.currentPage,
    required this.totalSlides,
    required this.isArabic,
    required this.isDark,
    required this.introText,
    required this.banners,
    required this.onPageChanged,
    required this.onCtaTap,
  });

  final PageController controller;
  final int currentPage;
  final int totalSlides;
  final bool isArabic;
  final bool isDark;
  final String introText;
  final List<HomeBannerItem> banners;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onCtaTap;

  @override
  Widget build(BuildContext context) {
    final displayDots = totalSlides.clamp(1, 5);
    return Container(
      height: 212,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppColors.floatingPillShadow(isDark),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: controller,
              itemCount: totalSlides,
              onPageChanged: onPageChanged,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _PrimaryHeroSlide(
                    isArabic: isArabic,
                    introText: introText,
                    onCtaTap: onCtaTap,
                  );
                }
                final b = banners[index - 1];
                final linkUrl = NetworkConfig.resolveLinkUrl(b.linkUrl);
                final textColor = AppMediaCache.parseHexColor(
                  b.textColor,
                  Colors.white,
                );
                final overlayAlpha = (b.overlayOpacity.clamp(0, 90) / 100.0);
                final ctaLabel = b.localizedCta(isArabic);
                final title = b.localizedTitle(isArabic);
                final body = b.localizedBody(isArabic);
                final fallbackBg = Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.heroGradient,
                  ),
                );
                return GestureDetector(
                  onTap: () async {
                    if (linkUrl != null) {
                      final uri = Uri.tryParse(linkUrl);
                      if (uri != null && uri.scheme == 'https') {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                        return;
                      }
                    }
                    onCtaTap();
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (b.hasImage)
                        CachedMediaImage(
                          rawUrl: b.imageUrl,
                          fit: AppMediaCache.parseBoxFit(b.scaleMode),
                          alignment: AppMediaCache.parseFocalAlignment(
                            b.focalPoint,
                          ),
                          fallback: fallbackBg,
                        )
                      else
                        fallbackBg,
                      if (overlayAlpha > 0)
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.brandNavy.withOpacity(
                                  (overlayAlpha * 0.45).clamp(0.0, 0.9),
                                ),
                                AppColors.brandNavy.withOpacity(
                                  overlayAlpha.clamp(0.0, 0.92),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (b.showText &&
                          (title.isNotEmpty ||
                              body.isNotEmpty ||
                              ctaLabel.isNotEmpty))
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (title.isNotEmpty)
                                Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              if (body.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: textColor.withOpacity(0.86),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              if (ctaLabel.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.brandNavy,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.28),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        ctaLabel,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 16,
                                        color: AppColors.brandGold,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            if (displayDots > 1)
              Positioned(
                bottom: 12,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    displayDots,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == currentPage ? 20 : 8,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == currentPage
                            ? Colors.white
                            : Colors.white.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryHeroSlide extends StatelessWidget {
  const _PrimaryHeroSlide({
    required this.isArabic,
    required this.introText,
    required this.onCtaTap,
  });

  final bool isArabic;
  final String introText;
  final VoidCallback onCtaTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = introText.trim().isNotEmpty
        ? introText.trim()
        : (isArabic
              ? 'لتطبيق هيا نسافر لحجز تذاكر الحافلات\nوالتنقل البري'
              : 'Compare intercity bus carriers and\nbook your seat effortlessly');

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/hero_bus_banner.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            decoration: const BoxDecoration(
              gradient: AppColors.heroSkyFallbackGradient,
            ),
          ),
        ),
        // Soft pale-blue sky tint for legible dark-navy headline
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.5, 1.0],
              colors: [
                const Color(0xFFD8EEFF).withOpacity(0.72),
                const Color(0xFFD8EEFF).withOpacity(0.24),
                Colors.black.withOpacity(0.16),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          child: Column(
            children: [
              Text(
                isArabic ? 'هيا نسافر' : 'HAYYA NSAFFER',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.brandNavy,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.brandNavy.withOpacity(0.92),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              const Spacer(),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Material(
                  color: AppColors.brandNavy,
                  borderRadius: BorderRadius.circular(999),
                  elevation: 2,
                  shadowColor: AppColors.brandNavy.withOpacity(0.35),
                  child: InkWell(
                    key: const ValueKey('hero_cta_button'),
                    onTap: onCtaTap,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isArabic
                                ? 'لا تلف.. قارن واحجز'
                                : 'Compare & Book Now',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.brandGold,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchEngineCard extends StatelessWidget {
  const _SearchEngineCard({
    super.key,
    required this.isArabic,
    required this.isDark,
    required this.flow,
    required this.swapTurns,
    required this.onPickOrigin,
    required this.onPickDestination,
    required this.onSwap,
    required this.onPickBusType,
    required this.onPickDate,
    required this.onSearch,
  });

  final bool isArabic;
  final bool isDark;
  final BookingFlowController flow;
  final double swapTurns;
  final VoidCallback onPickOrigin;
  final VoidCallback onPickDestination;
  final VoidCallback onSwap;
  final VoidCallback onPickBusType;
  final VoidCallback onPickDate;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final tileBg = isDark
        ? AppColors.darkSurfaceAlt
        : AppColors.lightSurfaceAlt;
    final borderColor = isDark
        ? AppColors.darkOutline
        : AppColors.lightSurfaceBorder;
    final titleColor = isDark ? AppColors.darkText : AppColors.brandNavy;
    final mutedColor = isDark
        ? AppColors.darkTextMuted
        : AppColors.lightTextMuted;
    final badgeBg = isDark ? const Color(0xFF1D3252) : AppColors.brandSkyTint;
    final badgeFg = isDark ? const Color(0xFF5CADFF) : AppColors.brandBlue;

    final originText = flow.originCity != null
        ? flow.originCity!.localizedName(isArabic)
        : (isArabic ? 'اختر المدينة' : 'Select city');
    final destText = flow.destinationCity != null
        ? flow.destinationCity!.localizedName(isArabic)
        : (isArabic ? 'اختر المدينة' : 'Select city');
    final busTypeText = BookingFlowController.formatBusTypeLabel(
      flow.selectedBusType,
      isArabic,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: borderColor),
        boxShadow: AppColors.softCardShadow(isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Heading («ابحث عن رحلتك» + pin icon)
          Row(
            children: [
              Icon(Icons.location_on_rounded, color: badgeFg, size: 24),
              const SizedBox(width: 6),
              Text(
                isArabic ? 'ابحث عن رحلتك' : 'Search Your Trip',
                style: TextStyle(
                  color: titleColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Origin & Destination with overlapping circular Swap button
          Stack(
            alignment: AlignmentDirectional.centerEnd,
            children: [
              Column(
                children: [
                  _SelectorTile(
                    key: const ValueKey('origin_city_field'),
                    backgroundColor: tileBg,
                    borderColor: borderColor,
                    badgeBg: badgeBg,
                    badgeIcon: Icons.my_location_rounded,
                    badgeColor: badgeFg,
                    label: isArabic ? 'مدينة الانطلاق' : 'Origin City',
                    value: originText,
                    labelColor: mutedColor,
                    valueColor: flow.originCity != null
                        ? titleColor
                        : titleColor.withOpacity(0.82),
                    endReservedWidth: 56,
                    onTap: onPickOrigin,
                  ),
                  const SizedBox(height: 10),
                  _SelectorTile(
                    key: const ValueKey('destination_city_field'),
                    backgroundColor: tileBg,
                    borderColor: borderColor,
                    badgeBg: badgeBg,
                    badgeIcon: Icons.location_on_rounded,
                    badgeColor: badgeFg,
                    label: isArabic ? 'مدينة الوصول' : 'Destination City',
                    value: destText,
                    labelColor: mutedColor,
                    valueColor: flow.destinationCity != null
                        ? titleColor
                        : titleColor.withOpacity(0.82),
                    endReservedWidth: 56,
                    onTap: onPickDestination,
                  ),
                ],
              ),
              PositionedDirectional(
                end: 12,
                child: Tooltip(
                  message: isArabic ? 'تبديل المدينتين' : 'Swap cities',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('swap_cities_button'),
                      onTap: onSwap,
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurface
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: borderColor,
                                width: 1.2,
                              ),
                              boxShadow: AppColors.softCardShadow(isDark),
                            ),
                            child: AnimatedRotation(
                              turns: swapTurns,
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                Icons.swap_vert_rounded,
                                color: isDark
                                    ? const Color(0xFF5CADFF)
                                    : AppColors.brandNavy,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Bus Type Selector (dynamically populated from real backend `companies.bus_types`)
          _SelectorTile(
            key: const ValueKey('bus_type_field'),
            backgroundColor: tileBg,
            borderColor: borderColor,
            badgeBg: badgeBg,
            badgeIcon: Icons.directions_bus_rounded,
            badgeColor: isDark ? const Color(0xFF5CADFF) : AppColors.brandNavy,
            label: isArabic ? 'نوع الباص' : 'Bus Type',
            value: busTypeText,
            labelColor: mutedColor,
            valueColor: titleColor,
            trailing: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: isDark ? AppColors.darkText : AppColors.brandNavy,
              size: 24,
            ),
            onTap: onPickBusType,
          ),
          const SizedBox(height: 10),

          // Date & Passengers side-by-side
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _SelectorTile(
                    key: const ValueKey('travel_date_field'),
                    backgroundColor: tileBg,
                    borderColor: borderColor,
                    badgeBg: badgeBg,
                    badgeIcon: Icons.calendar_month_rounded,
                    badgeColor: badgeFg,
                    label: isArabic ? 'تاريخ السفر' : 'Travel Date',
                    value: flow.formattedDate,
                    labelColor: mutedColor,
                    valueColor: titleColor,
                    valueFontSize: 14,
                    compact: true,
                    height: 78,
                    onTap: onPickDate,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 78),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tileBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isArabic ? 'عدد الركاب' : 'Passengers',
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: IconButton(
                                key: const ValueKey('passengers_increment'),
                                padding: EdgeInsets.zero,
                                tooltip: isArabic
                                    ? 'زيادة الركاب'
                                    : 'Increase passengers',
                                onPressed: flow.passengersCount < 8
                                    ? () => flow.setPassengersCount(
                                        flow.passengersCount + 1,
                                      )
                                    : null,
                                icon: Icon(
                                  Icons.add_rounded,
                                  size: 20,
                                  color: flow.passengersCount < 8
                                      ? titleColor
                                      : mutedColor.withOpacity(0.45),
                                ),
                              ),
                            ),
                            Flexible(
                              child: Text(
                                '${flow.passengersCount}',
                                key: const ValueKey('passengers_count_text'),
                                style: TextStyle(
                                  color: titleColor,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: IconButton(
                                key: const ValueKey('passengers_decrement'),
                                padding: EdgeInsets.zero,
                                tooltip: isArabic
                                    ? 'تقليل الركاب'
                                    : 'Decrease passengers',
                                onPressed: flow.passengersCount > 1
                                    ? () => flow.setPassengersCount(
                                        flow.passengersCount - 1,
                                      )
                                    : null,
                                icon: Icon(
                                  Icons.remove_rounded,
                                  size: 20,
                                  color: flow.passengersCount > 1
                                      ? titleColor
                                      : mutedColor.withOpacity(0.45),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (flow.citiesError != null || flow.searchError != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.errorSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      flow.searchError ?? flow.citiesError!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),
          // Full-width deep-navy Search Button
          SizedBox(
            height: 54,
            child: ElevatedButton(
              key: const ValueKey('search_trips_button'),
              onPressed: flow.searchLoading ? null : onSearch,
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark
                    ? const Color(0xFF157DFB)
                    : AppColors.brandNavy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: flow.searchLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.search_rounded, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          isArabic ? 'ابحث عن رحلة' : 'Search Trips',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectorTile extends StatelessWidget {
  const _SelectorTile({
    super.key,
    required this.backgroundColor,
    required this.borderColor,
    required this.badgeBg,
    required this.badgeIcon,
    required this.badgeColor,
    required this.label,
    required this.value,
    required this.labelColor,
    required this.valueColor,
    required this.onTap,
    this.trailing,
    this.endReservedWidth = 0,
    this.valueFontSize = 15.5,
    this.compact = false,
    this.height = 68,
  });

  final Color backgroundColor;
  final Color borderColor;
  final Color badgeBg;
  final IconData badgeIcon;
  final Color badgeColor;
  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;
  final VoidCallback onTap;
  final Widget? trailing;
  final double endReservedWidth;
  final double valueFontSize;
  final bool compact;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          padding: EdgeInsetsDirectional.only(
            start: compact ? 10 : 12,
            end: endReservedWidth > 0 ? endReservedWidth : (compact ? 10 : 12),
            top: 8,
            bottom: 8,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 38 : 42,
                height: compact ? 38 : 42,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  badgeIcon,
                  color: badgeColor,
                  size: compact ? 20 : 22,
                ),
              ),
              SizedBox(width: compact ? 8 : 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: labelColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: valueColor,
                        fontSize: valueFontSize,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

class _CarriersSection extends StatelessWidget {
  const _CarriersSection({
    required this.isArabic,
    required this.isDark,
    required this.companies,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onTapCompany,
  });

  final bool isArabic;
  final bool isDark;
  final List<CompanyItem> companies;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final ValueChanged<CompanyItem> onTapCompany;

  @override
  Widget build(BuildContext context) {
    final titleColor = isDark ? AppColors.darkText : AppColors.brandNavy;
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final borderColor = isDark
        ? AppColors.darkOutline
        : AppColors.lightSurfaceBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.apartment_rounded, color: titleColor, size: 20),
            const SizedBox(width: 6),
            Text(
              isArabic ? 'شركات النقل المتاحة' : 'Available Carriers',
              style: TextStyle(
                color: titleColor,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (isLoading && companies.isEmpty)
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 4,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, __) => Container(
                width: 100,
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                ),
                child: const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            ),
          )
        else if (errorMessage != null && companies.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  color: AppColors.error,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
                TextButton(
                  onPressed: onRetry,
                  child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                ),
              ],
            ),
          )
        else if (companies.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              isArabic
                  ? 'لا توجد شركات نقل متاحة حاليًا.'
                  : 'No carriers available right now.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? AppColors.darkTextMuted
                    : AppColors.lightTextMuted,
              ),
            ),
          )
        else
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: companies.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final c = companies[i];
                final logoUrl = NetworkConfig.resolveMediaUrl(c.logoPath);
                return Material(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    key: ValueKey('carrier_card_${c.id}'),
                    onTap: () => onTapCompany(c),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 104,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderColor),
                        boxShadow: AppColors.softCardShadow(isDark),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 52,
                            height: 44,
                            alignment: Alignment.center,
                            child: logoUrl != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      logoUrl,
                                      width: 52,
                                      height: 44,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Icon(
                                        Icons.directions_bus_rounded,
                                        color: isDark
                                            ? const Color(0xFF5CADFF)
                                            : AppColors.brandBlue,
                                        size: 32,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    Icons.directions_bus_rounded,
                                    color: isDark
                                        ? const Color(0xFF5CADFF)
                                        : AppColors.brandBlue,
                                    size: 32,
                                  ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            c.displayName,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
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
    );
  }
}

class _CityPickerSheet extends StatefulWidget {
  const _CityPickerSheet({
    required this.title,
    required this.cities,
    required this.selectedId,
    required this.isLoading,
    required this.errorMessage,
    required this.isArabic,
  });

  final String title;
  final List<CityOption> cities;
  final String? selectedId;
  final bool isLoading;
  final String? errorMessage;
  final bool isArabic;

  @override
  State<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<_CityPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = widget.cities.where((c) {
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          c.nameEn.toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.68,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  autofocus: false,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: widget.isArabic
                        ? 'ابحث باسم المدينة...'
                        : 'Search city...',
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: widget.isLoading && widget.cities.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : widget.errorMessage != null && widget.cities.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            widget.errorMessage!,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : filtered.isEmpty
                    ? Center(
                        child: Text(
                          widget.isArabic
                              ? 'لا توجد مدن مطابقة للبحث'
                              : 'No matching cities',
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final c = filtered[i];
                          final selected = c.id == widget.selectedId;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            leading: Icon(
                              Icons.location_city_rounded,
                              color: selected
                                  ? AppColors.brandBlue
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                            ),
                            title: Text(
                              c.localizedName(widget.isArabic),
                              style: TextStyle(
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                            trailing: selected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.brandBlue,
                                  )
                                : null,
                            onTap: () => Navigator.pop(context, c),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BusTypePickerSheet extends StatelessWidget {
  const _BusTypePickerSheet({
    required this.isArabic,
    required this.selectedBusType,
    required this.availableBusTypes,
    required this.isLoading,
  });

  final bool isArabic;
  final String? selectedBusType;
  final List<String> availableBusTypes;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final allSelected =
        selectedBusType == null || selectedBusType!.trim().isEmpty;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Text(
                isArabic ? 'اختر نوع الباص' : 'Select Bus Type',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            ListTile(
              key: const ValueKey('bus_type_option_all'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: const Icon(
                Icons.directions_bus_rounded,
                color: AppColors.brandBlue,
              ),
              title: Text(
                isArabic ? 'جميع الأنواع' : 'All Types',
                style: TextStyle(
                  fontWeight: allSelected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              trailing: allSelected
                  ? const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.brandBlue,
                    )
                  : null,
              onTap: () => Navigator.pop(context, ''),
            ),
            if (isLoading && availableBusTypes.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (availableBusTypes.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Text(
                  isArabic
                      ? 'لا توجد أنواع حافلات إضافية مخصّصة حاليًا من الشركات المتاحة.'
                      : 'No additional bus types are currently listed by active carriers.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: availableBusTypes.length,
                  itemBuilder: (_, i) {
                    final raw = availableBusTypes[i];
                    final selected =
                        selectedBusType?.toLowerCase() == raw.toLowerCase();
                    return ListTile(
                      key: ValueKey('bus_type_option_$raw'),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(
                        Icons.airline_seat_recline_extra_rounded,
                        color: selected
                            ? AppColors.brandBlue
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      title: Text(
                        BookingFlowController.formatBusTypeLabel(raw, isArabic),
                        style: TextStyle(
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                      trailing: selected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.brandBlue,
                            )
                          : null,
                      onTap: () => Navigator.pop(context, raw),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CompanyDetailsSheet extends StatelessWidget {
  const _CompanyDetailsSheet({
    required this.company,
    required this.trips,
    required this.isArabic,
    required this.onSelectTrip,
  });

  final CompanyItem company;
  final List<TripSummary> trips;
  final bool isArabic;
  final ValueChanged<TripSummary> onSelectTrip;

  @override
  Widget build(BuildContext context) {
    final logoUrl = NetworkConfig.resolveMediaUrl(company.logoPath);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.lightSurfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.lightSurfaceBorder),
                    ),
                    child: logoUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              logoUrl,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.directions_bus_rounded,
                                color: AppColors.brandBlue,
                                size: 30,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.directions_bus_rounded,
                            color: AppColors.brandBlue,
                            size: 30,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          company.displayName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (company.rating != null && company.rating! > 0)
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 16,
                                color: AppColors.brandGold,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${company.rating!.toStringAsFixed(1)} (${company.ratingCount})',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (company.busTypes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: company.busTypes
                      .map(
                        (bt) => Chip(
                          avatar: const Icon(
                            Icons.directions_bus_rounded,
                            size: 16,
                          ),
                          label: Text(
                            BookingFlowController.formatBusTypeLabel(
                              bt,
                              isArabic,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                isArabic
                    ? 'الرحلات القادمة للشركة'
                    : 'Upcoming Trips from Carrier',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (trips.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    isArabic ? 'لا توجد رحلات قادمة مدرجة لهذه الشركة حاليًا.' : 'No upcoming trips listed for this carrier right now.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: trips.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => TripCard(
                      trip: trips[i],
                      isArabic: isArabic,
                      onTap: () => onSelectTrip(trips[i]),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders server-managed Home Ads (`home_ad`) for a specific placement.
/// Renders nothing when empty (zero hardcoded/mock ads).
class _PromoMediaStrip extends StatelessWidget {
  const _PromoMediaStrip({
    super.key,
    required this.items,
    required this.isArabic,
    required this.isDark,
    required this.onFallbackTap,
  });

  final List<HomeBannerItem> items;
  final bool isArabic;
  final bool isDark;
  final VoidCallback onFallbackTap;

  Future<void> _handleTap(HomeBannerItem item) async {
    final linkUrl = NetworkConfig.resolveLinkUrl(item.linkUrl);
    if (linkUrl != null) {
      final uri = Uri.tryParse(linkUrl);
      if (uri != null && uri.scheme == 'https') {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    onFallbackTap();
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final borderColor = isDark
        ? AppColors.darkOutline
        : AppColors.lightSurfaceBorder;

    return Column(
      children: items.map((item) {
        final title = item.localizedTitle(isArabic);
        final body = item.localizedBody(isArabic);
        final cta = item.localizedCta(isArabic);
        final textColor = AppMediaCache.parseHexColor(
          item.textColor,
          Colors.white,
        );
        final overlayAlpha = (item.overlayOpacity.clamp(0, 90) / 100.0);

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: isDark ? AppColors.darkSurface : AppColors.brandNavy,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey('home_ad_card_${item.id}'),
              onTap: () => _handleTap(item),
              child: Container(
                height: 124,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: borderColor),
                  boxShadow: AppColors.softCardShadow(isDark),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item.hasImage)
                      CachedMediaImage(
                        rawUrl: item.imageUrl,
                        fit: AppMediaCache.parseBoxFit(item.scaleMode),
                        alignment: AppMediaCache.parseFocalAlignment(
                          item.focalPoint,
                        ),
                        fallback: Container(
                          decoration: const BoxDecoration(
                            gradient: AppColors.heroGradient,
                          ),
                        ),
                      )
                    else
                      Container(
                        decoration: const BoxDecoration(
                          gradient: AppColors.heroGradient,
                        ),
                      ),
                    if (overlayAlpha > 0)
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.centerStart,
                            end: AlignmentDirectional.centerEnd,
                            colors: [
                              AppColors.brandNavy.withOpacity(
                                overlayAlpha.clamp(0.0, 0.92),
                              ),
                              AppColors.brandNavy.withOpacity(
                                (overlayAlpha * 0.45).clamp(0.0, 0.85),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (item.showText &&
                        (title.isNotEmpty || body.isNotEmpty || cta.isNotEmpty))
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (title.isNotEmpty)
                                    Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: textColor,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  if (body.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      body,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: textColor.withOpacity(0.86),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (cta.isNotEmpty) ...[
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  cta,
                                  style: const TextStyle(
                                    color: AppColors.brandNavy,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Horizontal Offers & Campaigns carousel driven solely by CMS `offer_campaign` records.
class _OfferCampaignStrip extends StatelessWidget {
  const _OfferCampaignStrip({
    super.key,
    required this.items,
    required this.isArabic,
    required this.isDark,
    required this.onFallbackTap,
  });

  final List<HomeBannerItem> items;
  final bool isArabic;
  final bool isDark;
  final VoidCallback onFallbackTap;

  Future<void> _handleTap(HomeBannerItem item) async {
    final linkUrl = NetworkConfig.resolveLinkUrl(item.linkUrl);
    if (linkUrl != null) {
      final uri = Uri.tryParse(linkUrl);
      if (uri != null && uri.scheme == 'https') {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    onFallbackTap();
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final titleColor = isDark ? AppColors.darkText : AppColors.brandNavy;
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final borderColor = isDark
        ? AppColors.darkOutline
        : AppColors.lightSurfaceBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.local_offer_rounded,
              color: isDark ? const Color(0xFF5CADFF) : AppColors.brandBlue,
              size: 20,
            ),
            const SizedBox(width: 6),
            Text(
              isArabic ? 'العروض والحملات' : 'Offers & Campaigns',
              style: TextStyle(
                color: titleColor,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final item = items[i];
              final title = item.localizedTitle(isArabic);
              final body = item.localizedBody(isArabic);
              final cta = item.localizedCta(isArabic);
              final textColor = AppMediaCache.parseHexColor(
                item.textColor,
                Colors.white,
              );
              final overlayAlpha = (item.overlayOpacity.clamp(0, 90) / 100.0);

              return Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('offer_campaign_card_${item.id}'),
                  onTap: () => _handleTap(item),
                  child: Container(
                    width: 248,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: borderColor),
                      boxShadow: AppColors.softCardShadow(isDark),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (item.hasImage)
                          CachedMediaImage(
                            rawUrl: item.imageUrl,
                            fit: AppMediaCache.parseBoxFit(item.scaleMode),
                            alignment: AppMediaCache.parseFocalAlignment(
                              item.focalPoint,
                            ),
                            fallback: Container(
                              decoration: const BoxDecoration(
                                gradient: AppColors.heroGradient,
                              ),
                            ),
                          )
                        else
                          Container(
                            decoration: const BoxDecoration(
                              gradient: AppColors.heroGradient,
                            ),
                          ),
                        if (overlayAlpha > 0)
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.brandNavy.withOpacity(
                                    (overlayAlpha * 0.35).clamp(0.0, 0.88),
                                  ),
                                  AppColors.brandNavy.withOpacity(
                                    overlayAlpha.clamp(0.0, 0.94),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (item.showText &&
                            (title.isNotEmpty ||
                                body.isNotEmpty ||
                                cta.isNotEmpty))
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (title.isNotEmpty)
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: textColor,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                if (body.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: textColor.withOpacity(0.86),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                                if (cta.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.brandGold,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      cta,
                                      style: const TextStyle(
                                        color: AppColors.brandNavy,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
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
    );
  }
}
