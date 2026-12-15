import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'app_state.dart';
import 'core/api_client.dart';
import 'models.dart';
import 'screens/auth_pages.dart';
import 'screens/tickets_notifications_pages.dart';

void main() => runApp(RihlaApp(state: AppState(ApiClient())));

String formatApiDate(DateTime date) =>
    DateFormat('yyyy-MM-dd', 'en_US').format(date);

class RihlaApp extends StatefulWidget {
  const RihlaApp({super.key, required this.state});
  final AppState state;

  @override
  State<RihlaApp> createState() => _RihlaAppState();
}

class _RihlaAppState extends State<RihlaApp> {
  @override
  void initState() {
    super.initState();
    widget.state.bootstrap();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (_, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'رحلة',
        locale: Locale(widget.state.languageCode),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        themeMode: widget.state.themeMode,
        theme: _theme(false),
        darkTheme: _theme(true),
        home: Shell(widget.state),
      ),
    );
  }

  ThemeData _theme(bool dark) => ThemeData(
        useMaterial3: true,
        brightness: dark ? Brightness.dark : Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff087f71),
          brightness: dark ? Brightness.dark : Brightness.light,
        ),
        scaffoldBackgroundColor:
            dark ? const Color(0xff0b1717) : const Color(0xfff7faf9),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
          filled: true,
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell(this.state, {super.key});
  final AppState state;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final openDrawer = () => _scaffoldKey.currentState?.openDrawer();
    final pages = [
      HomePage(
        widget.state,
        onGoToSearch: () => setState(() => index = 1),
        onOpenDrawer: openDrawer,
      ),
      SearchPage(widget.state),
      BookingsPage(widget.state),
      ProfilePage(
        widget.state,
        onOpenDrawer: openDrawer,
        onGoToBookings: () => setState(() => index = 2),
      ),
    ];

    return Scaffold(
      key: _scaffoldKey,
      drawer: _UserSideDrawer(
        state: widget.state,
        selectedIndex: index,
        onSelectTab: (i) => setState(() => index = i),
      ),
      body: SafeArea(child: pages[index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'البحث',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            label: 'حجوزاتي',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'حسابي',
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage(
    this.state, {
    super.key,
    this.onGoToSearch,
    this.onOpenDrawer,
  });

  final AppState state;
  final VoidCallback? onGoToSearch;
  final VoidCallback? onOpenDrawer;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: state.bootstrap,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              if (onOpenDrawer != null)
                IconButton(
                  tooltip: 'القائمة الجانبية',
                  onPressed: onOpenDrawer,
                  icon: const Icon(Icons.menu),
                ),
              CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Icon(
                  Icons.directions_bus,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: onOpenDrawer,
                  borderRadius: BorderRadius.circular(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'منصة رحلة',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        state.user != null
                            ? 'مرحبًا ${state.user!.name}'
                            : 'سافر براحة، واحجز بثقة',
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'الإشعارات',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => NotificationsPage(state)),
                ),
                icon: Badge(
                  isLabelVisible: state.unreadNotificationsCount > 0,
                  label: Text(
                    state.unreadNotificationsCount > 99
                        ? '99+'
                        : '${state.unreadNotificationsCount}',
                  ),
                  child: const Icon(Icons.notifications_none),
                ),
              ),
              IconButton(
                tooltip: 'المظهر (تلقائي / نهاري / ليلي)',
                onPressed: state.cycleThemeMode,
                icon: Icon(
                  state.themeMode == ThemeMode.system
                      ? Icons.brightness_auto
                      : (state.themeMode == ThemeMode.light ? Icons.light_mode : Icons.dark_mode),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (state.error != null) ...[
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: Icon(
                  Icons.cloud_off,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
                title: Text(
                  state.error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
                trailing: TextButton(
                  onPressed: state.bootstrap,
                  child: const Text('إعادة المحاولة'),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          _hero(context),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'المدن المتاحة من الخادم',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              if (state.selectedCountry != null)
                Text(
                  state.selectedCountry!.name,
                  style: TextStyle(color: Theme.of(context).colorScheme.primary),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.loading && state.cities.isEmpty)
            const LoadingCard()
          else if (state.cities.isEmpty)
            const EmptyState(text: 'اسحب للتحديث لتحميل المدن المتاحة من الخادم.')
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: state.cities
                  .take(10)
                  .map(
                    (c) => Chip(
                      avatar: const Icon(Icons.location_on_outlined, size: 18),
                      label: Text(c.name),
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 26),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1526),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AvailableTripsHeader(
                  count: (state.trips.isNotEmpty ? state.trips : state.upcomingTrips).length,
                ),
                const SizedBox(height: 14),
                if (state.loading && state.upcomingTrips.isEmpty && state.trips.isEmpty)
                  const LoadingCard()
                else if (state.trips.isEmpty && state.upcomingTrips.isEmpty)
                  const EmptyState(text: 'لا توجد رحلات قادمة متاحة حاليًا، يمكنك البحث عن رحلة مناسبة.')
                else
                  ...(state.trips.isNotEmpty ? state.trips : state.upcomingTrips).take(10).map(
                        (t) => TripCard(
                          t,
                          apiBaseUrl: state.api.baseUrl,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => SeatPage(state, t)),
                          ),
                        ),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context) => Card(
        color: Theme.of(context).colorScheme.primary,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'رحلتك تبدأ من هنا',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                'اعثر على رحلتك القادمة واحجز مقعدك مباشرة.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: onGoToSearch ??
                        () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => Scaffold(
                                  appBar: AppBar(title: const Text('البحث')),
                                  body: SearchPage(state),
                                ),
                              ),
                            ),
                    icon: const Icon(Icons.search),
                    label: const Text('البحث عن الرحلات'),
                  ),
                  if (state.user == null)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => LoginPage(state)),
                      ),
                      icon: const Icon(Icons.login),
                      label: const Text('تسجيل الدخول'),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
}

class SearchPage extends StatefulWidget {
  const SearchPage(this.state, {super.key});
  final AppState state;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  City? from;
  City? to;
  DateTime date = DateTime.now();
  int passengers = 1;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final cities = widget.state.cities;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'ابحث عن رحلة',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text('اختر الدولة والمدينتين وسنبحث في الرحلات المتاحة فعليًا.'),
            const SizedBox(height: 18),
            if (widget.state.countries.isNotEmpty) ...[
              DropdownButtonFormField<Country>(
                value: widget.state.countries.contains(widget.state.selectedCountry)
                    ? widget.state.selectedCountry
                    : null,
                decoration: const InputDecoration(
                  labelText: 'الدولة',
                  prefixIcon: Icon(Icons.public),
                ),
                items: widget.state.countries
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                    .toList(),
                onChanged: (country) async {
                  if (country == null) return;
                  setState(() {
                    from = null;
                    to = null;
                  });
                  await widget.state.loadCountriesAndCities(country: country);
                },
              ),
              const SizedBox(height: 12),
            ],
            _city(context, 'مدينة الانطلاق', from, cities, (v) => setState(() => from = v)),
            const SizedBox(height: 12),
            _city(context, 'مدينة الوصول', to, cities, (v) => setState(() => to = v)),
            const SizedBox(height: 12),
            ListTile(
              tileColor: Theme.of(context).colorScheme.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              leading: const Icon(Icons.calendar_month),
              title: const Text('تاريخ الرحلة'),
              subtitle: Text(formatApiDate(date)),
              trailing: const Icon(Icons.chevron_left),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  initialDate: date,
                  locale: const Locale('ar'),
                );
                if (d != null) setState(() => date = d);
              },
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.people_outline),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('عدد المسافرين')),
                    IconButton(
                      onPressed: passengers > 1
                          ? () => setState(() => passengers--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '$passengers',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    IconButton(
                      onPressed: passengers < 6
                          ? () => setState(() => passengers++)
                          : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: widget.state.loading ||
                      from == null ||
                      to == null ||
                      from!.id == to!.id
                  ? null
                  : () async {
                      await widget.state.search(
                        from!.id,
                        to!.id,
                        formatApiDate(date),
                        passengers: passengers,
                      );
                      if (context.mounted && widget.state.error == null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ResultsPage(
                              widget.state,
                              passengersCount: passengers,
                            ),
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.search),
              label: Text(widget.state.loading ? 'جارٍ البحث...' : 'البحث عن الرحلات'),
            ),
            if (widget.state.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  widget.state.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _city(
    BuildContext context,
    String label,
    City? value,
    List<City> cities,
    ValueChanged<City?> onChanged,
  ) =>
      ListTile(
        tileColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: const Icon(Icons.location_on_outlined),
        title: Text(label),
        subtitle: Text(value?.name ?? (cities.isEmpty ? 'اضغط لتحديث المدن' : 'اختر المدينة')),
        trailing: const Icon(Icons.expand_more),
        onTap: () async {
          if (cities.isEmpty) {
            await widget.state.loadCountriesAndCities();
          }
          if (!context.mounted) return;
          final v = await showModalBottomSheet<City>(
            context: context,
            isScrollControlled: true,
            builder: (_) => CitySheet(widget.state.cities),
          );
          if (v != null) onChanged(v);
        },
      );
}

class CitySheet extends StatelessWidget {
  const CitySheet(this.cities, {super.key});
  final List<City> cities;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: cities.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: EmptyState(text: 'لا توجد مدن متاحة حاليًا من الخادم.'),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'اختر المدينة',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...cities.map(
                    (x) => ListTile(
                      title: Text(x.name),
                      leading: const Icon(Icons.location_city),
                      onTap: () => Navigator.pop(context, x),
                    ),
                  ),
                ],
              ),
      );
}

