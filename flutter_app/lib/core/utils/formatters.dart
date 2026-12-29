import '../../domain/models/booking_models.dart';

class BookingFormatters {
  BookingFormatters._();

  static String bookingStatusLabel(BookingStatus status, bool isArabic) {
    return switch (status) {
      BookingStatus.pending => isArabic ? 'قيد الانتظار' : 'Pending',
      BookingStatus.confirmed => isArabic ? 'مؤكد' : 'Confirmed',
      BookingStatus.completed => isArabic ? 'مكتمل' : 'Completed',
      BookingStatus.rejected => isArabic ? 'مرفوض' : 'Rejected',
      BookingStatus.cancelled => isArabic ? 'ملغي' : 'Cancelled',
      BookingStatus.expired => isArabic ? 'منتهي الصلاحية' : 'Expired',
      BookingStatus.unknown => isArabic ? 'غير معروف' : 'Unknown',
    };
  }

  static String paymentStatusLabel(String raw, bool isArabic) {
    switch (raw.trim().toLowerCase()) {
      case 'paid':
      case 'completed':
      case 'confirmed':
      case 'succeeded':
        return isArabic ? 'مدفوع' : 'Paid';
      case 'pending':
      case 'awaiting_payment':
      case 'unpaid':
      case 'in_review':
      case 'pending_review':
        return isArabic ? 'بانتظار الدفع' : 'Pending Payment';
      case 'partially_paid':
      case 'partial':
        return isArabic ? 'مدفوع جزئيًا' : 'Partially Paid';
      case 'refunded':
        return isArabic ? 'مسترد' : 'Refunded';
      case 'failed':
      case 'declined':
        return isArabic ? 'فشل الدفع' : 'Payment Failed';
      case 'expired':
        return isArabic ? 'منتهي الصلاحية' : 'Expired';
      case 'cancelled':
      case 'canceled':
        return isArabic ? 'ملغي' : 'Cancelled';
      default:
        return raw.trim();
    }
  }

  static String paymentChannelLabel(String raw, bool isArabic) {
    switch (raw.trim().toLowerCase()) {
      case 'bank_transfer':
      case 'bank':
      case 'transfer':
        return isArabic ? 'تحويل بنكي' : 'Bank Transfer';
      case 'gateway':
      case 'online':
      case 'card':
      case 'moyasar':
      case 'hosted':
        return isArabic ? 'بوابة الدفع الإلكتروني' : 'Online Payment';
      case 'company':
      case 'cash':
      case 'office':
        return isArabic ? 'الدفع لدى الشركة' : 'Pay at Company';
      case 'agent':
      case 'wallet':
        return isArabic ? 'عبر الوكيل' : 'Via Agent';
      default:
        return raw.trim();
    }
  }

  static String ticketStatusLabel(String raw, bool isArabic) {
    switch (raw.trim().toLowerCase()) {
      case 'active':
      case 'issued':
      case 'valid':
      case 'confirmed':
        return isArabic ? 'فعّالة' : 'Active';
      case 'used':
      case 'checked_in':
      case 'boarded':
        return isArabic ? 'مستخدمة' : 'Used';
      case 'cancelled':
      case 'canceled':
        return isArabic ? 'ملغاة' : 'Cancelled';
      case 'void':
      case 'revoked':
        return isArabic ? 'لاغية' : 'Void';
      case 'expired':
        return isArabic ? 'منتهية' : 'Expired';
      default:
        return isArabic ? 'قيد الانتظار' : 'Pending';
    }
  }

  static String formatPrice(double amount, String currencyCode, bool isArabic) {
    final formatted = amount == amount.roundToDouble()
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);
    final label = switch (currencyCode.toUpperCase()) {
      'SAR' => isArabic ? 'ر.س' : 'SAR',
      'YER' => isArabic ? 'ر.ي' : 'YER',
      'USD' => isArabic ? 'دولار' : 'USD',
      _ => currencyCode,
    };
    return '$formatted $label';
  }

  static String formatShortTime(String rawDateTime) {
    final trimmed = rawDateTime.trim();
    if (trimmed.length >= 16 &&
        (trimmed.contains(' ') || trimmed.contains('T'))) {
      final sep = trimmed.contains('T') ? 'T' : ' ';
      final timePart = trimmed.split(sep).last;
      return timePart.length >= 5 ? timePart.substring(0, 5) : timePart;
    }
    return trimmed;
  }

  /// Formats any `HH:mm`, `HH:mm:ss`, or `YYYY-MM-DD HH:mm:ss` timestamp as 12-hour time (`ص`/`م` or `AM`/`PM`).
  static String formatTime12Hour(String rawDateTime, bool isArabic) {
    final clean = rawDateTime.trim();
    if (clean.isEmpty) return '--:--';
    if (isArabic && (clean.contains('ص') || clean.contains('م'))) return clean;
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(clean);
    if (match == null) return clean;
    final hour24 = int.tryParse(match.group(1) ?? '');
    final minute = match.group(2) ?? '00';
    if (hour24 == null) return clean;
    final isPm = hour24 >= 12 || clean.toUpperCase().contains('PM');
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final period = isArabic ? (isPm ? 'م' : 'ص') : (isPm ? 'PM' : 'AM');
    return '$hour12:$minute $period';
  }

  static String formatShortDate(String rawDateTime) {
    final trimmed = rawDateTime.trim();
    return trimmed.length >= 10 ? trimmed.substring(0, 10) : trimmed;
  }

  static String formatTripDate(String rawDateTime, bool isArabic) {
    final clean = formatShortDate(rawDateTime);
    final parsed = DateTime.tryParse(clean);
    if (parsed == null) return clean;
    if (!isArabic) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
    }
    const weekdaysAr = [
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    const monthsAr = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    return '${weekdaysAr[parsed.weekday - 1]}، ${parsed.day} ${monthsAr[parsed.month - 1]} ${parsed.year}';
  }
}
