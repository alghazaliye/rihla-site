import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../domain/models/booking_models.dart';
import '../../domain/models/config_models.dart';
import '../state/app_controller.dart';
import '../state/booking_flow_controller.dart';

class PassengersScreen extends StatefulWidget {
  const PassengersScreen({super.key, required this.app, required this.flow});

  final AppController app;
  final BookingFlowController flow;

  @override
  State<PassengersScreen> createState() => _PassengersScreenState();
}

class _PassengersScreenState extends State<PassengersScreen> {
  final _formKey = GlobalKey<FormState>();
  List<SavedPassenger> _saved = const [];
  List<PassengerFieldRule> _fieldRules = const [];
  final Map<int, String> _uploadedPassports = {};
  bool _uploadingPassportForIndex = false;
  int _formVersion = 0;

  @override
  void initState() {
    super.initState();
    _loadExtras();
  }

  Future<void> _loadExtras() async {
    final rulesRes = await widget.app.repository.getPassengerFields();
    if (mounted && rulesRes.isSuccess) {
      setState(() => _fieldRules = rulesRes.data ?? const []);
    }
    if (widget.app.isAuthenticated) {
      final savedRes = await widget.app.repository.getSavedPassengers();
      if (mounted && savedRes.isSuccess) {
        setState(() => _saved = savedRes.data ?? const []);
      }
    }
  }

  PassengerFieldRule? _findRule(String key) {
    final target = key.toLowerCase();
    for (final r in _fieldRules) {
      if (r.key.toLowerCase() == target) return r;
    }
    return null;
  }

  bool _isFieldRequired(String key) => _findRule(key)?.required ?? false;

  bool _isFieldVisible(String key) => _findRule(key)?.visible ?? true;