class ResultsPage extends StatelessWidget {
  const ResultsPage(
    this.state, {
    super.key,
    this.passengersCount = 1,
  });

  final AppState state;
  final int passengersCount;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0E1526),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0E1526),
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text('الرحلات المتاحة'),
        ),
        body: state.loading
            ? const LoadingCard()
            : state.trips.isEmpty
                ? const EmptyState(text: 'لا توجد رحلات متاحة في هذا التاريخ.')
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      AvailableTripsHeader(count: state.trips.length),
                      const SizedBox(height: 14),
                      ...state.trips.map(
                        (t) => TripCard(
                          t,
                          apiBaseUrl: state.api.baseUrl,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SeatPage(
                                state,
                                t,
                                passengersCount: passengersCount,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
      );
}

class AvailableTripsHeader extends StatelessWidget {
  const AvailableTripsHeader({super.key, required this.count});
  final int count;

  String get _countLabel {
    if (count == 1) return 'رحلة واحدة قادمة';
    if (count == 2) return 'رحلتان قادمتان';
    if (count >= 3 && count <= 10) return '$count رحلات قادمة';
    return '$count رحلة قادمة';
  }

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color(0xFF0E84F5),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'الرحلات المتاحة',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1B273F),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: const Color(0xFF263450)),
            ),
            child: Text(
              _countLabel,
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
}

class TripCard extends StatefulWidget {
  const TripCard(
    this.trip, {
    super.key,
    required this.onTap,
    this.apiBaseUrl,
  });

  final Trip trip;
  final VoidCallback onTap;
  final String? apiBaseUrl;

  @override
  State<TripCard> createState() => _TripCardState();
}

class _TripCardState extends State<TripCard> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final photos = trip.galleryUrls(apiBaseUrl: widget.apiBaseUrl);
    final logoUrl = trip.logoUrl(apiBaseUrl: widget.apiBaseUrl);
    final totalSeats = trip.totalSeats > 0 ? trip.totalSeats : 1;
    final ratio = (trip.availableSeats / totalSeats).clamp(0.0, 1.0);
    final dotCount = photos.length > 1 ? photos.length : 2;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF131B2E),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF263450)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Media Carousel + Overlaid Amber Badges + Arrow Buttons + Dots
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 170,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (photos.isNotEmpty)
                        PageView.builder(
                          controller: _pageController,
                          itemCount: photos.length,
                          onPageChanged: (i) => setState(() => _pageIndex = i),
                          itemBuilder: (_, i) => Image.network(
                            photos[i],
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _fallbackBusBanner(),
                          ),
                        )
                      else
                        _fallbackBusBanner(),
                      IgnorePointer(
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x660B1120),
                                Colors.transparent,
                                Color(0x880B1120),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        right: 10,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _amberBadge(Icons.alt_route, trip.routeTypeLabel),
                            _amberBadge(Icons.star, trip.ratingLabel),
                          ],
                        ),
                      ),
                      if (photos.length > 1) ...[
                        Positioned(
                          right: 8,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: _carouselButton(
                              Icons.chevron_right,
                              () {
                                final prev = _pageIndex > 0 ? _pageIndex - 1 : photos.length - 1;
                                _pageController.animateToPage(
                                  prev,
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOut,
                                );
                              },
                            ),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: _carouselButton(
                              Icons.chevron_left,
                              () {
                                final next = (_pageIndex + 1) % photos.length;
                                _pageController.animateToPage(
                                  next,
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOut,
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                      Positioned(
                        left: 12,
                        bottom: 10,
                        child: Row(
                          children: List.generate(dotCount, (i) {
                            final active = photos.length <= 1 ? i == 0 : i == _pageIndex;
                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 2.5),
                              width: active ? 7 : 6,
                              height: active ? 7 : 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? Colors.white
                                    : Colors.white.withOpacity(0.4),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Company Logo + Name + Gold Bus Type Pill + Trip Number
                  Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF1CB4F2),
                            width: 2,
                          ),
                        ),
                        child: ClipOval(
                          child: logoUrl != null
                              ? Image.network(
                                  logoUrl,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.directions_bus,
                                    color: Color(0xFF131B2E),
                                  ),
                                )
                              : const Icon(
                                  Icons.directions_bus,
                                  color: Color(0xFF131B2E),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.company,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                if (trip.busType.trim().isNotEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFFDBA026), Color(0xFFB57C12)],
                                      ),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      trip.busType,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                if (trip.tripNumber.trim().isNotEmpty)
                                  Text(
                                    trip.tripNumber,
                                    style: const TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Date Container
                  if (trip.formattedDateAr.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF182238),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF263450)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_month,
                            color: Color(0xFF1CB4F2),
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            trip.formattedDateAr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 14),

                  // Route Timeline Row
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.origin,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              trip.rightTimeTitle,
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              trip.rightTimeValue,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 104,
                        child: Column(
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  height: 1.5,
                                  color: const Color(0xFF263450),
                                ),
                                const Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: Icon(
                                    Icons.arrow_forward,
                                    size: 14,
                                    color: Color(0xFF1CB4F2),
                                  ),
                                ),
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF0E84F5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.directions_bus,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              trip.waitDurationTitle,
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              trip.waitDurationValue,
                              style: const TextStyle(
                                color: Color(0xFF1CB4F2),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              trip.destination,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              trip.leftTimeTitle,
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              trip.leftTimeValue,
                              style: const TextStyle(
                                color: Color(0xFF1CB4F2),
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Seats Availability + Emerald Progress Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.grid_view_rounded,
                            color: Color(0xFF94A3B8),
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'المقاعد المتاحة',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${trip.availableSeats} مقعدًا متاحًا من $totalSeats',
                        style: const TextStyle(
                          color: Color(0xFF22C55E),
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 5,
                      backgroundColor: const Color(0xFF1F2D47),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF22C55E)),
                    ),
                  ),

                  const SizedBox(height: 14),
                  const Divider(color: Color(0xFF263450), height: 1),
                  const SizedBox(height: 14),

                  // Bottom Price + Book Now CTA
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'السعر للفرد',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            trip.price,
                            style: const TextStyle(
                              color: Color(0xFF1CB4F2),
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      FilledButton(
                        onPressed: widget.onTap,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0E84F5),
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'احجز الآن',
                              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward, size: 18),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackBusBanner() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          ),
        ),
        child: const Center(
          child: Icon(Icons.directions_bus_filled, size: 54, color: Color(0xFF38BDF8)),
        ),
      );

  Widget _amberBadge(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xCC2B2412),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: const Color(0xFF8C6E23)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: const Color(0xFFF3C649), size: 14),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFF3C649),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );

  Widget _carouselButton(IconData icon, VoidCallback onPressed) => Material(
        color: const Color(0x990B1120),
        shape: const CircleBorder(
          side: BorderSide(color: Color(0x33FFFFFF)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      );
}

class TripDetailsPage extends StatefulWidget {
  const TripDetailsPage(
    this.state,
    this.trip, {
    super.key,
    this.passengersCount = 1,
  });

  final AppState state;
  final Trip trip;
  final int passengersCount;

  @override
  State<TripDetailsPage> createState() => _TripDetailsPageState();
}

class _TripDetailsPageState extends State<TripDetailsPage> {
  late Trip _trip;
  String? _selectedSegmentId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _trip = widget.trip;
    _selectedSegmentId = widget.trip.defaultSegmentId;
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detailed = await widget.state.fetchTripDetail(widget.trip.id);
      if (!mounted) return;
      setState(() {
        _trip = detailed;
        _selectedSegmentId = detailed.defaultSegmentId ?? _selectedSegmentId;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final segments = _trip.segments;
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الرحلة')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            _trip.company,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (_loading) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  _line(context, 'الانطلاق', _trip.origin),
                  _line(context, 'الوصول', _trip.destination),
                  _line(context, 'المغادرة', '${_trip.data['departure_at'] ?? '--'}'),
                  _line(context, 'الوصول', '${_trip.data['arrival_at'] ?? '--'}'),
                  _line(context, 'الباص', '${_trip.data['bus_name'] ?? _trip.data['bus_type'] ?? '--'}'),
                  _line(context, 'السعر', _trip.price),
                  if (_selectedSegmentId != null)
                    _line(context, 'المقطع', _selectedSegmentId!),
                ],
              ),
            ),
          ),
          if (segments.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'اختر المقطع',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...segments.map(
              (seg) => RadioListTile<String>(
                value: seg.id,
                groupValue: _selectedSegmentId,
                onChanged: (v) => setState(() => _selectedSegmentId = v),
                title: Text(seg.label),
                subtitle: seg.price.isNotEmpty ? Text('السعر: ${seg.price}') : null,
              ),
            ),
          ],
          if (_trip.stops.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'محطات التوقف',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ..._trip.stops.map(
              (s) => ListTile(
                leading: const Icon(Icons.radio_button_checked),
                title: Text('${s['city_name'] ?? s['name_ar'] ?? ''}'),
                subtitle: Text('${s['station_name'] ?? ''}'),
              ),
            ),
          ],
          if (_trip.amenities.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'المزايا',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _trip.amenities.map((a) => Chip(label: Text(a))).toList(),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _selectedSegmentId == null || _selectedSegmentId!.isEmpty
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SeatPage(
                          widget.state,
                          _trip,
                          segmentId: _selectedSegmentId!,
                          passengersCount: widget.passengersCount,
                        ),
                      ),
                    ),
            icon: const Icon(Icons.event_seat),
            label: const Text('اختيار المقعد'),
          ),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Text(label, style: const TextStyle(color: Colors.grey)),
            const Spacer(),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.left,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
}

