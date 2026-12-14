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

enum _NotifFilter { all, unread }

class _NotifStyle {
  const _NotifStyle({
    required this.icon,
    required this.tint,
    required this.badgeBg,
    required this.labelAr,
    required this.labelEn,
  });

  final IconData icon;
  final Color tint;
  final Color badgeBg;
  final String labelAr;
  final String labelEn;
}

class _NotificationsPageState extends State<NotificationsPage> {
  _NotifFilter _filter = _NotifFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.state.user != null) {
        widget.state.loadNotifications();
      }
    });
  }

  _NotifStyle _resolveStyle(NotificationItem item) {
    final text = '${item.type} ${item.referenceType ?? ''} ${item.title} ${item.body}'.toLowerCase();
    if (['cancel', 'reject', 'fail', 'إلغاء', 'ملغ', 'رفض'].any(text.contains)) {
      return _NotifStyle(
        icon: Icons.cancel_outlined,
        tint: const Color(0xFFEF4444),
        badgeBg: const Color(0xFFEF4444).withOpacity(0.16),
        labelAr: 'إلغاء / تنبيه',
        labelEn: 'Cancelled',
      );
    }
    if (['payment', 'receipt', 'transfer', 'paid', 'دفع', 'إيصال', 'حوالة'].any(text.contains)) {
      return const _NotifStyle(
        icon: Icons.payments_outlined,
        tint: Color(0xFFDBA026),
        badgeBg: Color(0xCC2B2412),
        labelAr: 'المدفوعات',
        labelEn: 'Payment',
      );
    }
    if (['confirm', 'ticket', 'issued', 'approved', 'تأكيد', 'مؤكد', 'تذكرة'].any(text.contains)) {
      return _NotifStyle(
        icon: Icons.check_circle_outline,
        tint: const Color(0xFF22C55E),
        badgeBg: const Color(0xFF22C55E).withOpacity(0.16),
        labelAr: 'تأكيد الحجز',
        labelEn: 'Confirmed',
      );
    }
    if (['trip', 'bus', 'depart', 'reminder', 'رحلة', 'حافلة', 'موعد'].any(text.contains)) {
      return _NotifStyle(
        icon: Icons.directions_bus_outlined,
        tint: const Color(0xFF1CB4F2),
        badgeBg: const Color(0xFF0E84F5).withOpacity(0.18),
        labelAr: 'الرحلات',
        labelEn: 'Trip',
      );
    }
    return const _NotifStyle(
      icon: Icons.notifications_outlined,
      tint: Color(0xFF1CB4F2),
      badgeBg: Color(0xFF182238),
      labelAr: 'إشعار',
      labelEn: 'Alert',
    );
  }

  void _openDetailSheet(BuildContext context, NotificationItem item, bool isArabic) {
    if (!item.isRead) {
      widget.state.markNotificationRead(item.id);
    }
    final style = _resolveStyle(item);
    final refType = (item.referenceType ?? '').toLowerCase();
    final hasBookingTarget = item.referenceId != null &&
        item.referenceId!.isNotEmpty &&
        (refType == 'booking' || refType == 'payment' || refType == 'ticket');

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF131B2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: style.badgeBg,
                    child: Icon(style.icon, color: style.tint),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: style.badgeBg,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            isArabic ? style.labelAr : style.labelEn,
                            style: TextStyle(color: style.tint, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.title,
                          style: const TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(color: Color(0xFF263450), height: 24),
              if (item.body.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF182238),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF263450)),
                  ),
                  child: Text(
                    item.body,
                    style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 14, height: 1.55),
                  ),
                ),
              if (item.createdAt.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 15, color: Color(0xFF94A3B8)),
                    const SizedBox(width: 6),
                    Text(
                      item.createdAt,
                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  if (hasBookingTarget) ...[
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0E84F5),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BookingDetailPage(
                                widget.state,
                                bookingId: item.referenceId!,
                              ),
                            ),
                          );
                        },
                        child: Text(isArabic ? 'عرض تفاصيل الحجز' : 'View Booking'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFF263450)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(isArabic ? 'إغلاق' : 'Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final isArabic = widget.state.isArabic;
        final unreadCount = widget.state.unreadNotificationsCount;
        final items = _filter == _NotifFilter.unread
            ? widget.state.notifications.where((n) => !n.isRead).toList()
            : widget.state.notifications;

        return Scaffold(
          backgroundColor: const Color(0xFF0E1526),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0E1526),
            foregroundColor: Colors.white,
            elevation: 0,
            title: Row(
              children: [
                Text(isArabic ? 'الإشعارات' : 'Notifications'),
                if (unreadCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDBA026),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$unreadCount',
                      style: const TextStyle(
                        color: Color(0xFF0E1526),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              if (widget.state.user != null && unreadCount > 0)
                IconButton(
                  tooltip: isArabic ? 'تحديد الكل كمقروء' : 'Mark all read',
                  onPressed: widget.state.markAllNotificationsRead,
                  icon: const Icon(Icons.done_all, color: Color(0xFF1CB4F2)),
                ),
              if (widget.state.user != null)
                IconButton(
                  tooltip: isArabic ? 'تحديث' : 'Refresh',
                  onPressed: widget.state.loadNotifications,
                  icon: const Icon(Icons.refresh),
                ),
            ],
          ),
          body: widget.state.user == null
              ? _RequireLoginView(
                  widget.state,
                  onLoggedIn: widget.state.loadNotifications,
                )
              : widget.state.loading && widget.state.notifications.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : widget.state.error != null && widget.state.notifications.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.state.error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: widget.state.loadNotifications,
                                  child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : widget.state.notifications.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const CircleAvatar(
                                      radius: 32,
                                      backgroundColor: Color(0xFF182238),
                                      child: Icon(Icons.notifications_none, size: 32, color: Color(0xFF94A3B8)),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      isArabic ? 'لا توجد إشعارات حاليًا' : 'No notifications yet',
                                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      isArabic
                                          ? 'ستصلك هنا تنبيهات الحجوزات والمدفوعات ومواعيد الرحلات.'
                                          : 'Booking, payment, and trip updates appear here.',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: widget.state.loadNotifications,
                              child: ListView(
                                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF131B2E),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: const Color(0xFF263450)),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: unreadCount > 0
                                              ? const Color(0xFF0E84F5).withOpacity(0.2)
                                              : const Color(0xFF22C55E).withOpacity(0.16),
                                          child: Icon(
                                            unreadCount > 0 ? Icons.notifications_active : Icons.done_all,
                                            color: unreadCount > 0 ? const Color(0xFF1CB4F2) : const Color(0xFF22C55E),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                unreadCount > 0
                                                    ? (isArabic
                                                        ? 'لديك $unreadCount إشعارات غير مقروءة'
                                                        : '$unreadCount unread notifications')
                                                    : (isArabic ? 'جميع إشعاراتك مقروءة' : 'All caught up'),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              Text(
                                                isArabic
                                                    ? 'الإجمالي: ${widget.state.notifications.length}'
                                                    : 'Total: ${widget.state.notifications.length}',
                                                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (unreadCount > 0)
                                          TextButton.icon(
                                            onPressed: widget.state.markAllNotificationsRead,
                                            icon: const Icon(Icons.done_all, size: 16, color: Color(0xFF1CB4F2)),
                                            label: Text(
                                              isArabic ? 'قراءة الكل' : 'Mark all',
                                              style: const TextStyle(color: Colors.white, fontSize: 12),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      ChoiceChip(
                                        label: Text('${isArabic ? 'الكل' : 'All'} (${widget.state.notifications.length})'),
                                        selected: _filter == _NotifFilter.all,
                                        onSelected: (_) => setState(() => _filter = _NotifFilter.all),
                                        selectedColor: const Color(0xFF0E84F5),
                                        backgroundColor: const Color(0xFF131B2E),
                                        labelStyle: TextStyle(
                                          color: _filter == _NotifFilter.all ? Colors.white : const Color(0xFF94A3B8),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ChoiceChip(
                                        label: Text('${isArabic ? 'غير مقروء' : 'Unread'} ($unreadCount)'),
                                        selected: _filter == _NotifFilter.unread,
                                        onSelected: (_) => setState(() => _filter = _NotifFilter.unread),
                                        selectedColor: const Color(0xFF0E84F5),
                                        backgroundColor: const Color(0xFF131B2E),
                                        labelStyle: TextStyle(
                                          color: _filter == _NotifFilter.unread ? Colors.white : const Color(0xFF94A3B8),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (items.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 40),
                                      child: Center(
                                        child: Text(
                                          isArabic ? 'لا توجد إشعارات غير مقروءة' : 'No unread notifications',
                                          style: const TextStyle(color: Color(0xFF94A3B8)),
                                        ),
                                      ),
                                    )
                                  else
                                    ...items.map((n) {
                                      final style = _resolveStyle(n);
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 10),
                                        decoration: BoxDecoration(
                                          color: n.isRead ? const Color(0xFF131B2E).withOpacity(0.85) : const Color(0xFF131B2E),
                                          borderRadius: BorderRadius.circular(18),
                                          border: Border.all(
                                            color: n.isRead
                                                ? const Color(0xFF263450)
                                                : const Color(0xFF1CB4F2).withOpacity(0.55),
                                            width: n.isRead ? 1 : 1.3,
                                          ),
                                        ),
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(18),
                                          onTap: () => _openDetailSheet(context, n, isArabic),
                                          child: Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                CircleAvatar(
                                                  radius: 21,
                                                  backgroundColor: style.badgeBg,
                                                  child: Icon(style.icon, color: style.tint, size: 20),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Row(
                                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                        children: [
                                                          Container(
                                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                            decoration: BoxDecoration(
                                                              color: style.badgeBg,
                                                              borderRadius: BorderRadius.circular(99),
                                                            ),
                                                            child: Text(
                                                              isArabic ? style.labelAr : style.labelEn,
                                                              style: TextStyle(
                                                                color: style.tint,
                                                                fontSize: 10.5,
                                                                fontWeight: FontWeight.bold,
                                                              ),
                                                            ),
                                                          ),
                                                          if (!n.isRead)
                                                            Row(
                                                              children: [
                                                                Container(
                                                                  width: 8,
                                                                  height: 8,
                                                                  decoration: const BoxDecoration(
                                                                    color: Color(0xFFDBA026),
                                                                    shape: BoxShape.circle,
                                                                  ),
                                                                ),
                                                                const SizedBox(width: 5),
                                                                Text(
                                                                  isArabic ? 'جديد' : 'New',
                                                                  style: const TextStyle(
                                                                    color: Color(0xFFDBA026),
                                                                    fontSize: 11,
                                                                    fontWeight: FontWeight.w800,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 6),
                                                      Text(
                                                        n.title,
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 14.5,
                                                          fontWeight: n.isRead ? FontWeight.w600 : FontWeight.bold,
                                                        ),
                                                      ),
                                                      if (n.body.isNotEmpty) ...[
                                                        const SizedBox(height: 4),
                                                        Text(
                                                          n.body,
                                                          maxLines: 2,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
                                                        ),
                                                      ],
                                                      if (n.createdAt.isNotEmpty) ...[
                                                        const SizedBox(height: 6),
                                                        Text(
                                                          n.createdAt,
                                                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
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
                                    }),
                                ],
                              ),
                            ),
        );
      },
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
