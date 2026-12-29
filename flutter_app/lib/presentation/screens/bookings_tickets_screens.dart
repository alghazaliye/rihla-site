import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/share_utils.dart';
import '../../domain/models/booking_models.dart';
import '../state/app_controller.dart';
import '../widgets/app_drawer.dart';
import '../widgets/common_states.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key, required this.app});
  final AppController app;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List<BookingRecord> _items = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!widget.app.isAuthenticated) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await widget.app.repository.getBookings();
    if (!mounted) return;
    setState(() => _loading = false);
    res.fold(
      onSuccess: (list) => setState(() => _items = list),
      onFailure: (e) {
        if (e.isSessionExpired) {
          widget.app.onSessionExpired(e.message, returnRoute: '/bookings');
        }
        setState(() => _error = e.message);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final upcoming = _items
        .where(
          (b) =>
              b.status == BookingStatus.pending ||
              b.status == BookingStatus.confirmed,
        )
        .toList();
    final past = _items.where((b) => !upcoming.contains(b)).toList();

    return Scaffold(
      drawer: AppSideDrawer(app: widget.app),
      appBar: AppBar(
        title: Text(isAr ? 'حجوزاتي' : 'My Bookings'),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: isAr ? 'القادمة' : 'Upcoming'),
            Tab(text: isAr ? 'السابقة' : 'Past'),
          ],
        ),
      ),
      body: !widget.app.isAuthenticated
          ? EmptyStateView(
              icon: Icons.lock_outline_rounded,
              title: isAr
                  ? 'سجّل دخولك لعرض حجوزاتك'
                  : 'Sign in to view your bookings',
              actionLabel: isAr ? 'تسجيل الدخول' : 'Sign In',
              onAction: () => context.push('/login'),
            )
          : _loading
          ? const BookingCardSkeletonList()
          : _error != null
          ? ErrorStateView(
              message: _error!,
              retryLabel: isAr ? 'إعادة المحاولة' : 'Retry',
              onRetry: _load,
            )
          : TabBarView(
              controller: _tabs,
              children: [_buildList(upcoming, isAr), _buildList(past, isAr)],
            ),
    );
  }

  Widget _buildList(List<BookingRecord> list, bool isAr) {
    if (list.isEmpty) {
      return EmptyStateView(
        icon: Icons.confirmation_number_outlined,
        title: isAr ? 'لا توجد حجوزات في هذا القسم' : 'No bookings here yet',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 114),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final b = list[i];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              onTap: () => context.push('/bookings/${b.id}', extra: b),
              title: Text(
                b.routeSummary.isNotEmpty ? b.routeSummary : b.bookingNumber,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${b.carrierName} • ${b.bookingNumber}'),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StatusBadge(
                          label: BookingFormatters.bookingStatusLabel(
                            b.status,
                            isAr,
                          ),
                          color: _statusColor(b.status),
                        ),
                        Text(
                          BookingFormatters.formatPrice(
                            b.totalAmount,
                            b.currencyCode,
                            isAr,
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Color _statusColor(BookingStatus s) => switch (s) {
    BookingStatus.confirmed || BookingStatus.completed => AppColors.success,
    BookingStatus.pending => AppColors.warning,
    BookingStatus.cancelled ||
    BookingStatus.rejected ||
    BookingStatus.expired => AppColors.error,
    _ => AppColors.brandBlue,
  };
}

class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({
    super.key,
    required this.app,
    required this.bookingId,
    this.initial,
  });

  final AppController app;
  final String bookingId;
  final BookingRecord? initial;

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  BookingRecord? _booking;
  FeePolicy? _feePolicy;
  List<BookingRequestRecord> _requests = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _booking = widget.initial;
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final res = await widget.app.repository.getBookingDetail(widget.bookingId);
    final policyRes = await widget.app.repository.getFeePolicy();
    final reqRes = await widget.app.repository.getBookingRequests();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.isSuccess) _booking = res.data;
      if (policyRes.isSuccess) _feePolicy = policyRes.data;
      if (reqRes.isSuccess) {
        _requests = (reqRes.data ?? const [])
            .where((r) => r.bookingId == widget.bookingId)
            .toList();
      }
    });
  }

  Future<void> _openModificationRequestDialog(String initialType) async {
    final isAr = widget.app.isArabic;
    final reasonCtrl = TextEditingController();
    var reqType = initialType;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(isAr ? 'تقديم طلب على الحجز' : 'Submit Booking Request'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: reqType,
                decoration: InputDecoration(
                  labelText: isAr ? 'نوع الطلب' : 'Request Type',
                ),
                items: [
                  DropdownMenuItem(
                    value: 'cancel',
                    child: Text(isAr ? 'طلب إلغاء' : 'Cancel'),
                  ),
                  DropdownMenuItem(
                    value: 'modify',
                    child: Text(isAr ? 'طلب تعديل' : 'Modify'),
                  ),
                  DropdownMenuItem(
                    value: 'seat_change',
                    child: Text(isAr ? 'تغيير المقعد' : 'Seat Change'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setDlgState(() => reqType = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: isAr
                      ? 'سبب الطلب أو التفاصيل'
                      : 'Reason / Details',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(isAr ? 'إرسال' : 'Submit'),
            ),
          ],
        ),
      ),
    );

    if (submitted != true || !mounted) {
      reasonCtrl.dispose();
      return;
    }

    final res = await widget.app.repository.createBookingRequest(
      bookingId: widget.bookingId,
      requestType: reqType,
      reason: reasonCtrl.text.trim(),
    );
    reasonCtrl.dispose();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.isSuccess
              ? (isAr ? 'تم إرسال الطلب بنجاح.' : 'Request submitted.')
              : (res.error?.message ?? 'Error'),
        ),
      ),
    );
    await _refresh();
  }

  Future<void> _openReviewDialog() async {
    final isAr = widget.app.isArabic;
    final commentCtrl = TextEditingController();
    var rating = 5;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(isAr ? 'تقييم الرحلة' : 'Rate Your Trip'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    icon: Icon(
                      star <= rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: AppColors.warning,
                    ),
                    onPressed: () => setDlgState(() => rating = star),
                  );
                }),
              ),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: isAr ? 'تعليقك (اختياري)' : 'Comment (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(isAr ? 'إرسال التقييم' : 'Submit'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) {
      commentCtrl.dispose();
      return;
    }

    final res = await widget.app.repository.submitBookingReview(
      widget.bookingId,
      rating,
      commentCtrl.text.trim(),
    );
    commentCtrl.dispose();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.isSuccess
              ? (isAr ? 'شكرًا لتقييمك!' : 'Thanks for your review!')
              : (res.error?.message ?? 'Error'),
        ),
      ),
    );
    await _refresh();
  }

  Future<void> _cancelDirectly() async {
    final isAr = widget.app.isArabic;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'تأكيد إلغاء الحجز' : 'Confirm Cancellation'),
        content: Text(
          isAr
              ? 'هل أنت متأكد من إلغاء هذا الحجز وتحرير المقاعد؟ قد تُطبَّق سياسة الرسوم الموضحة.'
              : 'Are you sure you want to cancel this booking and release the seats? Fee policy may apply.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isAr ? 'تراجع' : 'Keep'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isAr ? 'تأكيد الإلغاء' : 'Cancel Booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final res = await widget.app.repository.cancelBooking(
      widget.bookingId,
      'Customer request',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.isSuccess
              ? (isAr ? 'تم إرسال طلب الإلغاء' : 'Cancellation submitted')
              : (res.error?.message ?? 'Error'),
        ),
      ),
    );
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final b = _booking;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'تفاصيل الحجز' : 'Booking Details'),
        actions: [
          if (b != null)
            IconButton(
              tooltip: isAr ? 'مشاركة' : 'Share',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => showShareTextSheet(
                context,
                isArabic: isAr,
                title: isAr ? 'مشاركة الحجز' : 'Share Booking',
                text: buildBookingShareText(
                  isArabic: isAr,
                  bookingNumber: b.bookingNumber,
                  statusLabel: BookingFormatters.bookingStatusLabel(
                    b.status,
                    isAr,
                  ),
                  routeSummary: b.routeSummary,
                  carrierName: b.carrierName,
                  departure:
                      '${BookingFormatters.formatShortDate(b.departureTime)} ${BookingFormatters.formatTime12Hour(b.departureTime, isAr)}',
                ),
              ),
            ),
        ],
      ),
      body: _loading && b == null
          ? const Center(child: CircularProgressIndicator())
          : b == null
          ? EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: isAr ? 'تعذر تحميل الحجز' : 'Booking unavailable',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _row(isAr ? 'رقم الحجز' : 'Booking #', b.bookingNumber),
                        _row(
                          isAr ? 'الحالة' : 'Status',
                          BookingFormatters.bookingStatusLabel(b.status, isAr),
                        ),
                        _row(isAr ? 'الشركة' : 'Carrier', b.carrierName),
                        _row(isAr ? 'المسار' : 'Route', b.routeSummary),
                        _row(
                          isAr ? 'الموعد' : 'Departure',
                          '${BookingFormatters.formatShortDate(b.departureTime)} ${BookingFormatters.formatTime12Hour(b.departureTime, isAr)}',
                        ),
                        _row(
                          isAr ? 'المقاعد' : 'Seats',
                          b.seatNumbers.join(', '),
                        ),
                        _row(
                          isAr ? 'حالة الدفع' : 'Payment Status',
                          BookingFormatters.paymentStatusLabel(
                            b.paymentStatus,
                            isAr,
                          ),
                        ),
                        _row(
                          isAr ? 'طريقة الدفع' : 'Payment Method',
                          BookingFormatters.paymentChannelLabel(
                            b.paymentChannel,
                            isAr,
                          ),
                        ),
                        const Divider(height: 20),
                        _row(
                          isAr ? 'الإجمالي' : 'Total',
                          BookingFormatters.formatPrice(
                            b.totalAmount,
                            b.currencyCode,
                            isAr,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_feePolicy != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr
                                ? 'سياسة الرسوم والإلغاء'
                                : 'Cancellation & Fee Policy',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isAr
                                ? 'إلغاء مجاني قبل ${_feePolicy!.cancellationFreeHours} ساعة • رسوم الإلغاء: ${_feePolicy!.cancellationFeePercent}% • رسوم التعديل: ${_feePolicy!.changeFeePercent}%'
                                : 'Free cancel within ${_feePolicy!.cancellationFreeHours}h • Cancel fee: ${_feePolicy!.cancellationFeePercent}% • Change fee: ${_feePolicy!.changeFeePercent}%',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (b.tickets.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  ...b.tickets.map(
                    (t) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(
                          Icons.qr_code_2_rounded,
                          color: AppColors.brandBlue,
                        ),
                        title: Text('${t.passengerName} — ${t.seatNumber}'),
                        subtitle: Text(
                          BookingFormatters.ticketStatusLabel(t.status, isAr),
                        ),
                        onTap: () => context.push('/tickets/${t.id}', extra: t),
                      ),
                    ),
                  ),
                ],
                if (_requests.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    isAr ? 'طلبات التعديل والإلغاء' : 'Modification Requests',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ..._requests.map(
                    (r) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text('${r.requestType} — ${r.status}'),
                        subtitle: Text(r.reason),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (b.status == BookingStatus.pending)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ElevatedButton.icon(
                      onPressed: () => context.push('/payment-proof/${b.id}'),
                      icon: const Icon(Icons.upload_file_rounded),
                      label: Text(
                        isAr
                            ? 'إثبات الدفع / رفع الإيصال'
                            : 'Upload Payment Proof',
                      ),
                    ),
                  ),
                if (b.status == BookingStatus.pending ||
                    b.status == BookingStatus.confirmed) ...[
                  OutlinedButton.icon(
                    onPressed: () => _openModificationRequestDialog('modify'),
                    icon: const Icon(Icons.edit_calendar_rounded),
                    label: Text(
                      isAr ? 'طلب تعديل الحجز' : 'Request Modification',
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _cancelDirectly,
                    icon: const Icon(
                      Icons.cancel_outlined,
                      color: AppColors.error,
                    ),
                    label: Text(
                      isAr ? 'إلغاء الحجز' : 'Cancel Booking',
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
                if ((b.status == BookingStatus.confirmed ||
                        b.status == BookingStatus.completed) &&
                    !b.reviewSubmitted) ...[
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: _openReviewDialog,
                    icon: const Icon(Icons.star_rounded),
                    label: Text(isAr ? 'تقييم الرحلة' : 'Rate Trip'),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _row(String k, String v) {
    if (v.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            k,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key, required this.app});
  final AppController app;

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  final _qrInput = TextEditingController();
  List<TicketRecord> _tickets = const [];
  bool _loading = false;
  String? _verifyResult;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _qrInput.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await widget.app.repository.getTickets();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.isSuccess) _tickets = res.data ?? const [];
    });
  }

  Future<void> _verifyQr() async {
    final token = _qrInput.text.trim();
    if (token.isEmpty) return;
    final isAr = widget.app.isArabic;
    final res = await widget.app.repository.verifyTicketQr(token);
    if (!mounted) return;
    setState(() {
      _verifyResult = res.isSuccess
          ? (isAr
                ? 'تذكرة صالحة: ${res.data!.ticketNumber} — ${res.data!.passengerName}'
                : 'Valid ticket: ${res.data!.ticketNumber} — ${res.data!.passengerName}')
          : (res.error?.message ?? 'Invalid QR token');
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'التذاكر الإلكترونية' : 'E-Tickets')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isAr
                          ? 'التحقق من رمز التذكرة (QR)'
                          : 'Verify Ticket QR Token',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _qrInput,
                            decoration: InputDecoration(
                              hintText: isAr
                                  ? 'الصق رمز QR هنا'
                                  : 'Paste QR token',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _verifyQr,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(84, 50),
                          ),
                          child: Text(isAr ? 'تحقق' : 'Check'),
                        ),
                      ],
                    ),
                    if (_verifyResult != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _verifyResult!,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_tickets.isEmpty)
              EmptyStateView(
                icon: Icons.qr_code_2_rounded,
                title: isAr
                    ? 'لا توجد تذاكر صادرة بعد'
                    : 'No issued tickets yet',
              )
            else
              ..._tickets.map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.qr_code_2_rounded,
                        color: AppColors.brandBlue,
                      ),
                      title: Text(
                        t.passengerName.isNotEmpty
                            ? t.passengerName
                            : t.ticketNumber,
                      ),
                      subtitle: Text('${t.routeSummary} • ${t.seatNumber}'),
                      trailing: StatusBadge(
                        label: BookingFormatters.ticketStatusLabel(
                          t.status,
                          isAr,
                        ),
                        color: AppColors.success,
                      ),
                      onTap: () => context.push('/tickets/${t.id}', extra: t),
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

