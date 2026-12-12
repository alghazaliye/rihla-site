import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../app_state.dart';
import '../models.dart';
import 'auth_pages.dart';

class BookingDetailPage extends StatefulWidget {
  const BookingDetailPage(this.state, {super.key, required this.bookingId});
  final AppState state;
  final String bookingId;

  @override
  State<BookingDetailPage> createState() => _BookingDetailPageState();
}

class _BookingDetailPageState extends State<BookingDetailPage> {
  late Future<BookingItem> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.state.fetchBookingDetail(widget.bookingId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الحجز')),
      body: FutureBuilder<BookingItem>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(snap.error.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(() {
                        _future = widget.state.fetchBookingDetail(widget.bookingId);
                      }),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            );
          }

          final booking = snap.data!;
          final seats = booking.raw['seats'] is List
              ? (booking.raw['seats'] as List).join('، ')
              : '${booking.raw['seat_numbers'] ?? '--'}';
          final passengers = booking.raw['passengers'] is List
              ? (booking.raw['passengers'] as List)
                  .whereType<Map>()
                  .map((p) => Map<String, dynamic>.from(p))
                  .toList()
              : <Map<String, dynamic>>[];

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'رقم الحجز: ${booking.bookingNumber}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Chip(label: Text(booking.statusLabel)),
                      const Divider(height: 24),
                      _row('المسار', booking.routeTitle),
                      _row('المغادرة', booking.departureAt.isEmpty ? '--' : booking.departureAt),
                      _row('المقاعد', seats),
                      _row('الإجمالي', booking.totalAmount),
                      if (booking.raw['payment_channel'] != null)
                        _row('قناة الدفع', '${booking.raw['payment_channel']}'),
                      if (booking.raw['transfer_reference'] != null)
                        _row('رقم المرجع', '${booking.raw['transfer_reference']}'),
                    ],
                  ),
                ),
              ),
              if (passengers.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'المسافرون',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...passengers.map(
                  (p) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text('${p['full_name_ar'] ?? p['name'] ?? ''}'),
                      subtitle: Text('المقعد: ${p['seat_id'] ?? p['seat_code'] ?? '--'}'),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (booking.status == 'confirmed' || booking.status == 'paid')
                FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => TicketsPage(widget.state)),
                  ),
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('عرض التذاكر'),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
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

class TicketsPage extends StatefulWidget {
  const TicketsPage(this.state, {super.key});
  final AppState state;

  @override
  State<TicketsPage> createState() => _TicketsPageState();
}

class _TicketsPageState extends State<TicketsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.state.user != null) {
        widget.state.loadTickets();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تذاكري')),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          if (widget.state.user == null) {
            return _RequireLoginView(widget.state, onLoggedIn: widget.state.loadTickets);
          }
          if (widget.state.loading && widget.state.tickets.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (widget.state.error != null && widget.state.tickets.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.state.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: widget.state.loadTickets,
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (widget.state.tickets.isEmpty) {
            return const Center(child: Text('لا توجد تذاكر صادرة حاليًا.'));
          }

          return RefreshIndicator(
            onRefresh: widget.state.loadTickets,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.state.tickets.length,
              itemBuilder: (context, index) {
                final t = widget.state.tickets[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'تذكرة #${t.ticketNumber}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (t.seatNumber.isNotEmpty)
                              Chip(label: Text('مقعد ${t.seatNumber}')),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (t.passengerName.isNotEmpty) Text('المسافر: ${t.passengerName}'),
                        if (t.routeSummary.isNotEmpty) Text('المسار: ${t.routeSummary}'),
                        if (t.departureTime.isNotEmpty) Text('الموعد: ${t.departureTime}'),
                        if (t.qrPayload.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: QrImageView(
                                data: t.qrPayload,
                                version: QrVersions.auto,
                                size: 150,
                                backgroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage(this.state, {super.key});
  final AppState state;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.state.user != null) {
        widget.state.loadNotifications();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات')),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          if (widget.state.user == null) {
            return _RequireLoginView(
              widget.state,
              onLoggedIn: widget.state.loadNotifications,
            );
          }
          if (widget.state.loading && widget.state.notifications.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (widget.state.error != null && widget.state.notifications.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.state.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: widget.state.loadNotifications,
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (widget.state.notifications.isEmpty) {
            return const Center(child: Text('لا توجد إشعارات حاليًا.'));
          }

          return RefreshIndicator(
            onRefresh: widget.state.loadNotifications,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.state.notifications.length,
              itemBuilder: (context, index) {
                final n = widget.state.notifications[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Icon(
                      n.isRead
                          ? Icons.notifications_none
                          : Icons.notifications_active,
                      color: n.isRead
                          ? null
                          : Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(
                      n.title,
                      style: TextStyle(
                        fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (n.body.isNotEmpty) Text(n.body),
                        if (n.createdAt.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              n.createdAt,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _RequireLoginView extends StatelessWidget {
  const _RequireLoginView(this.state, {required this.onLoggedIn});
  final AppState state;
  final Future<void> Function() onLoggedIn;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 52),
            const SizedBox(height: 12),
            const Text(
              'يرجى تسجيل الدخول لعرض هذه البيانات.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                final loggedIn = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => LoginPage(state)),
                );
                if (loggedIn == true) {
                  await onLoggedIn();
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
}
