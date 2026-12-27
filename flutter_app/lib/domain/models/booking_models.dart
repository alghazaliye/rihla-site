enum SeatStatus { available, reserved, unavailable }

enum SeatType { standard, vip, ladies, accessible, driver, aisle, door, empty }

enum BookingStatus { pending, confirmed, completed, rejected, cancelled, expired, unknown }

class BusSeat {
  const BusSeat({
    required this.id,
    required this.seatNumber,
    required this.row,
    required this.column,
    required this.status,
    required this.type,
    this.occupantGender,
    this.priceAmount,
  });

  final String id;
  final String seatNumber;
  final int row;
  final int column;
  final SeatStatus status;
  final SeatType type;
  final String? occupantGender;
  final double? priceAmount;

  bool get isSelectable =>
      status == SeatStatus.available &&
      type != SeatType.driver &&
      type != SeatType.aisle &&
      type != SeatType.door &&
      type != SeatType.empty;

  factory BusSeat.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] ?? (json['is_available'] == 1 || json['is_available'] == true ? 'available' : 'reserved'))
        .toString()
        .toLowerCase();
    final status = rawStatus == 'available' || rawStatus == 'free'
        ? SeatStatus.available
        : (rawStatus == 'unavailable' || rawStatus == 'blocked'
            ? SeatStatus.unavailable
            : SeatStatus.reserved);
    final rawType = (json['seat_type'] ?? json['type'] ?? 'standard').toString().toLowerCase();
    final type = switch (rawType) {
      'vip' => SeatType.vip,
      'ladies' || 'female' => SeatType.ladies,
      'accessible' => SeatType.accessible,
      'driver' => SeatType.driver,
      'aisle' => SeatType.aisle,
      'door' => SeatType.door,
      'empty' => SeatType.empty,
      _ => SeatType.standard,
    };
    return BusSeat(
      id: (json['id'] ?? json['seat_id'] ?? json['seat_number'] ?? '').toString(),
      seatNumber: (json['seat_number'] ?? json['label'] ?? json['code'] ?? '').toString(),
      row: int.tryParse((json['row_index'] ?? json['row'] ?? '0').toString()) ?? 0,
      column: int.tryParse((json['col_index'] ?? json['column'] ?? '0').toString()) ?? 0,
      status: status,
      type: type,
      occupantGender: json['occupant_gender']?.toString(),
      priceAmount: double.tryParse((json['price'] ?? json['price_amount'] ?? '').toString()),
    );
  }
}

class SeatMapData {
  const SeatMapData({
    required this.tripId,
    required this.segmentId,
    required this.seats,
    this.columns = 4,
    this.currencyCode = 'SAR',
  });

  final String tripId;
  final String? segmentId;
  final int columns;
  final String currencyCode;
  final List<BusSeat> seats;
}

class PassengerFormData {
  PassengerFormData({
    required this.seatId,
    required this.seatNumber,
    this.fullNameAr = '',
    this.gender = 'male',
    this.phoneCountryCode = '+967',
    this.phone = '',
    this.passportNumber = '',
    this.birthDate = '',
    this.nationalityCode = 'YE',
    this.passportImagePath,
    this.consentSave = false,
  });

  final String seatId;
  final String seatNumber;
  String fullNameAr;
  String gender;
  String phoneCountryCode;
  String phone;
  String passportNumber;
  String birthDate;
  String nationalityCode;
  String? passportImagePath;
  bool consentSave;

  Map<String, dynamic> toApiJson() => {
        'seat_id': seatId,
        'seat_number': seatNumber,
        'full_name_ar': fullNameAr.trim(),
        'gender': gender,
        'phone_country_code': phoneCountryCode.trim(),
        'phone': phone.trim(),
        if (passportNumber.trim().isNotEmpty) 'passport_number': passportNumber.trim(),
        if (birthDate.trim().isNotEmpty) 'birth_date': birthDate.trim(),
        if (nationalityCode.trim().isNotEmpty) 'nationality_code': nationalityCode.trim(),
        if (passportImagePath != null && passportImagePath!.isNotEmpty)
          'passport_image_path': passportImagePath,
        'consent_save': consentSave,
      };
}

class SavedPassenger {
  const SavedPassenger({
    required this.id,
    required this.fullNameAr,
    this.gender = 'male',
    this.phoneCountryCode = '+967',
    this.phone = '',
    this.passportNumber = '',
    this.nationalityCode = '',
    this.birthDate = '',
  });

  final String id;
  final String fullNameAr;
  final String gender;
  final String phoneCountryCode;
  final String phone;
  final String passportNumber;
  final String nationalityCode;
  final String birthDate;