class SeatPage extends StatefulWidget {
  const SeatPage(
    this.state,
    this.trip, {
    super.key,
    this.segmentId,
    this.passengersCount = 1,
  });

  final AppState state;
  final Trip trip;
  final String? segmentId;
  final int passengersCount;

  @override
  State<SeatPage> createState() => _SeatPageState();
}

class _SeatPageState extends State<SeatPage> {
  static const List<Map<String, String>> _dialCodes = [
    {'flag': '🇾🇪', 'code': '+967', 'name': 'اليمن'},
    {'flag': '🇸🇦', 'code': '+966', 'name': 'السعودية'},
    {'flag': '🇦🇪', 'code': '+971', 'name': 'الإمارات'},
    {'flag': '🇰🇼', 'code': '+965', 'name': 'الكويت'},
    {'flag': '🇶🇦', 'code': '+974', 'name': 'قطر'},
    {'flag': '🇴🇲', 'code': '+968', 'name': 'عُمان'},
    {'flag': '🇧🇭', 'code': '+973', 'name': 'البحرين'},
    {'flag': '🇯🇴', 'code': '+962', 'name': 'الأردن'},
    {'flag': '🇪🇬', 'code': '+20', 'name': 'مصر'},
  ];

  final _formKey = GlobalKey<FormState>();
  final _transferRef = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _passengerSectionKey = GlobalKey();

  SeatMapData? seatMapData;
  List<SeatItem> seats = [];
  final List<String> selected = [];
  final Map<String, _PassengerControllers> _passengerMap = {};
  int _activePassengerIdx = 0;

  PaymentMethodOption? _selectedMethod;
  BankAccountOption? _selectedBank;
  bool loading = true;
  bool _submitting = false;
  String? error;
  String? _submitError;
  String? _segmentId;

  @override
  void initState() {
    super.initState();
    _segmentId = (widget.segmentId?.trim().isNotEmpty == true)
        ? widget.segmentId!.trim()
        : widget.trip.defaultSegmentId;
    if (widget.state.paymentOptions.isEmpty) {
      widget.state.loadPaymentOptions().then((_) {
        if (!mounted) return;
        setState(_initPaymentDefaults);
      });
    } else {
      _initPaymentDefaults();
    }
    _load();
  }