  Future<void> _prefillFromAccount(int index) async {
    final isAr = widget.app.isArabic;
    final user = widget.app.currentUser;
    if (user == null) return;
    final profileRes = await widget.app.repository.getCustomerProfile();
    if (!mounted) return;
    final p = widget.flow.passengers[index];
    if (profileRes.isSuccess && profileRes.data != null) {
      final cp = profileRes.data!;
      p
        ..fullNameAr = cp.fullNameAr.isNotEmpty ? cp.fullNameAr : user.fullName
        ..gender = cp.gender.isNotEmpty ? cp.gender : p.gender
        ..phoneCountryCode = cp.phoneCountryCode.isNotEmpty
            ? cp.phoneCountryCode
            : user.phoneCountryCode
        ..phone = cp.phone.isNotEmpty ? cp.phone : user.phone
        ..passportNumber = cp.passportNumber.isNotEmpty
            ? cp.passportNumber
            : p.passportNumber
        ..birthDate = cp.birthDate.isNotEmpty ? cp.birthDate : p.birthDate
        ..nationalityCode = cp.nationality.isNotEmpty
            ? cp.nationality
            : p.nationalityCode;
    } else {
      p
        ..fullNameAr = user.fullName
        ..phoneCountryCode = user.phoneCountryCode.isNotEmpty
            ? user.phoneCountryCode
            : '+967'
        ..phone = user.phone;
    }
    setState(() => _formVersion++);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr
              ? 'تمت تعبئة بيانات المسافر من حسابك.'
              : 'Passenger filled from your account.',
        ),
      ),
    );
  }

  Future<void> _pickSavedPassenger(int index) async {
    final isAr = widget.app.isArabic;
    final selected = await showModalBottomSheet<SavedPassenger>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        if (_saved.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.groups_outlined, size: 42),
                const SizedBox(height: 12),
                Text(
                  isAr
                      ? 'لا يوجد مسافرون محفوظون بعد.'
                      : 'No saved passengers yet.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.push('/saved-passengers');
                  },
                  child: Text(
                    isAr
                        ? 'إدارة المسافرين المحفوظين'
                        : 'Manage Saved Passengers',
                  ),
                ),
              ],
            ),
          );
        }
        return SafeArea(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            itemCount: _saved.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, idx) {
              final s = _saved[idx];
              return ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.person_outline_rounded),
                ),
                title: Text(
                  s.fullNameAr,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    s.phone,
                    if (s.displayPassport.isNotEmpty) s.displayPassport,
                  ].join(' • '),
                ),
                onTap: () => Navigator.pop(ctx, s),
              );
            },
          ),
        );
      },
    );
    if (selected != null && mounted) {
      widget.flow.applySavedPassenger(index, selected);
      setState(() => _formVersion++);
    }
  }

  Future<void> _uploadPassport(int index) async {
    final isAr = widget.app.isArabic;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() => _uploadingPassportForIndex = true);
    final res = await widget.app.repository.uploadPassportDocument(
      filePath: picked.path,
      fileName: picked.name,
    );
    if (!mounted) return;
    setState(() => _uploadingPassportForIndex = false);
    if (res.isSuccess) {
      setState(() => _uploadedPassports[index] = picked.name);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم رفع صورة الجواز بنجاح.'
                : 'Passport image uploaded successfully.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.error?.message ?? '')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final flow = widget.flow;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'بيانات المسافرين' : 'Passenger Details'),
      ),
      body: Form(
        key: _formKey,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: flow.passengers.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (_, i) {
            final p = flow.passengers[i];
            final passportRequired = _isFieldRequired('passport_number');
            final showPassport = _isFieldVisible('passport_number');
            final uploadedFile = _uploadedPassports[i];

            return Card(
              key: ValueKey('passenger_${i}_v$_formVersion'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isAr
                                ? 'المسافر ${i + 1} — مقعد ${p.seatNumber}'
                                : 'Passenger ${i + 1} — Seat ${p.seatNumber}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (widget.app.isAuthenticated) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            avatar: const Icon(Icons.groups_rounded, size: 18),
                            label: Text(
                              isAr ? 'من المحفوظين' : 'Saved Passenger',
                            ),
                            onPressed: () => _pickSavedPassenger(i),
                          ),
                          ActionChip(
                            avatar: const Icon(
                              Icons.person_pin_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isAr ? 'تعبئة من حسابي' : 'Prefill from account',
                            ),
                            onPressed: () => _prefillFromAccount(i),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: p.fullNameAr,
                      decoration: InputDecoration(
                        labelText: isAr ? 'الاسم الكامل *' : 'Full Name *',
                      ),
                      onChanged: (v) => p.fullNameAr = v,
                      validator: (v) => Validators.validateRequired(
                        v ?? '',
                        isAr,
                        'الاسم الكامل',
                        'Full name',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: p.gender == 'female' ? 'female' : 'male',
                      decoration: InputDecoration(
                        labelText: isAr ? 'الجنس' : 'Gender',
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'male',
                          child: Text(isAr ? 'ذكر' : 'Male'),
                        ),
                        DropdownMenuItem(
                          value: 'female',
                          child: Text(isAr ? 'أنثى' : 'Female'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) p.gender = v;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      initialValue: p.phone,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: isAr ? 'رقم الهاتف *' : 'Phone *',
                      ),
                      onChanged: (v) => p.phone = v,
                      validator: (v) => Validators.isValidPhone(v ?? '')
                          ? null
                          : (isAr
                                ? 'أدخل رقم هاتف صحيحًا.'
                                : 'Enter a valid phone.'),
                    ),
                    if (showPassport) ...[
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: p.passportNumber,
                        decoration: InputDecoration(
                          labelText: passportRequired
                              ? (isAr
                                    ? 'رقم الجواز / الهوية *'
                                    : 'Passport / ID *')
                              : (isAr
                                    ? 'رقم الجواز / الهوية (اختياري)'
                                    : 'Passport / ID (optional)'),
                        ),
                        onChanged: (v) => p.passportNumber = v,
                        validator: passportRequired
                            ? (v) => Validators.validateRequired(
                                v ?? '',
                                isAr,
                                'رقم الجواز',
                                'Passport number',
                              )
                            : null,
                      ),
                      if (widget.app.isAuthenticated) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _uploadingPassportForIndex
                              ? null
                              : () => _uploadPassport(i),
                          icon: Icon(
                            uploadedFile != null
                                ? Icons.verified_rounded
                                : Icons.document_scanner_outlined,
                            color: uploadedFile != null
                                ? AppColors.success
                                : null,
                          ),
                          label: Text(
                            uploadedFile != null
                                ? (isAr
                                      ? 'تم إرفاق الجواز: $uploadedFile'
                                      : 'Attached: $uploadedFile')
                                : (isAr
                                      ? 'رفع صورة الجواز (اختياري)'
                                      : 'Upload Passport Image'),
                          ),
                        ),
                      ],
                    ],
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: p.consentSave,
                      onChanged: (v) =>
                          setState(() => p.consentSave = v ?? false),
                      title: Text(
                        isAr
                            ? 'حفظ بيانات المسافر للحجوزات القادمة'
                            : 'Save for future bookings',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              if (!widget.app.isAuthenticated) {
                widget.app.pendingReturnRoute = '/review-payment';
                context.push('/login');
                return;
              }
              flow.loadPaymentOptions();
              context.push('/review-payment');
            },
            child: Text(isAr ? 'مراجعة الحجز والدفع' : 'Review & Pay'),
          ),
        ),
      ),
    );
  }
}

