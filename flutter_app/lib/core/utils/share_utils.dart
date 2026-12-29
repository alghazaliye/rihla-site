import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';

/// Pure builder for the localized booking share text.
///
/// Mirrors the payload the legacy Android app sent through `Intent.ACTION_SEND`
/// (`text/plain`) so shared content stays consistent between both apps.
String buildBookingShareText({
  required bool isArabic,
  required String bookingNumber,
  required String statusLabel,
  required String routeSummary,
  required String departure,
  String carrierName = '',
}) {
  final lines = <String>[
    isArabic ? 'حجز رحلة #$bookingNumber' : 'Rihla Booking #$bookingNumber',
    isArabic ? 'الحالة: $statusLabel' : 'Status: $statusLabel',
    if (carrierName.trim().isNotEmpty)
      isArabic ? 'الشركة: $carrierName' : 'Carrier: $carrierName',
    if (routeSummary.trim().isNotEmpty) routeSummary.trim(),
    if (departure.trim().isNotEmpty) departure.trim(),
  ];
  return lines.join('\n');
}

/// Pure builder for the localized e-ticket share text.
String buildTicketShareText({
  required bool isArabic,
  required String ticketNumber,
  required String passengerName,
  required String seatNumber,
  required String routeSummary,
  required String departure,
  String companyName = '',
}) {
  final lines = <String>[
    isArabic ? 'تذكرة إلكترونية #$ticketNumber' : 'E-Ticket #$ticketNumber',
    if (companyName.trim().isNotEmpty)
      isArabic ? 'الشركة: $companyName' : 'Carrier: $companyName',
    if (passengerName.trim().isNotEmpty)
      isArabic ? 'المسافر: $passengerName' : 'Passenger: $passengerName',
    if (seatNumber.trim().isNotEmpty)
      isArabic ? 'المقعد: $seatNumber' : 'Seat: $seatNumber',
    if (routeSummary.trim().isNotEmpty) routeSummary.trim(),
    if (departure.trim().isNotEmpty) departure.trim(),
  ];
  return lines.join('\n');
}

/// Builds a WhatsApp share URI carrying [text].
Uri whatsAppShareUri(String text) =>
    Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');

/// Builds a `mailto:` share URI carrying [text] with an optional [subject].
Uri mailShareUri(String text, {String subject = ''}) => Uri.parse(
  'mailto:?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(text)}',
);

Future<bool> _safeLaunch(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Opens a compact share sheet (WhatsApp / Email / Copy) for [text].
///
/// Uses only already-bundled capabilities (`url_launcher` + platform clipboard),
/// so no additional native dependency is required.
Future<void> showShareTextSheet(
  BuildContext context, {
  required bool isArabic,
  required String title,
  required String text,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: isArabic
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: Color(0xFF25D366),
            ),
            title: Text(isArabic ? 'مشاركة عبر واتساب' : 'Share via WhatsApp'),
            onTap: () async {
              Navigator.pop(ctx);
              await _safeLaunch(whatsAppShareUri(text));
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.email_outlined,
              color: AppColors.brandBlue,
            ),
            title: Text(
              isArabic ? 'مشاركة عبر البريد الإلكتروني' : 'Share via Email',
            ),
            onTap: () async {
              Navigator.pop(ctx);
              await _safeLaunch(mailShareUri(text, subject: title));
            },
          ),
          ListTile(
            leading: const Icon(Icons.copy_rounded, color: AppColors.brandNavy),
            title: Text(isArabic ? 'نسخ النص' : 'Copy text'),
            onTap: () async {
              Navigator.pop(ctx);
              await Clipboard.setData(ClipboardData(text: text));
            },
          ),
          const SizedBox(height: 6),
        ],
      ),
    ),
  );
}