  void _initPaymentDefaults() {
    if (_selectedMethod == null && widget.state.paymentOptions.isNotEmpty) {
      _selectedMethod = widget.state.paymentOptions.first;
      if (_selectedMethod!.bankAccounts.isNotEmpty) {
        _selectedBank = _selectedMethod!.bankAccounts.first;
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _transferRef.dispose();
    for (final ctrl in _passengerMap.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _syncPassengerControllers() {
    final removedKeys = _passengerMap.keys.where((k) => !selected.contains(k)).toList();
    for (final k in removedKeys) {
      _passengerMap.remove(k)?.dispose();
    }
    for (var i = 0; i < selected.length; i++) {
      final key = selected[i];
      _passengerMap.putIfAbsent(
        key,
        () => _PassengerControllers(
          seatId: key,
          user: i == 0 ? widget.state.user : null,
        ),
      );
    }
    if (_activePassengerIdx >= selected.length) {
      _activePassengerIdx = selected.isEmpty ? 0 : selected.length - 1;
    }
  }

  String _displaySeatForKey(String key) {
    for (final s in seats) {
      if (s.bookingKey == key) return s.displayNumber;
    }
    return key;
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      var seg = _segmentId;
      if (seg == null || seg.isEmpty) {
        final detailed = await widget.state.fetchTripDetail(widget.trip.id);
        seg = detailed.defaultSegmentId;
        _segmentId = seg;
      }
      if (seg == null || seg.isEmpty) {
        if (!mounted) return;
        setState(() {
          loading = false;
          error = 'معرّف المقطع (segment_id) غير متوفر لهذه الرحلة.';
        });
        return;
      }

      final fetched = await widget.state.fetchTripSeats(
        widget.trip.id,
        segmentId: seg,
      );
      if (!mounted) return;
      setState(() {
        seatMapData = fetched;
        seats = fetched.seats;
        selected.removeWhere(
          (key) => !seats.any((s) => s.bookingKey == key && s.isAvailable),
        );
        _syncPassengerControllers();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  void _scrollToPassengerForm() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _passengerSectionKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          alignment: 0.05,
        );
      }
    });
  }

  void _toggleSeat(SeatItem seat) {
    if (!seat.isAvailable) return;
    final key = seat.bookingKey;
    final prevLen = selected.length;
    setState(() {
      if (selected.contains(key)) {
        selected.remove(key);
      } else {
        if (selected.length >= 8) {
          selected.removeAt(0);
        }
        selected.add(key);
      }
      _syncPassengerControllers();
      _submitError = null;
    });
    final target = widget.passengersCount > 0 ? widget.passengersCount : 1;
    if (selected.length > prevLen && (selected.length >= target || prevLen == 0)) {
      _scrollToPassengerForm();
    }
  }

  Future<void> _pickDate(TextEditingController controller, DateTime initial) async {
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      initialDate: initial,
      locale: const Locale('ar'),
    );
    if (d != null) {
      controller.text = formatApiDate(d);
      setState(() {});
    }
  }

  Future<void> _submitBooking() async {
    if (_submitting || selected.isEmpty || _segmentId == null) return;

    // Validate all passengers, jumping to any invalid tab
    for (var i = 0; i < selected.length; i++) {
      final p = _passengerMap[selected[i]];
      if (p == null || !p.isValid) {
        setState(() {
          _activePassengerIdx = i;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _formKey.currentState?.validate();
        });
        return;
      }
    }
    if (!_formKey.currentState!.validate()) return;

    if (widget.state.user == null) {
      final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => LoginPage(widget.state)),
      );
      if (ok != true || widget.state.user == null) return;
    }

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      final passengersPayload = [
        for (final key in selected) _passengerMap[key]!.toJson(),
      ];
      final booking = await widget.state.createBooking(
        tripId: widget.trip.id,
        segmentId: _segmentId!,
        seats: List<String>.from(selected),
        passengers: passengersPayload,
        paymentChannel: _selectedMethod?.code,
        bankAccountId: _selectedBank?.id,
        transferReference: _transferRef.text,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => SuccessPage(booking)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = seatMapData?.coachRows() ?? const <List<SeatItem?>>[];

    return Scaffold(
      backgroundColor: const Color(0xFF0E1526),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1526),
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 44,
        actions: [
          IconButton(
            tooltip: 'تحديث المقاعد',
            onPressed: loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const LoadingCard()
          : error != null
              ? ErrorState(message: error, onRetry: _load)
              : seats.isEmpty
                  ? const EmptyState(text: 'لا توجد مقاعد مسجلة لهذا المقطع.')
                  : ListView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                      children: [
                        const Text(
                          'مخطط الرحلة',
                          style: TextStyle(
                            color: Color(0xFFDBA026),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'اختر المكان المناسب لك',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Selected seats status card
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10192D),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF263450)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.check_circle_outline, color: Color(0xFFDBA026), size: 16),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'المقاعد المختارة',
                                    style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      selected.isEmpty
                                          ? 'لم تختر بعد'
                                          : selected.map(_displaySeatForKey).join('، '),
                                      style: const TextStyle(
                                        color: Color(0xFF1CB4F2),
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.check_circle_outline, color: Color(0xFF94A3B8), size: 16),
                                  const SizedBox(width: 8),
                                  Text(
                                    selected.isEmpty
                                        ? 'اختر مقعدًا من المخطط'
                                        : 'تم تحديد ${selected.length} مقعد',
                                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Bus Chassis Container (centered compact coach silhouette, LTR internally)
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 304),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E2534),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(color: const Color(0xFF2E3950), width: 1.2),
                              ),
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          if (seatMapData?.driverOnLeft ?? true) ...[
                                            CustomPaint(
                                              size: const Size(22, 22),
                                              painter: _SteeringWheelPainter(const Color(0xFF94A3B8)),
                                            ),
                                            if (seatMapData != null)
                                              _layoutBadgePill(seatMapData!.describeLayout()),
                                          ] else ...[
                                            if (seatMapData != null)
                                              _layoutBadgePill(seatMapData!.describeLayout()),
                                            CustomPaint(
                                              size: const Size(22, 22),
                                              painter: _SteeringWheelPainter(const Color(0xFF94A3B8)),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    for (final rowSlots in rows)
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 5),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            for (var i = 0; i < rowSlots.length; i++) ...[
                                              if (i > 0) const SizedBox(width: 4),
                                              if (rowSlots[i] == null)
                                                SizedBox(
                                                  width: 44,
                                                  height: 48,
                                                  child: rowSlots.whereType<SeatItem>().isNotEmpty &&
                                                          i > 0 &&
                                                          i < rowSlots.length - 1
                                                      ? Center(
                                                          child: Container(
                                                            width: 2,
                                                            height: 24,
                                                            decoration: BoxDecoration(
                                                              color: const Color(0xFF2E3950),
                                                              borderRadius: BorderRadius.circular(999),
                                                            ),
                                                          ),
                                                        )
                                                      : null,
                                                )
                                              else
                                                _buildSeatCell(rowSlots[i]!),
                                            ],
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Legend (standard states + conditional VIP/Ladies/Accessible)
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _legendSwatch('متاح', const Color(0xFFEEF5FF), const Color(0xFF5A77A3)),
                            _legendSwatch('ذكر', const Color(0xFF1D8CF8), const Color(0xFF1565C0)),
                            _legendSwatch('أنثى', const Color(0xFFEC4899), const Color(0xFFBE185D)),
                            _legendSwatch('محجوز', const Color(0xFF94A3B8), const Color(0xFF64748B)),
                            _legendSwatch('غير متاح', const Color(0xFF334155), const Color(0xFF475569)),
                            _legendSwatch('اختيارك', const Color(0xFF22C55E), const Color(0xFF16A34A)),
                            if (seats.any((s) => s.seatType == 'vip' || s.seatType == 'premium'))
                              _legendSwatch('VIP', const Color(0xFFFBF0D9), const Color(0xFFB47418)),
                            if (seats.any((s) => s.seatType == 'female_only' || s.seatType == 'ladies' || s.seatType == 'female'))
                              _legendSwatch('سيدات', const Color(0xFFF8E3F0), const Color(0xFF9C3D7A)),
                            if (seats.any((s) => s.seatType == 'disabled' || s.seatType == 'accessible'))
                              _legendSwatch('أولوية/إتاحة', const Color(0xFFE0ECFF), const Color(0xFF2563EB)),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Passenger Details Dark Card
                        _buildPassengerSectionCard(),
                      ],
                    ),
    );
  }

  Widget _layoutBadgePill(String text) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF182238),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFF2E3950)),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );

  Widget _buildSeatCell(SeatItem seat) {
    if (seat.seatType == 'door') {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF182238),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.sensor_door, color: Color(0xFF1CB4F2), size: 20),
      );
    }
    if (seat.seatType == 'driver') {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF182238),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: CustomPaint(
            size: const Size(22, 22),
            painter: _SteeringWheelPainter(const Color(0xFF94A3B8)),
          ),
        ),
      );
    }
    final isSelected = selected.contains(seat.bookingKey);
    Color fill;
    Color border;
    Color text;
    if (isSelected) {
      fill = const Color(0xFF22C55E);
      border = const Color(0xFF16A34A);
      text = Colors.white;
    } else if (seat.isAvailable && (seat.seatType == 'vip' || seat.seatType == 'premium')) {
      fill = const Color(0xFFFBF0D9);
      border = const Color(0xFFB47418);
      text = const Color(0xFF131B2E);
    } else if (seat.isAvailable && (seat.seatType == 'female_only' || seat.seatType == 'ladies' || seat.seatType == 'female')) {
      fill = const Color(0xFFF8E3F0);
      border = const Color(0xFF9C3D7A);
      text = const Color(0xFF131B2E);
    } else if (seat.isAvailable && (seat.seatType == 'disabled' || seat.seatType == 'accessible')) {
      fill = const Color(0xFFE0ECFF);
      border = const Color(0xFF2563EB);
      text = const Color(0xFF131B2E);
    } else if (seat.isAvailable) {
      fill = const Color(0xFFEEF5FF);
      border = const Color(0xFF5A77A3);
      text = const Color(0xFF131B2E);
    } else if (seat.isBooked && seat.normalizedGender == 'male') {
      fill = const Color(0xFF1D8CF8);
      border = const Color(0xFF1565C0);
      text = Colors.white;
    } else if (seat.isBooked && seat.normalizedGender == 'female') {
      fill = const Color(0xFFEC4899);
      border = const Color(0xFFBE185D);
      text = Colors.white;
    } else if (seat.isBooked) {
      fill = const Color(0xFF94A3B8);
      border = const Color(0xFF64748B);
      text = const Color(0xFF0F172A);
    } else {
      fill = const Color(0xFF334155);
      border = const Color(0xFF475569);
      text = const Color(0xFF94A3B8);
    }

    return InkWell(
      onTap: seat.isAvailable ? () => _toggleSeat(seat) : null,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(38, 39),
              painter: _SeatArmchairPainter(fill: fill, border: border),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                seat.displayNumber,
                style: TextStyle(
                  color: text,
                  fontSize: seat.displayNumber.length > 3 ? 10 : 11.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendSwatch(String label, Color fill, Color border) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2534),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(2.5),
                border: Border.all(color: border, width: 1),
              ),
            ),
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );

  Widget _buildPassengerSectionCard() {
    final activeCtrl = selected.isNotEmpty
        ? _passengerMap[selected[_activePassengerIdx.clamp(0, selected.length - 1)]]
        : null;

    return Container(
      key: _passengerSectionKey,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF131B2E),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF263450)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.person_outline, color: Color(0xFFDBA026), size: 18),
                    SizedBox(width: 8),
                    Text(
                      'بيانات المسافرين',
                      style: TextStyle(
                        color: Color(0xFFDBA026),
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (selected.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      _scrollController.animateTo(
                        0,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                      );
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: const Color(0xFF182238),
                      shape: const StadiumBorder(
                        side: BorderSide(color: Color(0xFF2A3955)),
                      ),
                    ),
                    child: const Text(
                      'تغيير المقاعد',
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                    ),
                  ),
              ],
            ),
            if (selected.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'ابدأ باختيار مقعدك',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              )
            else ...[
              const SizedBox(height: 14),
              const Divider(color: Color(0xFF263450), height: 1),
              const SizedBox(height: 14),
              if (selected.length > 1) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < selected.length; i++)
                      ChoiceChip(
                        label: Text('مسافر ${i + 1} (مقعد ${_displaySeatForKey(selected[i])})'),
                        selected: i == _activePassengerIdx,
                        selectedColor: const Color(0xFF0E84F5),
                        backgroundColor: const Color(0xFF182238),
                        labelStyle: const TextStyle(color: Colors.white, fontSize: 12.5),
                        side: BorderSide(
                          color: i == _activePassengerIdx
                              ? const Color(0xFF0E84F5)
                              : const Color(0xFF2A3955),
                        ),
                        onSelected: (_) => setState(() => _activePassengerIdx = i),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              if (activeCtrl != null) ...[
                _darkFieldLabel('الاسم الكامل'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: activeCtrl.fullName,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: _darkInputDecoration('اكتب الاسم الكامل للمسافر'),
                  validator: (v) =>
                      (v == null || v.trim().length < 3) ? 'الاسم الكامل مطلوب' : null,
                ),
                const SizedBox(height: 14),

                _darkFieldLabel('الجنس'),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: activeCtrl.gender.isEmpty ? null : activeCtrl.gender,
                  dropdownColor: const Color(0xFF182238),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF94A3B8)),
                  decoration: _darkInputDecoration('اختر الجنس'),
                  hint: const Text(
                    'اختر الجنس',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'male', child: Text('ذكر')),
                    DropdownMenuItem(value: 'female', child: Text('أنثى')),
                  ],
                  onChanged: (v) => setState(() => activeCtrl.gender = v ?? ''),
                  validator: (v) => (v == null || v.isEmpty) ? 'يرجى اختيار الجنس' : null,
                ),
                const SizedBox(height: 14),

                _darkFieldLabel('مكان الميلاد'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: activeCtrl.birthPlace,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: _darkInputDecoration('المدينة'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'مكان الميلاد مطلوب' : null,
                ),
                const SizedBox(height: 14),

                _darkFieldLabel('تاريخ الميلاد'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: activeCtrl.birthDate,
                  readOnly: true,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  onTap: () => _pickDate(activeCtrl.birthDate, DateTime(1995, 1, 1)),
                  decoration: _darkInputDecoration('').copyWith(
                    suffixIcon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF94A3B8)),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'تاريخ الميلاد مطلوب' : null,
                ),
                const SizedBox(height: 14),

                _darkFieldLabel('رقم الجواز'),
                const SizedBox(height: 6),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextFormField(
                    controller: activeCtrl.passportNumber,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: _darkInputDecoration(''),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'رقم الجواز مطلوب' : null,
                  ),
                ),
                const SizedBox(height: 14),

                _darkFieldLabel('مكان إصدار الجواز'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: activeCtrl.passportIssuePlace,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: _darkInputDecoration(''),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'مكان إصدار الجواز مطلوب' : null,
                ),
                const SizedBox(height: 14),

                _darkFieldLabel('تاريخ إصدار الجواز'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: activeCtrl.passportIssueDate,
                  readOnly: true,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  onTap: () => _pickDate(activeCtrl.passportIssueDate, DateTime(2022, 1, 1)),
                  decoration: _darkInputDecoration('').copyWith(
                    suffixIcon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF94A3B8)),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'تاريخ إصدار الجواز مطلوب' : null,
                ),
                const SizedBox(height: 14),

                _darkFieldLabel('رقم الهاتف'),
                const SizedBox(height: 6),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 124,
                        child: DropdownButtonFormField<String>(
                          value: _dialCodes.any((e) => e['code'] == activeCtrl.phoneCountryCode.text.trim())
                              ? activeCtrl.phoneCountryCode.text.trim()
                              : '+967',
                          dropdownColor: const Color(0xFF182238),
                          style: const TextStyle(color: Colors.white, fontSize: 13.5),
                          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF94A3B8), size: 18),
                          decoration: _darkInputDecoration('').copyWith(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                          ),
                          items: _dialCodes
                              .map(
                                (d) => DropdownMenuItem(
                                  value: d['code'],
                                  child: Text('${d['flag']} \u200E${d['code']}'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => activeCtrl.phoneCountryCode.text = val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: activeCtrl.phone,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          decoration: _darkInputDecoration('7xxxxxxxx'),
                          validator: (v) =>
                              (v == null || v.trim().length < 7) ? 'رقم الهاتف مطلوب' : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (widget.state.paymentOptions.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Divider(color: Color(0xFF263450), height: 1),
                const SizedBox(height: 14),
                const Text(
                  'طريقة الدفع',
                  style: TextStyle(
                    color: Color(0xFFDBA026),
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.state.paymentOptions.map((m) {
                    final isSelected = _selectedMethod?.code == m.code;
                    return ChoiceChip(
                      label: Text(m.name),
                      selected: isSelected,
                      selectedColor: const Color(0xFF0E84F5),
                      backgroundColor: const Color(0xFF182238),
                      labelStyle: const TextStyle(color: Colors.white, fontSize: 12.5),
                      side: BorderSide(
                        color: isSelected ? const Color(0xFF1CB4F2) : const Color(0xFF2A3955),
                      ),
                      onSelected: (_) => setState(() {
                        _selectedMethod = m;
                        _selectedBank = m.bankAccounts.isNotEmpty ? m.bankAccounts.first : null;
                      }),
                    );
                  }).toList(),
                ),
                if (_selectedMethod != null && _selectedMethod!.bankAccounts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<BankAccountOption>(
                    value: _selectedMethod!.bankAccounts.contains(_selectedBank)
                        ? _selectedBank
                        : null,
                    dropdownColor: const Color(0xFF182238),
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                    icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF94A3B8)),
                    decoration: _darkInputDecoration('الحساب البنكي'),
                    items: _selectedMethod!.bankAccounts
                        .map(
                          (b) => DropdownMenuItem(
                            value: b,
                            child: Text('${b.bankName} - ${b.accountNumber}'),
                          ),
                        )
                        .toList(),
                    onChanged: (b) => setState(() => _selectedBank = b),
                  ),
                ],
                if (_selectedMethod?.requiresReference == true) ...[
                  const SizedBox(height: 10),
                  _darkFieldLabel('رقم مرجع التحويل'),
                  const SizedBox(height: 6),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: TextFormField(
                      controller: _transferRef,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: _darkInputDecoration('REF-10023'),
                    ),
                  ),
                ],
              ],

              if (_submitError != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3E1818),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFEF4444)),
                  ),
                  child: Text(
                    _submitError!,
                    style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 13),
                  ),
                ),
              ],

              const SizedBox(height: 18),
              FilledButton(
                onPressed: _submitting ? null : _submitBooking,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0E84F5),
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'إرسال طلب الحجز',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(width: 10),
                          Icon(Icons.send, size: 18),
                        ],
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _darkFieldLabel(String label) => Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const TextSpan(
              text: ' *',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );

  InputDecoration _darkInputDecoration(String hint) => InputDecoration(
        hintText: hint.isEmpty ? null : hint,
        hintStyle: TextStyle(color: const Color(0xFF94A3B8).withOpacity(0.65), fontSize: 13.5),
        filled: true,
        fillColor: const Color(0xFF182238),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2A3955)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF1CB4F2), width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFEF4444)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.4),
        ),
      );
}