class BookingReviewPaymentScreen extends StatefulWidget {
  const BookingReviewPaymentScreen({
    super.key,
    required this.app,
    required this.flow,
  });

  final AppController app;
  final BookingFlowController flow;

  @override
  State<BookingReviewPaymentScreen> createState() =>
      _BookingReviewPaymentScreenState();
}

class _BookingReviewPaymentScreenState
    extends State<BookingReviewPaymentScreen> {
  final _refController = TextEditingController();
  bool _checkingPayment = false;

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }

  Future<void> _pickReceipt() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) {
      widget.flow.setReceipt(picked.path, picked.name);
    }
  }

  Future<void> _submit() async {
    final flow = widget.flow;
    flow.transferReference = _refController.text.trim();
    final res = await flow.submitBooking();
    if (!mounted) return;
    res.fold(
      onSuccess: (booking) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.app.isArabic
                  ? 'تم استلام طلب الحجز رقم ${booking.bookingNumber}'
                  : 'Booking ${booking.bookingNumber} submitted',
            ),
          ),
        );
      },
      onFailure: (e) {
        if (e.isSeatConflict) {
          context.go('/seats');
        }
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      },
    );
  }

  Future<void> _startOrOpenHosted(String bookingId) async {
    final isAr = widget.app.isArabic;
    final r = await widget.app.repository.startHostedPayment(bookingId);
    if (!mounted) return;
    if (r.isSuccess && r.data != null) {
      setState(() => widget.flow.lastPaymentAttempt = r.data);
      final url = r.data!.checkoutUrl;
      final uri = url != null ? Uri.tryParse(url) : null;
      if (uri != null && uri.scheme == 'https') {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'رابط الدفع غير متاح حاليًا.'
                  : 'Checkout URL unavailable.',
            ),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(r.error?.message ?? '')));
    }
  }

  Future<void> _refreshAttempt() async {
    final attempt = widget.flow.lastPaymentAttempt;
    if (attempt == null || attempt.id.isEmpty) return;
    setState(() => _checkingPayment = true);
    final res = await widget.app.repository.getPaymentAttempt(attempt.id);
    if (!mounted) return;
    setState(() {
      _checkingPayment = false;
      if (res.isSuccess && res.data != null) {
        widget.flow.lastPaymentAttempt = res.data;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.isSuccess && res.data != null
              ? (widget.app.isArabic
                    ? 'حالة الدفع: ${res.data!.state}'
                    : 'Payment state: ${res.data!.state}')
              : (res.error?.message ?? ''),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final flow = widget.flow;
    final booking = flow.createdBooking;

    if (booking != null) {
      final isHosted =
          flow.selectedChannel?.code.contains('gateway') == true ||
          flow.selectedChannel?.code.contains('hosted') == true;
      final attempt = flow.lastPaymentAttempt;

      return Scaffold(
        appBar: AppBar(
          title: Text(isAr ? 'تم إرسال الحجز' : 'Booking Submitted'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 72,
                color: AppColors.success,
              ),
              const SizedBox(height: 16),
              Text(
                isAr
                    ? 'رقم الحجز: ${booking.bookingNumber}'
                    : 'Booking #${booking.bookingNumber}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                BookingFormatters.bookingStatusLabel(booking.status, isAr),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (attempt != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppColors.brandBlue,
                    ),
                    title: Text(
                      isAr
                          ? 'حالة محاولة الدفع: ${attempt.state}'
                          : 'Payment: ${attempt.state}',
                    ),
                    trailing: IconButton(
                      tooltip: isAr ? 'تحديث الحالة' : 'Refresh status',
                      onPressed: _checkingPayment ? null : _refreshAttempt,
                      icon: _checkingPayment
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              if (isHosted) ...[
                OutlinedButton.icon(
                  onPressed: () => _startOrOpenHosted(booking.id),
                  icon: const Icon(Icons.open_in_browser_rounded),
                  label: Text(
                    isAr ? 'متابعة الدفع الإلكتروني' : 'Open Payment Checkout',
                  ),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: () => context.push('/payment-proof/${booking.id}'),
                icon: const Icon(Icons.upload_file_rounded),
                label: Text(
                  isAr ? 'رفع / تعديل إشعار الدفع' : 'Upload Payment Proof',
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  flow.resetFlow();
                  context.go('/bookings');
                },
                child: Text(
                  isAr ? 'الانتقال إلى حجوزاتي' : 'Go to My Bookings',
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'تأكيد الحجز والدفع' : 'Review & Payment'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    flow.tripDetail?.summary.carrierName ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${isAr ? 'المقاعد' : 'Seats'}: ${flow.selectedSeats.map((s) => s.seatNumber).join(', ')}',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${isAr ? 'الإجمالي' : 'Total'}: ${BookingFormatters.formatPrice(flow.estimatedTotal, flow.currencyCode, isAr)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isAr ? 'طريقة الدفع' : 'Payment Method',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (flow.paymentChannels.isEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      isAr
                          ? 'لم تُحمَّل قنوات الدفع بعد. اضغط لإعادة التحميل.'
                          : 'Payment channels not loaded yet. Tap to retry.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: flow.loadPaymentOptions,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(
                        isAr ? 'تحديث طرق الدفع' : 'Reload payment methods',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          ...flow.paymentChannels.map(
            (ch) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: RadioListTile<String>(
                value: ch.code,
                groupValue: flow.selectedChannel?.code,
                onChanged: (_) => flow.selectPaymentChannel(ch),
                title: Text(ch.name),
              ),
            ),
          ),
          if (flow.selectedChannel?.bankAccounts.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            ...flow.selectedChannel!.bankAccounts.map(
              (b) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: RadioListTile<String>(
                  value: b.id,
                  groupValue: flow.selectedBank?.id,
                  onChanged: (_) => flow.selectBank(b),
                  title: Text(b.bankName),
                  subtitle: Text('${b.accountHolder}\n${b.accountNumber}'),
                  secondary: IconButton(
                    tooltip: isAr ? 'نسخ رقم الحساب' : 'Copy account number',
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: b.accountNumber));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isAr
                                ? 'تم نسخ رقم الحساب البنكي.'
                                : 'Bank account copied.',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            TextField(
              controller: _refController,
              decoration: InputDecoration(
                labelText: isAr ? 'رقم الحوالة / المرجع' : 'Transfer Reference',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickReceipt,
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(
                flow.receiptFileName ??
                    (isAr
                        ? 'إرفاق صورة إشعار التحويل'
                        : 'Attach Transfer Receipt'),
              ),
            ),
            if (flow.receiptFilePath != null) ...[
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: () => flow.setReceipt(null, null),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                  label: Text(
                    isAr ? 'حذف صورة الإيصال' : 'Remove receipt image',
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(
                  File(flow.receiptFilePath!),
                  height: 180,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ],
          if (flow.bookingSubmitError != null) ...[
            const SizedBox(height: 12),
            Text(
              flow.bookingSubmitError!,
              style: const TextStyle(color: AppColors.error),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: flow.submittingBooking ? null : _submit,
            child: flow.submittingBooking
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    isAr ? 'تأكيد وإرسال الحجز' : 'Confirm & Submit Booking',
                  ),
          ),
        ),
      ),
    );
  }
}