class TicketDetailScreen extends StatelessWidget {
  const TicketDetailScreen({
    super.key,
    required this.app,
    required this.ticket,
  });

  final AppController app;
  final TicketRecord ticket;

  @override
  Widget build(BuildContext context) {
    final isAr = app.isArabic;
    final qr = ticket.qrPayload;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'التذكرة الإلكترونية' : 'E-Ticket'),
        actions: [
          IconButton(
            tooltip: isAr ? 'مشاركة' : 'Share',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => showShareTextSheet(
              context,
              isArabic: isAr,
              title: isAr ? 'مشاركة التذكرة' : 'Share Ticket',
              text: buildTicketShareText(
                isArabic: isAr,
                ticketNumber: ticket.ticketNumber,
                passengerName: ticket.passengerName,
                seatNumber: ticket.seatNumber,
                routeSummary: ticket.routeSummary,
                companyName: ticket.companyName,
                departure:
                    '${BookingFormatters.formatShortDate(ticket.departureTime)} ${BookingFormatters.formatTime12Hour(ticket.departureTime, isAr)}',
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    ticket.companyName.isNotEmpty
                        ? ticket.companyName
                        : app.appSettings.appName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(ticket.routeSummary),
                  const SizedBox(height: 20),
                  if (qr != null && qr.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: QrImageView(
                        data: qr,
                        size: 210,
                        backgroundColor: Colors.white,
                      ),
                    )
                  else
                    Text(
                      isAr
                          ? 'لم يصدر رمز QR من الخادم بعد.'
                          : 'QR code has not been issued by the server yet.',
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 20),
                  Text(
                    '${isAr ? 'المسافر' : 'Passenger'}: ${ticket.passengerName}',
                  ),
                  Text('${isAr ? 'المقعد' : 'Seat'}: ${ticket.seatNumber}'),
                  Text(
                    '${isAr ? 'رقم التذكرة' : 'Ticket #'}: ${ticket.ticketNumber}',
                  ),
                  if (ticket.departureTime.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${isAr ? 'الموعد' : 'Departure'}: ${BookingFormatters.formatTripDate(ticket.departureTime, isAr)} • ${BookingFormatters.formatTime12Hour(ticket.departureTime, isAr)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