class _SteeringWheelPainter extends CustomPainter {
  _SteeringWheelPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.14;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final center = Offset(size.width / 2, size.height / 2);
    final r = (size.shortestSide - stroke) / 2;
    canvas.drawCircle(center, r, paint);
    canvas.drawLine(
      Offset(center.dx - r * 0.85, center.dy - r * 0.1),
      Offset(center.dx + r * 0.85, center.dy - r * 0.1),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - r * 0.1),
      Offset(center.dx, center.dy + r * 0.88),
      paint,
    );
    canvas.drawCircle(
      center,
      stroke * 0.85,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _SteeringWheelPainter oldDelegate) => oldDelegate.color != color;
}

class _SeatArmchairPainter extends CustomPainter {
  _SeatArmchairPainter({required this.fill, required this.border});
  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()..color = fill;
    final borderPaint = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final w = size.width;
    final h = size.height;
    final armW = w * 0.11;
    final bodyLeft = armW * 0.65;
    final bodyW = w - armW * 1.3;

    final bodyRect = RRect.fromLTRBR(bodyLeft, 2, bodyLeft + bodyW, h - 3, const Radius.circular(7));
    canvas.drawRRect(bodyRect, fillPaint);
    canvas.drawRRect(bodyRect, borderPaint);

    final leftArm = RRect.fromLTRBR(0, h * 0.24, armW * 1.15, h * 0.80, const Radius.circular(3));
    canvas.drawRRect(leftArm, fillPaint);
    canvas.drawRRect(leftArm, borderPaint);