  factory SavedPassenger.fromJson(Map<String, dynamic> json) => SavedPassenger(
        id: (json['id'] ?? '').toString(),
        fullNameAr: (json['full_name_ar'] ?? json['full_name'] ?? '').toString(),
        gender: (json['gender'] ?? 'male').toString(),
        phoneCountryCode: (json['phone_country_code'] ?? '+967').toString(),
        phone: (json['phone'] ?? '').toString(),
        passportNumber: (json['passport_number'] ?? '').toString(),
        nationalityCode: (json['nationality_code'] ?? '').toString(),
        birthDate: (json['birth_date'] ?? '').toString(),
      );
}

class PaymentChannelOption {
  const PaymentChannelOption({
    required this.code,
    required this.name,
    this.requiresReceiptUpload = false,
    this.requiresTransferReference = false,
    this.bankAccounts = const [],
  });

  final String code;
  final String name;
  final bool requiresReceiptUpload;
  final bool requiresTransferReference;
  final List<BankAccountOption> bankAccounts;
}

class BankAccountOption {
  const BankAccountOption({
    required this.id,
    required this.bankName,
    required this.accountHolder,
    required this.accountNumber,
    this.iban,
  });

  final String id;
  final String bankName;
  final String accountHolder;
  final String accountNumber;
  final String? iban;
}

class BookingRecord {
  const BookingRecord({
    required this.id,
    required this.bookingNumber,
    required this.status,
    required this.routeSummary,
    required this.departureTime,
    required this.carrierName,
    required this.totalAmount,
    required this.currencyCode,
    this.statusLabel = '',
    this.paymentStatus = '',
    this.paymentChannel = '',
    this.seatNumbers = const [],
    this.passengerNames = const [],
    this.paymentReceiptUrl,
    this.paymentReference,
    this.tickets = const [],
    this.reviewSubmitted = false,
    this.heldUntil,
  });

  final String id;
  final String bookingNumber;
  final BookingStatus status;
  final String statusLabel;
  final String paymentStatus;
  final String paymentChannel;
  final String routeSummary;
  final String departureTime;
  final String carrierName;
  final double totalAmount;
  final String currencyCode;
  final List<String> seatNumbers;
  final List<String> passengerNames;
  final String? paymentReceiptUrl;
  final String? paymentReference;
  final List<TicketRecord> tickets;
  final bool reviewSubmitted;
  final String? heldUntil;

  static BookingStatus parseStatus(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'pending':
      case 'awaiting_payment':
      case 'in_review':
      case 'reserved':
        return BookingStatus.pending;
      case 'confirmed':
      case 'paid':
      case 'approved':
        return BookingStatus.confirmed;
      case 'completed':
      case 'finished':
        return BookingStatus.completed;
      case 'rejected':
      case 'declined':
      case 'failed':
        return BookingStatus.rejected;
      case 'cancelled':
      case 'canceled':
        return BookingStatus.cancelled;
      case 'expired':
        return BookingStatus.expired;
      default:
        return BookingStatus.unknown;
    }
  }

  factory BookingRecord.fromJson(Map<String, dynamic> json) {
    final seatsRaw = json['seats'] ?? json['seat_numbers'];
    final seats = <String>[];
    if (seatsRaw is List) {
      for (final s in seatsRaw) {
        seats.add(s is Map ? (s['seat_number'] ?? s['number'] ?? '').toString() : s.toString());
      }
    }
    final passengersRaw = json['passengers'];
    final passengers = <String>[];
    if (passengersRaw is List) {
      for (final p in passengersRaw) {
        if (p is Map) {
          passengers.add((p['full_name_ar'] ?? p['full_name'] ?? '').toString());
        } else {
          passengers.add(p.toString());
        }
      }
    }
    final ticketsRaw = json['tickets'];
    final tickets = <TicketRecord>[];
    if (ticketsRaw is List) {
      for (final t in ticketsRaw) {
        if (t is Map<String, dynamic>) {
          tickets.add(TicketRecord.fromJson(t));
        }
      }
    }
    final rawStatus = (json['status'] ?? json['booking_status'] ?? '').toString();
    return BookingRecord(
      id: (json['id'] ?? '').toString(),
      bookingNumber: (json['booking_number'] ?? json['reference'] ?? '').toString(),
      status: parseStatus(rawStatus),
      statusLabel: (json['status_label_ar'] ?? rawStatus).toString(),
      paymentStatus: (json['payment_status'] ?? '').toString(),
      paymentChannel: (json['payment_channel'] ?? '').toString(),
      routeSummary: (json['route_summary'] ?? json['route_name'] ?? '').toString(),
      departureTime: (json['departure_at'] ?? json['travel_date'] ?? '').toString(),
      carrierName: (json['company_name'] ?? json['carrier_name'] ?? '').toString(),
      totalAmount: double.tryParse((json['total_amount'] ?? '0').toString()) ?? 0.0,
      currencyCode: (json['currency_code'] ?? 'SAR').toString(),
      seatNumbers: seats.where((e) => e.isNotEmpty).toList(),
      passengerNames: passengers.where((e) => e.isNotEmpty).toList(),
      paymentReceiptUrl: json['receipt_image_path']?.toString(),
      paymentReference: json['reference_number']?.toString(),
      tickets: tickets,
      reviewSubmitted: json['review_submitted'] == true || json['review_submitted'] == 1,
      heldUntil: json['held_until']?.toString(),
    );
  }
}

