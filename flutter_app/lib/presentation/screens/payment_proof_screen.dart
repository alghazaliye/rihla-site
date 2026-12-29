import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/booking_models.dart';
import '../state/app_controller.dart';

/// Standalone screen for uploading/re-uploading a bank transfer receipt
/// or launching & checking a hosted payment attempt for an existing booking.
class PaymentProofScreen extends StatefulWidget {
  const PaymentProofScreen({
    super.key,
    required this.app,
    required this.bookingId,
  });

  final AppController app;
  final String bookingId;

  @override
  State<PaymentProofScreen> createState() => _PaymentProofScreenState();
}

class _PaymentProofScreenState extends State<PaymentProofScreen> {
  final _refCtrl = TextEditingController();
  List<PaymentChannelOption> _channels = const [];
  PaymentChannelOption? _channel;
  BankAccountOption? _bank;
  String? _filePath;
  String? _fileName;
  HostedPaymentAttempt? _attempt;
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadChannels();
  }

  @override
  void dispose() {
    _refCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadChannels() async {
    final res = await widget.app.repository.getPaymentOptions();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.isSuccess) {
        _channels = res.data ?? const [];
        _channel = _channels.isNotEmpty ? _channels.first : null;
        _bank = (_channel != null && _channel!.bankAccounts.isNotEmpty)
            ? _channel!.bankAccounts.first
            : null;
      }
    });
  }

  Future<void> _pickReceipt() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() {
        _filePath = picked.path;
        _fileName = picked.name;
      });
    }
  }

  Future<void> _upload() async {
    final isAr = widget.app.isArabic;
    if (_filePath == null || _fileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'اختر صورة إشعار التحويل أولًا.'
                : 'Pick a receipt image first.',
          ),
        ),
      );
      return;
    }
    setState(() => _submitting = true);
    final res = await widget.app.repository.uploadReceipt(
      bookingId: widget.bookingId,
      filePath: _filePath!,
      fileName: _fileName!,
      paymentChannel: _channel?.code,
      bankId: _bank?.id,
      referenceNumber: _refCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.isSuccess
              ? (isAr
                    ? 'تم رفع الإيصال بنجاح وهو قيد المراجعة.'
                    : 'Receipt uploaded for review.')
              : (res.error?.message ?? 'Error'),
        ),
      ),
    );
  }

  Future<void> _startHosted() async {
    setState(() => _submitting = true);
    final res = await widget.app.repository.startHostedPayment(
      widget.bookingId,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (res.isSuccess && res.data != null) {
      final attempt = res.data!;
      setState(() => _attempt = attempt);
      final raw = attempt.checkoutUrl;
      if (raw != null && raw.startsWith('https://')) {
        await launchUrl(Uri.parse(raw), mode: LaunchMode.externalApplication);
      }
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.error?.message ?? '')));
    }
  }

  Future<void> _refreshAttempt() async {
    final id = _attempt?.id;
    if (id == null || id.isEmpty) return;
    final res = await widget.app.repository.getPaymentAttempt(id);
    if (!mounted) return;
    if (res.isSuccess) {
      setState(() => _attempt = res.data);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.data!.isPaid
                ? (widget.app.isArabic
                      ? 'تم تأكيد الدفع بنجاح.'
                      : 'Payment confirmed.')
                : '${widget.app.isArabic ? 'الحالة' : 'Status'}: ${res.data!.state}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'إثبات الدفع ورفع الإيصال' : 'Payment Proof'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_channels.isNotEmpty) ...[
                  Text(
                    isAr ? 'اختر قناة الدفع' : 'Select Payment Channel',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._channels.map(
                    (c) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: RadioListTile<String>(
                        value: c.code,
                        groupValue: _channel?.code,
                        onChanged: (_) => setState(() {
                          _channel = c;
                          _bank = c.bankAccounts.isNotEmpty
                              ? c.bankAccounts.first
                              : null;
                        }),
                        title: Text(c.name),
                      ),
                    ),
                  ),
                ],
                if (_channel?.bankAccounts.isNotEmpty == true) ...[
                  const SizedBox(height: 12),
                  ..._channel!.bankAccounts.map(
                    (b) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: RadioListTile<String>(
                        value: b.id,
                        groupValue: _bank?.id,
                        onChanged: (_) => setState(() => _bank = b),
                        title: Text(b.bankName),
                        subtitle: Text(
                          '${b.accountHolder}\n${b.accountNumber}',
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _refCtrl,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'رقم الحوالة / المرجع'
                        : 'Transfer Reference',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickReceipt,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(
                    _fileName ??
                        (isAr ? 'اختيار صورة الإيصال' : 'Choose Receipt Image'),
                  ),
                ),
                if (_filePath != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(_filePath!),
                      height: 190,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _submitting ? null : _upload,
                  child: Text(isAr ? 'رفع إشعار التحويل' : 'Upload Receipt'),
                ),
                const Divider(height: 32),
                OutlinedButton.icon(
                  onPressed: _submitting ? null : _startHosted,
                  icon: const Icon(
                    Icons.credit_card_rounded,
                    color: AppColors.brandBlue,
                  ),
                  label: Text(
                    isAr ? 'بدء الدفع الإلكتروني' : 'Start Online Payment',
                  ),
                ),
                if (_attempt != null) ...[
                  const SizedBox(height: 10),
                  Card(
                    child: ListTile(
                      title: Text(
                        '${isAr ? 'حالة الدفع' : 'Payment State'}: ${_attempt!.state}',
                      ),
                      trailing: IconButton(
                        tooltip: isAr ? 'تحديث الحالة' : 'Refresh status',
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: _refreshAttempt,
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