    final rightArm = RRect.fromLTRBR(w - armW * 1.15, h * 0.24, w, h * 0.80, const Radius.circular(3));
    canvas.drawRRect(rightArm, fillPaint);
    canvas.drawRRect(rightArm, borderPaint);

    final backBand = RRect.fromLTRBR(bodyLeft + 2, h - 6, bodyLeft + bodyW - 2, h - 2.8, const Radius.circular(2));
    canvas.drawRRect(backBand, Paint()..color = border);
  }

  @override
  bool shouldRepaint(covariant _SeatArmchairPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.border != border;
}

class _PassengerControllers {
  _PassengerControllers({required this.seatId, AppUser? user})
      : fullName = TextEditingController(text: user?.name ?? ''),
        phoneCountryCode =
            TextEditingController(text: user?.phoneCountryCode.isNotEmpty == true ? user!.phoneCountryCode : '+967'),
        phone = TextEditingController(text: user?.phone ?? ''),
        passportNumber = TextEditingController(),
        birthDate = TextEditingController(),
        birthPlace = TextEditingController(),
        passportIssueDate = TextEditingController(),
        passportIssuePlace = TextEditingController();

  final String seatId;
  final TextEditingController fullName;
  final TextEditingController phoneCountryCode;
  final TextEditingController phone;
  final TextEditingController passportNumber;
  final TextEditingController birthDate;
  final TextEditingController birthPlace;
  final TextEditingController passportIssueDate;
  final TextEditingController passportIssuePlace;
  String gender = '';

  bool get isValid =>
      fullName.text.trim().length >= 3 &&
      (gender == 'male' || gender == 'female') &&
      birthPlace.text.trim().isNotEmpty &&
      birthDate.text.trim().isNotEmpty &&
      passportNumber.text.trim().isNotEmpty &&
      passportIssuePlace.text.trim().isNotEmpty &&
      passportIssueDate.text.trim().isNotEmpty &&
      phone.text.trim().length >= 7;

  Map<String, dynamic> toJson() => {
        'seat_id': seatId,
        'full_name_ar': fullName.text.trim(),
        'gender': gender.isEmpty ? 'male' : gender,
        'phone_country_code': phoneCountryCode.text.trim(),
        'phone': phone.text.trim(),
        'passport_number': passportNumber.text.trim(),
        'birth_date': birthDate.text.trim(),
        'birth_place': birthPlace.text.trim(),
        'passport_issue_date': passportIssueDate.text.trim(),
        'passport_issue_place': passportIssuePlace.text.trim(),
      };

  void dispose() {
    fullName.dispose();
    phoneCountryCode.dispose();
    phone.dispose();
    passportNumber.dispose();
    birthDate.dispose();
    birthPlace.dispose();
    passportIssueDate.dispose();
    passportIssuePlace.dispose();
  }
}

class PassengerPage extends StatefulWidget {
  const PassengerPage(
    this.state,
    this.trip, {
    super.key,
    required this.segmentId,
    required this.seats,
  });

  final AppState state;
  final Trip trip;
  final String segmentId;
  final List<String> seats;

  @override
  State<PassengerPage> createState() => _PassengerPageState();
}

class _PassengerPageState extends State<PassengerPage> {
  final _formKey = GlobalKey<FormState>();
  final _transferRef = TextEditingController();
  late final List<_PassengerControllers> _passengers;
  PaymentMethodOption? _selectedMethod;
  BankAccountOption? _selectedBank;
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _passengers = [
      for (var i = 0; i < widget.seats.length; i++)
        _PassengerControllers(
          seatId: widget.seats[i],
          user: i == 0 ? widget.state.user : null,
        ),
    ];
    if (widget.state.paymentOptions.isEmpty) {
      widget.state.loadPaymentOptions().then((_) {
        if (!mounted) return;
        setState(() => _initPaymentDefaults());
      });
    } else {
      _initPaymentDefaults();
    }
  }

  void _initPaymentDefaults() {
    if (_selectedMethod == null && widget.state.paymentOptions.isNotEmpty) {
      _selectedMethod = widget.state.paymentOptions.first;
      if (_selectedMethod!.bankAccounts.isNotEmpty) {
        _selectedBank = _selectedMethod!.bankAccounts.first;
      }
    }
  }

  @override
  void dispose() {
    _transferRef.dispose();
    for (final p in _passengers) {
      p.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller, DateTime initial) async {
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      initialDate: initial,
      locale: const Locale('ar'),
    );
    if (d != null) {
      controller.text = formatApiDate(d);
    }
  }

  Future<void> _confirm() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    if (widget.state.user == null) {
      final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => LoginPage(widget.state)),
      );
      if (ok != true || widget.state.user == null) return;
    }

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      final booking = await widget.state.createBooking(
        tripId: widget.trip.id,
        segmentId: widget.segmentId,
        seats: widget.seats,
        passengers: _passengers.map((p) => p.toJson()).toList(),
        paymentChannel: _selectedMethod?.code,
        bankAccountId: _selectedBank?.id,
        transferReference: _transferRef.text,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => SuccessPage(booking)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = e.toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('بيانات المسافر والدفع')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'أدخل بيانات المسافرين',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text('المقاعد المختارة: ${widget.seats.join("، ")} | المقطع: ${widget.segmentId}'),
            const SizedBox(height: 16),
            if (_submitError != null) ...[
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    _submitError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            for (final p in _passengers) ...[
              Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'بيانات المقعد ${p.seatId}',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: p.fullName,
                        decoration: const InputDecoration(labelText: 'الاسم الكامل بالعربية'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'الاسم مطلوب' : null,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: p.gender.isEmpty ? null : p.gender,
                        decoration: const InputDecoration(labelText: 'الجنس'),
                        items: const [
                          DropdownMenuItem(value: 'male', child: Text('ذكر')),
                          DropdownMenuItem(value: 'female', child: Text('أنثى')),
                        ],
                        onChanged: (v) => setState(() => p.gender = v ?? 'male'),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          SizedBox(
                            width: 105,
                            child: TextFormField(
                              controller: p.phoneCountryCode,
                              textDirection: TextDirection.ltr,
                              decoration: const InputDecoration(labelText: 'الرمز'),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: p.phone,
                              keyboardType: TextInputType.phone,
                              textDirection: TextDirection.ltr,
                              decoration: const InputDecoration(labelText: 'رقم الهاتف'),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'رقم الهاتف مطلوب' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: p.passportNumber,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(labelText: 'رقم الجواز أو الهوية'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'رقم الجواز مطلوب' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: p.birthDate,
                        readOnly: true,
                        textDirection: TextDirection.ltr,
                        onTap: () => _pickDate(p.birthDate, DateTime(1995, 1, 1)),
                        decoration: const InputDecoration(
                          labelText: 'تاريخ الميلاد (YYYY-MM-DD)',
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'تاريخ الميلاد مطلوب' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: p.birthPlace,
                        decoration: const InputDecoration(labelText: 'مكان الميلاد'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'مكان الميلاد مطلوب' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: p.passportIssueDate,
                        readOnly: true,
                        textDirection: TextDirection.ltr,
                        onTap: () => _pickDate(p.passportIssueDate, DateTime(2022, 1, 1)),
                        decoration: const InputDecoration(
                          labelText: 'تاريخ إصدار الجواز (YYYY-MM-DD)',
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'تاريخ الإصدار مطلوب' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: p.passportIssuePlace,
                        decoration: const InputDecoration(labelText: 'مكان إصدار الجواز'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'مكان الإصدار مطلوب' : null,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (widget.state.paymentOptions.isNotEmpty) ...[
              const Text(
                'خيارات الدفع',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...widget.state.paymentOptions.map(
                (m) => RadioListTile<PaymentMethodOption>(
                  value: m,
                  groupValue: _selectedMethod,
                  onChanged: (val) => setState(() {
                    _selectedMethod = val;
                    _selectedBank = val?.bankAccounts.isNotEmpty == true
                        ? val!.bankAccounts.first
                        : null;
                  }),
                  title: Text(m.name),
                  subtitle: m.description.isNotEmpty ? Text(m.description) : null,
                ),
              ),
              if (_selectedMethod != null && _selectedMethod!.bankAccounts.isNotEmpty) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<BankAccountOption>(
                  value: _selectedMethod!.bankAccounts.contains(_selectedBank)
                      ? _selectedBank
                      : null,
                  decoration: const InputDecoration(labelText: 'الحساب البنكي'),
                  items: _selectedMethod!.bankAccounts
                      .map(
                        (b) => DropdownMenuItem(
                          value: b,
                          child: Text('${b.bankName} - ${b.accountNumber}'),
                        ),
                      )
                      .toList(),
                  onChanged: (b) => setState(() => _selectedBank = b),
                ),
              ],
              if (_selectedMethod?.requiresReference == true) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _transferRef,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(labelText: 'رقم مرجع التحويل (اختياري)'),
                ),
              ],
              const SizedBox(height: 16),
            ],
            FilledButton(
              onPressed: _submitting ? null : _confirm,
              child: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('تأكيد الحجز'),
            ),
          ],
        ),
      ),
    );
  }
}

class SuccessPage extends StatelessWidget {
  const SuccessPage(this.booking, {super.key});
  final BookingItem booking;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: Colors.green.shade100,
                  child: const Icon(Icons.check, color: Colors.green, size: 44),
                ),
                const SizedBox(height: 20),
                const Text(
                  'تم إنشاء الحجز بنجاح',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  'رقم الحجز: ${booking.bookingNumber}\nالحالة: ${booking.statusLabel}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
                  child: const Text('العودة للرئيسية'),
                ),
              ],
            ),
          ),
        ),
      );
}