class TicketRecord {
  const TicketRecord({
    required this.id,
    required this.ticketNumber,
    required this.bookingId,
    required this.passengerName,
    required this.seatNumber,
    required this.routeSummary,
    required this.departureTime,
    this.qrPayload,
    this.status = 'active',
    this.companyName = '',
    this.bookingNumber = '',
  });

  final String id;
  final String ticketNumber;
  final String bookingId;
  final String? qrPayload;
  final String passengerName;
  final String seatNumber;
  final String routeSummary;
  final String departureTime;
  final String status;
  final String companyName;
  final String bookingNumber;

  factory TicketRecord.fromJson(Map<String, dynamic> json) => TicketRecord(
        id: (json['id'] ?? '').toString(),
        ticketNumber: (json['ticket_number'] ?? '').toString(),
        bookingId: (json['booking_id'] ?? '').toString(),
        qrPayload: (json['qr_token'] ?? json['qr_payload'])?.toString(),
        passengerName: (json['passenger_name'] ?? json['full_name_ar'] ?? '').toString(),
        seatNumber: (json['seat_number'] ?? '').toString(),
        routeSummary: (json['route_summary'] ?? json['route_name'] ?? '').toString(),
        departureTime: (json['departure_at'] ?? '').toString(),
        status: (json['ticket_status'] ?? json['status'] ?? 'active').toString(),
        companyName: (json['company_name'] ?? '').toString(),
        bookingNumber: (json['booking_number'] ?? '').toString(),
      );
}

class HostedPaymentAttempt {
  const HostedPaymentAttempt({
    required this.id,
    required this.state,
    this.checkoutUrl,
    this.bookingId = '',
  });

  final String id;
  final String state;
  final String? checkoutUrl;
  final String bookingId;

  bool get isPaid => state.toLowerCase() == 'paid';
}

class FeePolicy {
  const FeePolicy({
    this.cancellationFeePercent = 0.0,
    this.cancellationFreeHours = 24,
    this.changeFeePercent = 0.0,
    this.notes = '',
  });

  final double cancellationFeePercent;
  final int cancellationFreeHours;
  final double changeFeePercent;
  final String notes;

  factory FeePolicy.fromJson(Map<String, dynamic> json) => FeePolicy(
        cancellationFeePercent:
            double.tryParse((json['cancellation_fee_percent'] ?? '0').toString()) ?? 0.0,
        cancellationFreeHours:
            int.tryParse((json['cancellation_free_hours'] ?? '24').toString()) ?? 24,
        changeFeePercent: double.tryParse((json['change_fee_percent'] ?? '0').toString()) ?? 0.0,
        notes: (json['notes_ar'] ?? json['notes'] ?? '').toString(),
      );
}

class BookingRequestRecord {
  const BookingRequestRecord({
    required this.id,
    required this.bookingId,
    required this.requestType,
    required this.status,
    this.reason = '',
    this.adminNotes = '',
    this.createdAt = '',
  });

  final String id;
  final String bookingId;
  final String requestType;
  final String status;
  final String reason;
  final String adminNotes;
  final String createdAt;

  factory BookingRequestRecord.fromJson(Map<String, dynamic> json) => BookingRequestRecord(
        id: (json['id'] ?? '').toString(),
        bookingId: (json['booking_id'] ?? '').toString(),
        requestType: (json['request_type'] ?? '').toString(),
        status: (json['status'] ?? 'pending').toString(),
        reason: (json['reason'] ?? '').toString(),
        adminNotes: (json['admin_notes'] ?? '').toString(),
        createdAt: (json['created_at'] ?? '').toString(),
      );
}
