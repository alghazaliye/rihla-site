import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/core/utils/share_utils.dart';

/// اختبارات حقيقية لبناء نصوص المشاركة وروابط المشاركة (دوال نقية، بلا لمس النظام المالي/الحجوزات).
void main() {
  group('buildBookingShareText', () {
    test('الصيغة العربية تتضمن كل الحقول المذكورة', () {
      final text = buildBookingShareText(
        isArabic: true,
        bookingNumber: 'BK-1001',
        statusLabel: 'مؤكد',
        routeSummary: 'صنعاء ← عدن',
        carrierName: 'شركة النقل',
        departure: '2026-12-28 10:30',
      );
      expect(text, contains('حجز رحلة #BK-1001'));
      expect(text, contains('الحالة: مؤكد'));
      expect(text, contains('الشركة: شركة النقل'));
      expect(text, contains('صنعاء ← عدن'));
      expect(text, contains('2026-12-28 10:30'));
    });

    test('الصيغة الإنجليزية تستخدم التسميات الإنجليزية', () {
      final text = buildBookingShareText(
        isArabic: false,
        bookingNumber: 'BK-2002',
        statusLabel: 'Confirmed',
        routeSummary: 'Sanaa → Aden',
        departure: '2026-12-28 10:30',
      );
      expect(text, contains('Rihla Booking #BK-2002'));
      expect(text, contains('Status: Confirmed'));
      expect(text, isNot(contains('حجز')));
    });

    test('تُحذف الأسطر الفارغة (الشركة/المسار الغائبة)', () {
      final text = buildBookingShareText(
        isArabic: true,
        bookingNumber: 'BK-3',
        statusLabel: 'معلق',
        routeSummary: '   ',
        carrierName: '',
        departure: '',
      );
      final lines = text.split('\n');
      expect(lines.length, 2);
      expect(text, isNot(contains('الشركة')));
      expect(text, isNot(contains('\n\n')));
    });
  });

  group('buildTicketShareText', () {
    test('يشمل رقم التذكرة والمسافر والمقعد والشركة', () {
      final text = buildTicketShareText(
        isArabic: true,
        ticketNumber: 'T-900',
        passengerName: 'أحمد',
        seatNumber: '12A',
        routeSummary: 'صنعاء ← تعز',
        companyName: 'هيا',
        departure: '2026-12-28 08:00',
      );
      expect(text, contains('تذكرة إلكترونية #T-900'));
      expect(text, contains('المسافر: أحمد'));
      expect(text, contains('المقعد: 12A'));
      expect(text, contains('الشركة: هيا'));
      expect(text, contains('صنعاء ← تعز'));
    });

    test('الإنجليزية: يتخطى الحقول الفارغة', () {
      final text = buildTicketShareText(
        isArabic: false,
        ticketNumber: 'T-1',
        passengerName: '',
        seatNumber: '5',
        routeSummary: '',
        departure: '',
      );
      expect(text, contains('E-Ticket #T-1'));
      expect(text, contains('Seat: 5'));
      expect(text, isNot(contains('Passenger')));
      expect(text.split('\n').length, 2);
    });
  });

  group('روابط المشاركة', () {
    test('whatsAppShareUri يرمّز النص ويستخدم wa.me', () {
      final uri = whatsAppShareUri('حجز #1\nسطر ثانٍ');
      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.queryParameters['text'], 'حجز #1\nسطر ثانٍ');
      expect(uri.toString(), contains('wa.me/?text='));
    });

    test('mailShareUri يبني mailto مع الترميز', () {
      final uri = mailShareUri('المحتوى', subject: 'مشاركة التذكرة');
      expect(uri.scheme, 'mailto');
      expect(uri.queryParameters['subject'], 'مشاركة التذكرة');
      expect(uri.queryParameters['body'], 'المحتوى');
    });
  });
}