class BookingsPage extends StatefulWidget {
  const BookingsPage(this.state, {super.key});
  final AppState state;

  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.state.user != null) {
        widget.state.loadBookings();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        if (widget.state.user == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.confirmation_number_outlined, size: 54),
                  const SizedBox(height: 12),
                  const Text('سجّل دخولك لعرض حجوزاتك وتذاكرك.'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      final ok = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(builder: (_) => LoginPage(widget.state)),
                      );
                      if (ok == true) {
                        await widget.state.loadBookings();
                      }
                    },
                    icon: const Icon(Icons.login),
                    label: const Text('تسجيل الدخول'),
                  ),
                ],
              ),
            ),
          );
        }

        if (widget.state.loading && widget.state.bookings.isEmpty) {
          return const LoadingCard();
        }
        if (widget.state.error != null && widget.state.bookings.isEmpty) {
          return ErrorState(
            message: widget.state.error,
            onRetry: widget.state.loadBookings,
          );
        }

        return RefreshIndicator(
          onRefresh: widget.state.loadBookings,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'حجوزاتي',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => TicketsPage(widget.state)),
                    ),
                    icon: const Icon(Icons.qr_code_2),
                    label: const Text('التذاكر'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (widget.state.bookings.isEmpty)
                const EmptyState(text: 'لا توجد حجوزات حتى الآن.')
              else
                ...widget.state.bookings.map(
                  (b) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const Icon(Icons.confirmation_number_outlined),
                      title: Text('${b.routeTitle} (#${b.bookingNumber})'),
                      subtitle: Text('${b.statusLabel} • ${b.totalAmount}'),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BookingDetailPage(
                            widget.state,
                            bookingId: b.id,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage(
    this.state, {
    super.key,
    this.onOpenDrawer,
    this.onGoToBookings,
  });

  final AppState state;
  final VoidCallback? onOpenDrawer;
  final VoidCallback? onGoToBookings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              if (onOpenDrawer != null)
                IconButton(
                  tooltip: 'القائمة الجانبية',
                  onPressed: onOpenDrawer,
                  icon: const Icon(Icons.menu),
                ),
              const Text(
                'حسابي',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF131B2E),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFF263450)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: const Color(0xFF182238),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF1CB4F2), width: 2),
                      ),
                      child: const Icon(Icons.person, color: Color(0xFF1CB4F2), size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.user?.name ?? 'أنت تتصفح كزائر',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            state.user != null && state.user!.email.isNotEmpty
                                ? state.user!.email
                                : 'سجّل الدخول أو أنشئ حسابًا لإدارة حجوزاتك',
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (state.user == null) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0E84F5),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => LoginPage(state)),
                          ),
                          icon: const Icon(Icons.login, size: 18),
                          label: const Text('تسجيل الدخول'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF263450)),
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => RegisterPage(state)),
                          ),
                          icon: const Icon(Icons.person_add_outlined, size: 18),
                          label: const Text('حساب جديد'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Column(
              children: [
                if (state.user?.agent == true)
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: const Text('حساب الوكيل'),
                    subtitle: const Text('الرصيد والعمولات وكشف الحساب'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AgentPage(state)),
                    ),
                  ),
                if (onGoToBookings != null)
                  ListTile(
                    leading: const Icon(Icons.confirmation_number_outlined),
                    title: const Text('حجوزاتي'),
                    onTap: onGoToBookings,
                  ),
                ListTile(
                  leading: const Icon(Icons.qr_code_2),
                  title: const Text('تذاكري'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => TicketsPage(state)),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_none),
                  title: const Text('الإشعارات'),
                  trailing: state.unreadNotificationsCount > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDBA026),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${state.unreadNotificationsCount}',
                            style: const TextStyle(
                              color: Color(0xFF0E1526),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      : null,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => NotificationsPage(state)),
                  ),
                ),
                if (state.user != null)
                  ListTile(
                    leading: const Icon(Icons.logout, color: Color(0xFFEF4444)),
                    title: const Text(
                      'تسجيل الخروج',
                      style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold),
                    ),
                    onTap: state.logout,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _RihlaThemeModeSelector(state: state),
                  const Divider(height: 24),
                  _RihlaLanguageSelector(state: state),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserSideDrawer extends StatelessWidget {
  const _UserSideDrawer({
    required this.state,
    required this.selectedIndex,
    required this.onSelectTab,
  });

  final AppState state;
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF0E1526),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: Color(0xFF0E84F5),
                        child: Icon(Icons.directions_bus, color: Colors.white, size: 18),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'منصة رحلة',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF131B2E),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF263450)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFF182238),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF1CB4F2), width: 2),
                          ),
                          child: const Icon(Icons.person, color: Color(0xFF1CB4F2), size: 26),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.user?.name ?? 'زائر',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                state.user != null && state.user!.email.isNotEmpty
                                    ? state.user!.email
                                    : 'سجّل دخولك لإدارة الحجوزات',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (state.user == null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF0E84F5),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                              onPressed: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => LoginPage(state)),
                                );
                              },
                              child: const Text('دخول', style: TextStyle(fontSize: 13)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Color(0xFF263450)),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                              onPressed: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => RegisterPage(state)),
                                );
                              },
                              child: const Text('حساب جديد', style: TextStyle(fontSize: 13)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _drawerTile(
                context,
                icon: Icons.home_outlined,
                label: 'الرئيسية',
                selected: selectedIndex == 0,
                onTap: () {
                  Navigator.pop(context);
                  onSelectTab(0);
                },
              ),
              _drawerTile(
                context,
                icon: Icons.search,
                label: 'البحث عن الرحلات',
                selected: selectedIndex == 1,
                onTap: () {
                  Navigator.pop(context);
                  onSelectTab(1);
                },
              ),
              _drawerTile(
                context,
                icon: Icons.confirmation_number_outlined,
                label: 'حجوزاتي',
                selected: selectedIndex == 2,
                onTap: () {
                  Navigator.pop(context);
                  onSelectTab(2);
                },
              ),
              _drawerTile(
                context,
                icon: Icons.qr_code_2,
                label: 'تذاكري',
                selected: false,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => TicketsPage(state)),
                  );
                },
              ),
              _drawerTile(
                context,
                icon: Icons.notifications_none,
                label: state.isArabic ? 'الإشعارات' : 'Notifications',
                selected: false,
                badgeCount: state.unreadNotificationsCount,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => NotificationsPage(state)),
                  );
                },
              ),
              _drawerTile(
                context,
                icon: Icons.person_outline,
                label: state.isArabic ? 'حسابي' : 'Account',
                selected: selectedIndex == 3,
                onTap: () {
                  Navigator.pop(context);
                  onSelectTab(3);
                },
              ),
              if (state.user?.agent == true)
                _drawerTile(
                  context,
                  icon: Icons.account_balance_wallet_outlined,
                  label: state.isArabic ? 'حساب الوكيل' : 'Agent Account',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AgentPage(state)),
                    );
                  },
                ),
              const Divider(color: Color(0xFF263450), height: 24),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF131B2E),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF263450)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _RihlaThemeModeSelector(state: state, darkStyle: true),
                    const Divider(color: Color(0xFF263450), height: 22),
                    _RihlaLanguageSelector(state: state, darkStyle: true),
                  ],
                ),
              ),
              if (state.user != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFEF4444),
                    side: const BorderSide(color: Color(0xFFEF4444)),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    state.logout();
                  },
                  icon: const Icon(Icons.logout),
                  label: Text(state.isArabic ? 'تسجيل الخروج' : 'Logout'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawerTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0E84F5).withOpacity(0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: selected ? Border.all(color: const Color(0xFF1CB4F2).withOpacity(0.5)) : null,
        ),
        child: ListTile(
          leading: Icon(
            icon,
            color: selected ? const Color(0xFF1CB4F2) : const Color(0xFF94A3B8),
          ),
          title: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFFE2E8F0),
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              fontSize: 14.5,
            ),
          ),
          trailing: badgeCount > 0
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBA026),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: const TextStyle(
                      color: Color(0xFF0E1526),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : null,
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
}

class _RihlaThemeModeSelector extends StatelessWidget {
  const _RihlaThemeModeSelector({
    required this.state,
    this.darkStyle = false,
  });

  final AppState state;
  final bool darkStyle;

  @override
  Widget build(BuildContext context) {
    final isArabic = state.isArabic;
    final titleColor = darkStyle ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final mutedColor = darkStyle ? const Color(0xFF94A3B8) : Theme.of(context).colorScheme.onSurfaceVariant;
    final trackColor = darkStyle
        ? const Color(0xFF182238)
        : Theme.of(context).colorScheme.surfaceContainerHighest;
    final borderColor = darkStyle
        ? const Color(0xFF263450)
        : Theme.of(context).colorScheme.outlineVariant;
    final activePill = darkStyle
        ? const Color(0xFF0E84F5)
        : Theme.of(context).colorScheme.primary;

    final activeLabel = switch (state.themeMode) {
      ThemeMode.system => isArabic ? 'تلقائي' : 'Auto',
      ThemeMode.light => isArabic ? 'نهاري' : 'Light',
      ThemeMode.dark => isArabic ? 'ليلي' : 'Dark',
    };

    Widget segment(ThemeMode mode, IconData icon, String label) {
      final selected = state.themeMode == mode;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => state.setThemeMode(mode),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? activePill : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              border: selected
                  ? Border.all(
                      color: darkStyle ? const Color(0xFF1CB4F2) : activePill,
                    )
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : mutedColor,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : mutedColor,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  state.themeMode == ThemeMode.system
                      ? Icons.brightness_auto
                      : (state.themeMode == ThemeMode.light ? Icons.light_mode : Icons.dark_mode),
                  size: 18,
                  color: const Color(0xFF1CB4F2),
                ),
                const SizedBox(width: 8),
                Text(
                  isArabic ? 'المظهر' : 'Appearance',
                  style: TextStyle(color: titleColor, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: darkStyle
                    ? const Color(0xFF0E84F5).withOpacity(0.18)
                    : Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                activeLabel,
                style: TextStyle(
                  color: darkStyle
                      ? const Color(0xFF1CB4F2)
                      : Theme.of(context).colorScheme.onPrimaryContainer,
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              segment(ThemeMode.system, Icons.brightness_auto, isArabic ? 'تلقائي' : 'Auto'),
              const SizedBox(width: 4),
              segment(ThemeMode.light, Icons.light_mode, isArabic ? 'نهاري' : 'Light'),
              const SizedBox(width: 4),
              segment(ThemeMode.dark, Icons.dark_mode, isArabic ? 'ليلي' : 'Dark'),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          switch (state.themeMode) {
            ThemeMode.system => isArabic ? 'يتبع مظهر الجهاز تلقائيًا' : 'Follows device theme automatically',
            ThemeMode.light => isArabic ? 'الوضع النهاري مفعّل حسب اختيارك' : 'Light mode selected manually',
            ThemeMode.dark => isArabic ? 'الوضع الليلي مفعّل حسب اختيارك' : 'Dark mode selected manually',
          },
          style: TextStyle(color: mutedColor, fontSize: 11.5),
        ),
      ],
    );
  }
}

class _RihlaLanguageSelector extends StatelessWidget {
  const _RihlaLanguageSelector({
    required this.state,
    this.darkStyle = false,
  });

  final AppState state;
  final bool darkStyle;

  @override
  Widget build(BuildContext context) {
    final isArabic = state.isArabic;
    final titleColor = darkStyle ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final mutedColor = darkStyle ? const Color(0xFF94A3B8) : Theme.of(context).colorScheme.onSurfaceVariant;
    final trackColor = darkStyle
        ? const Color(0xFF182238)
        : Theme.of(context).colorScheme.surfaceContainerHighest;
    final borderColor = darkStyle
        ? const Color(0xFF263450)
        : Theme.of(context).colorScheme.outlineVariant;
    final activePill = darkStyle
        ? const Color(0xFF0E84F5)
        : Theme.of(context).colorScheme.primary;

    Widget segment(String code, String badge, String label) {
      final selected = state.languageCode == code;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => state.setLanguage(code),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? activePill : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              border: selected
                  ? Border.all(
                      color: darkStyle ? const Color(0xFF1CB4F2) : activePill,
                    )
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 11,
                  backgroundColor: selected
                      ? Colors.white.withOpacity(0.22)
                      : mutedColor.withOpacity(0.16),
                  child: Text(
                    badge,
                    style: TextStyle(
                      color: selected ? Colors.white : mutedColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : mutedColor,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.check, size: 14, color: Colors.white),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.language, size: 18, color: Color(0xFF1CB4F2)),
                const SizedBox(width: 8),
                Text(
                  isArabic ? 'اللغة' : 'Language',
                  style: TextStyle(color: titleColor, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: darkStyle
                    ? const Color(0xCC2B2412)
                    : Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                isArabic ? 'AR' : 'EN',
                style: TextStyle(
                  color: darkStyle
                      ? const Color(0xFFFBBF24)
                      : Theme.of(context).colorScheme.onSecondaryContainer,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              segment('ar', 'ع', 'العربية'),
              const SizedBox(width: 4),
              segment('en', 'EN', 'English'),
            ],
          ),
        ),
      ],
    );
  }
}

class AgentPage extends StatelessWidget {
  const AgentPage(this.state, {super.key});
  final AppState state;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('لوحة الوكيل')),
        body: FutureBuilder(
          future: state.api.request('agent/wallet', auth: true),
          builder: (context, s) {
            if (s.connectionState == ConnectionState.waiting) {
              return const LoadingCard();
            }
            if (s.hasError) {
              return ErrorState(
                message: s.error.toString(),
                onRetry: () => state.bootstrap(),
              );
            }
            final d = s.data as Map;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'ملخص الحساب',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.account_balance_wallet),
                    title: const Text('الرصيد الحالي'),
                    subtitle: Text('${d['balance'] ?? '--'} ${d['currency_symbol'] ?? ''}'),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.credit_score),
                    title: const Text('حد الدين'),
                    subtitle: Text('${d['credit_limit'] ?? '--'}'),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => TransactionsPage(state)),
                  ),
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('كشف الحساب'),
                ),
              ],
            );
          },
        ),
      );
}

class TransactionsPage extends StatelessWidget {
  const TransactionsPage(this.state, {super.key});
  final AppState state;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('كشف الحساب')),
        body: FutureBuilder(
          future: state.api.request('agent/transactions', auth: true),
          builder: (context, s) {
            if (s.connectionState == ConnectionState.waiting) {
              return const LoadingCard();
            }
            if (s.hasError) {
              return ErrorState(
                message: s.error.toString(),
                onRetry: () => state.bootstrap(),
              );
            }
            final items = extractMapList(s.data, keys: const ['items']);
            if (items.isEmpty) {
              return const EmptyState(text: 'لا توجد حركات مالية حتى الآن.');
            }
            return ListView(
              children: items
                  .map(
                    (x) => ListTile(
                      title: Text('${x['description_ar'] ?? x['type'] ?? ''}'),
                      subtitle: Text('${x['created_at'] ?? ''}'),
                      trailing: Text('${x['amount'] ?? ''}'),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      );
}

class LoadingCard extends StatelessWidget {
  const LoadingCard({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(),
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 54,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
      );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, this.message, required this.onRetry});
  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                message ?? 'تعذر تحميل البيانات. حاول مرة أخرى.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: onRetry,
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
}
