import 'package:intl/intl.dart' show DateFormat, NumberFormat;

String? resolveRihlaMediaUrl(String? rawPath, {String? apiBaseUrl}) {
  final path = rawPath?.trim() ?? '';
  if (path.isEmpty) return null;
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return path;
  }
  final base = (apiBaseUrl ??
          const String.fromEnvironment(
            'RIHLA_API_BASE_URL',
            defaultValue: 'http://100.88.166.4:8081/rihla-site/api/v1/index.php',
          ))
      .trim();
  final lower = base.toLowerCase();
  final apiIdx = lower.indexOf('/api/');
  var siteRoot = apiIdx > 0
      ? base.substring(0, apiIdx + 1)
      : (lower.contains('index.php') ? base.substring(0, lower.indexOf('index.php')) : base);
  if (!siteRoot.endsWith('/')) siteRoot = '$siteRoot/';

  final cleanPath = path.replaceFirst(RegExp(r'^/+'), '');
  if (cleanPath.isEmpty) return null;
  if (path.startsWith('/')) {
    final uri = Uri.tryParse(siteRoot);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      final origin = uri.hasPort ? '${uri.scheme}://${uri.host}:${uri.port}' : '${uri.scheme}://${uri.host}';
      final subpath = uri.path.replaceAll(RegExp(r'^/+|/+$'), '');
      if (subpath.isNotEmpty && !cleanPath.toLowerCase().startsWith('${subpath.toLowerCase()}/')) {
        return '$siteRoot$cleanPath';
      }
      return '$origin/$cleanPath';
    }
  }
  return '$siteRoot$cleanPath';
}

List<Map<String, dynamic>> extractMapList(
  dynamic payload, {
  List<String> keys = const ['items'],
}) {
  if (payload is List) {
    return payload
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
  if (payload is Map) {
    for (final key in keys) {
      final candidate = payload[key];
      if (candidate is List) {
        return candidate
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
  }
  return const [];
}

class Country {
  Country({
    required this.id,
    required this.name,
    this.code = '',
    this.phoneCode = '',
  });

  final int id;
  final String name;
  final String code;
  final String phoneCode;

  factory Country.fromJson(Map<String, dynamic> j) => Country(
        id: int.tryParse('${j['id'] ?? 0}') ?? 0,
        name: '${j['name_ar'] ?? j['name'] ?? j['title'] ?? ''}',
        code: '${j['code'] ?? j['iso_code'] ?? ''}',
        phoneCode: '${j['phone_code'] ?? j['dial_code'] ?? ''}',
      );

  @override
  bool operator ==(Object other) => other is Country && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class City {
  City(this.id, this.name, {this.countryId});

  final int id;
  final String name;
  final int? countryId;

  factory City.fromJson(Map<String, dynamic> j) => City(
        int.tryParse('${j['id'] ?? 0}') ?? 0,
        '${j['name_ar'] ?? j['name'] ?? ''}',
        countryId: j['country_id'] != null
            ? int.tryParse('${j['country_id']}')
            : null,
      );

  @override
  bool operator ==(Object other) => other is City && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class TripSegmentOption {
  TripSegmentOption({
    required this.id,
    required this.label,
    required this.price,
    this.departureAt = '',
    this.arrivalAt = '',
  });

  final String id;
  final String label;
  final String price;
  final String departureAt;
  final String arrivalAt;

  factory TripSegmentOption.fromJson(Map<String, dynamic> j) {
    final from = '${j['origin_city_name'] ?? j['from_city_name'] ?? ''}';
    final to = '${j['destination_city_name'] ?? j['to_city_name'] ?? ''}';
    final customLabel = '${j['label'] ?? j['title'] ?? ''}';
    final computedLabel = customLabel.trim().isNotEmpty
        ? customLabel
        : (from.isNotEmpty && to.isNotEmpty ? '$from ← $to' : 'المقطع ${j['id'] ?? ''}');
    return TripSegmentOption(
      id: '${j['id'] ?? j['segment_id'] ?? ''}',
      label: computedLabel,
      price: '${j['price'] ?? j['amount'] ?? ''}',
      departureAt: '${j['departure_at'] ?? j['departure_time'] ?? ''}',
      arrivalAt: '${j['arrival_at'] ?? j['arrival_time'] ?? ''}',
    );
  }
}

class Trip {
  Trip(this.id, this.data);

  final int id;
  final Map<String, dynamic> data;

  factory Trip.fromJson(Map<String, dynamic> j) =>
      Trip(int.tryParse('${j['id'] ?? 0}') ?? 0, Map<String, dynamic>.from(j));

  String get company => '${data['company_name'] ?? 'شركة النقل'}';
  String get tripNumber => '${data['trip_number'] ?? ''}';
  String get busType {
    final raw = '${data['bus_type'] ?? data['bus_class_label'] ?? ''}'.trim();
    if (raw.isEmpty) return '';
    final norm = raw.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    switch (norm) {
      case 'tourist':
      case 'touristic':
      case 'tourism':
      case 'coach':
      case 'سياحي':
        return 'سياحي';
      case 'economy':
      case 'economic':
      case 'eco':
      case 'standard':
      case 'regular':
      case 'normal':
      case 'اقتصادي':
      case 'إقتصادي':
        return 'إقتصادي';
      case 'vip':
        return 'VIP';
      case 'luxury':
      case 'deluxe':
      case 'premium':
      case 'first_class':
      case 'first':
      case 'royal':
        return 'فاخر';
      case 'business':
      case 'executive':
        return 'رجال أعمال';
      case 'sleeper':
        return 'نوم';
      case 'express':
        return 'سريع';
      case 'minibus':
      case 'mini_bus':
      case 'microbus':
      case 'van':
        return 'ميني باص';
      case 'family':
      case 'families':
        return 'عائلي';
      default:
        return raw;
    }
  }
  String get origin =>
      '${data['origin_name'] ?? data['origin_city_name'] ?? ''}';
  String get destination =>
      '${data['destination_name'] ?? data['destination_city_name'] ?? ''}';
  String get attendanceTime => '${data['attendance_time'] ?? ''}'.trim();
  String get departureAt =>
      '${data['departure_at'] ?? data['departure_time'] ?? ''}'.trim();
  String get arrivalAt =>
      '${data['arrival_at'] ?? data['arrival_time'] ?? ''}'.trim();
  int get availableSeats =>
      int.tryParse('${data['available_seats'] ?? 0}') ?? 0;
  int get totalSeats {
    final total = int.tryParse('${data['total_seats'] ?? data['seat_count'] ?? availableSeats}') ?? availableSeats;
    return total < availableSeats ? availableSeats : total;
  }

  String get routeTypeLabel {
    final raw = '${data['route_type'] ?? data['journey_type'] ?? ''}'.trim().toLowerCase();
    if (raw == 'direct') return 'مباشر';
    if (raw == 'indirect' || raw == 'non_direct' || raw == 'transit' || raw == 'stopover') {
      return 'غير مباشر';
    }
    return raw.isNotEmpty ? '${data['route_type'] ?? data['journey_type']}' : 'غير مباشر';
  }

  String get ratingLabel {
    final rating = double.tryParse('${data['rating'] ?? ''}');
    final count = int.tryParse('${data['rating_count'] ?? 0}') ?? 0;
    if (rating == null || rating <= 0 || count <= 0) {
      return 'لا توجد تقييمات بعد';
    }
    final formatted = rating % 1 == 0 ? '${rating.toInt()}' : rating.toStringAsFixed(1);
    return '$formatted ($count)';
  }

  String? logoUrl({String? apiBaseUrl}) =>
      resolveRihlaMediaUrl('${data['logo_path'] ?? data['carrier_logo_url'] ?? ''}', apiBaseUrl: apiBaseUrl);

  List<String> galleryUrls({String? apiBaseUrl}) {
    final urls = <String>[];
    String? extractRawPath(dynamic raw) {
      if (raw == null) return null;
      if (raw is String) return raw;
      if (raw is Map) {
        const keys = [
          'url',
          'image_url',
          'full_url',
          'src',
          'media_url',
          'image_path',
          'path',
          'file_path',
          'image',
          'thumbnail_url',
          'thumb_url',
        ];
        for (final k in keys) {
          final v = raw[k];
          if (v is String && v.trim().isNotEmpty) return v;
        }
        for (final v in raw.values) {
          if (v is String && (v.contains('/') || v.contains('.'))) {
            return v;
          }
        }
        return null;
      }
      return raw.toString();
    }

    void addPath(dynamic raw) {
      final resolved = resolveRihlaMediaUrl(extractRawPath(raw), apiBaseUrl: apiBaseUrl);
      if (resolved != null && !urls.contains(resolved)) {
        urls.add(resolved);
      }
    }

    final rawGallery = data['gallery_images'];
    if (rawGallery is List) {
      for (final item in rawGallery) {
        addPath(item);
      }
    }
    addPath(data['interior_image_path']);
    addPath(data['exterior_image_path']);
    addPath(data['cover_image_path']);
    return urls;
  }

  DateTime? _parseDate(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return null;
    final normalized = clean.contains(' ') ? clean.replaceFirst(' ', 'T') : clean;
    final direct = DateTime.tryParse(normalized);
    if (direct != null) return direct;
    final hm = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(clean);
    if (hm != null) {
      final now = DateTime.now();
      return DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(hm.group(1)!),
        int.parse(hm.group(2)!),
      );
    }
    return null;
  }

  String get formattedDateAr {
    final dt = _parseDate(departureAt);
    if (dt == null) return departureAt.split(' ').first;
    try {
      return DateFormat('EEEE، d MMMM yyyy', 'ar').format(dt);
    } catch (_) {
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    }
  }

  String _format12h(String raw) {
    final dt = _parseDate(raw);
    if (dt == null) return raw.isEmpty ? '--' : raw;
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final hh = hour12.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final suffix = dt.hour >= 12 ? 'مساءً' : 'صباحًا';
    return '$hh:$mm $suffix';
  }

  bool get hasAttendance => attendanceTime.isNotEmpty;
  String get rightTimeTitle => hasAttendance ? 'وقت الحضور' : 'وقت المغادرة';
  String get rightTimeValue => _format12h(hasAttendance ? attendanceTime : departureAt);
  String get leftTimeTitle => hasAttendance ? 'وقت المغادرة' : 'وقت الوصول';
  String get leftTimeValue => _format12h(hasAttendance ? departureAt : (arrivalAt.isNotEmpty ? arrivalAt : departureAt));

  String get waitDurationTitle => hasAttendance ? 'مدة الانتظار' : 'مدة الرحلة';
  String get waitDurationValue {
    final firstRaw = hasAttendance ? attendanceTime : departureAt;
    final secondRaw = hasAttendance ? departureAt : arrivalAt;
    final a = _parseDate(firstRaw);
    final b = _parseDate(secondRaw);
    if (a != null && b != null) {
      final timeOnly = RegExp(r'^\d{1,2}:\d{2}(:\d{2})?$');
      final int mins;
      if (timeOnly.hasMatch(firstRaw.trim()) || timeOnly.hasMatch(secondRaw.trim())) {
        final aMins = a.hour * 60 + a.minute;
        final bMins = b.hour * 60 + b.minute;
        mins = ((bMins - aMins) + 1440) % 1440;
      } else {
        mins = b.difference(a).inMinutes.abs();
      }
      final h = mins ~/ 60;
      final m = mins % 60;
      if (h > 0 && m > 0) return '$h س $m د';
      if (h > 0) return '$h س';
      return '$m د';
    }
    final text = '${data['duration_text'] ?? ''}'.trim();
    return text.isEmpty ? '--' : text;
  }

  String get price {
    final raw = data['amount'] ?? data['price'];
    final currency = '${data['currency_symbol'] ?? data['currency_code'] ?? ''}'.trim();
    if (raw == null) return '-- $currency'.trim();
    final numVal = num.tryParse('$raw');
    if (numVal == null) return '$raw $currency'.trim();
    final formatted = NumberFormat(numVal % 1 == 0 ? '#,##0' : '#,##0.##', 'en_US').format(numVal);
    return currency.isEmpty ? formatted : '$formatted $currency';
  }

  String? get defaultSegmentId {
    final direct = data['segment_id'] ?? data['default_segment_id'];
    if (direct != null && '$direct'.trim().isNotEmpty) {
      return '$direct'.trim();
    }
    final segs = segments;
    if (segs.isNotEmpty && segs.first.id.isNotEmpty) {
      return segs.first.id;
    }
    return null;
  }

  List<TripSegmentOption> get segments {
    final raw = data['segments'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => TripSegmentOption.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  List<Map<String, dynamic>> get stops {
    final raw = data['stops'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  List<String> get amenities {
    final result = <String>[];
    final raw = data['amenities'];
    if (raw is List) {
      result.addAll(
        raw
            .map((e) => e is Map ? '${e['name_ar'] ?? e['name'] ?? ''}' : '$e')
            .where((e) => e.trim().isNotEmpty),
      );
    }
    if (data['is_air_conditioned'] == 1 || data['is_air_conditioned'] == true) result.add('تكييف');
    if (data['has_wifi'] == 1 || data['has_wifi'] == true) result.add('واي فاي');
    if (data['has_usb_charging'] == 1 || data['has_usb_charging'] == true) result.add('شحن USB');
    if (data['has_power_outlet'] == 1 || data['has_power_outlet'] == true) result.add('مقبس كهرباء');
    if (data['has_toilet'] == 1 || data['has_toilet'] == true) result.add('دورة مياه');
    if (data['has_entertainment'] == 1 || data['has_entertainment'] == true) result.add('ترفيه');
    if (data['has_seat_belts'] == 1 || data['has_seat_belts'] == true) result.add('أحزمة أمان');
    return result.toSet().toList();
  }

  List<String> get policies {
    final raw = data['policies'];
    if (raw is List) {
      return raw.map((e) => e is Map ? '${e['text'] ?? e['title'] ?? ''}' : '$e').where((e) => e.trim().isNotEmpty).toList();
    }
    return const [];
  }
}

class SeatItem {
  SeatItem({
    required this.id,
    required this.code,
    required this.status,
    required this.isAvailable,
    this.isBooked = false,
    this.seatType = 'standard',
    this.seatGender,
    this.row = 1,
    this.column = 1,
    this.price,
    String? displayNumber,
  }) : displayNumber = (displayNumber != null && displayNumber.isNotEmpty) ? displayNumber : code;

  final String id;
  final String code;
  final String status;
  final bool isAvailable;
  final bool isBooked;
  final String seatType;
  final String? seatGender;
  final int row;
  final int column;
  final String? price;
  final String displayNumber;

  String get bookingKey => code.isNotEmpty ? code : id;

  bool get isStructural => const {'empty', 'aisle', 'driver', 'door'}.contains(seatType);

  SeatItem copyWith({String? displayNumber}) => SeatItem(
        id: id,
        code: code,
        status: status,
        isAvailable: isAvailable,
        isBooked: isBooked,
        seatType: seatType,
        seatGender: seatGender,
        row: row,
        column: column,
        price: price,
        displayNumber: displayNumber ?? this.displayNumber,
      );

  String get normalizedGender {
    final g = (seatGender ?? '').trim().toLowerCase();
    if (g == 'male' || g == 'm' || g == 'ذكر') return 'male';
    if (g == 'female' || g == 'f' || g == 'أنثى') return 'female';
    return '';
  }

  static int? parseNumericOrder(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return null;
    final sb = StringBuffer();
    for (final rune in trimmed.runes) {
      if (rune >= 0x30 && rune <= 0x39) {
        sb.writeCharCode(rune);
      } else if (rune >= 0x0660 && rune <= 0x0669) {
        sb.writeCharCode(0x30 + (rune - 0x0660));
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        sb.writeCharCode(0x30 + (rune - 0x06F0));
      } else {
        return null;
      }
    }
    return int.tryParse(sb.toString());
  }

  static int _parseColumn(dynamic raw) {
    final clean = '${raw ?? ''}'.trim().toUpperCase();
    final numVal = int.tryParse(clean);
    if (numVal != null && numVal >= 1) return numVal;
    switch (clean) {
      case 'L1':
      case 'LEFT_1':
        return 1;
      case 'L2':
      case 'LEFT_2':
        return 2;
      case 'R1':
      case 'RIGHT_1':
        return 3;
      case 'R2':
      case 'RIGHT_2':
        return 4;
      case 'M':
      case 'MID':
      case 'MIDDLE':
      case 'CENTER':
        return 5;
      default:
        if (clean.isNotEmpty) {
          final code = clean.codeUnitAt(0);
          if (code >= 65 && code <= 90) return code - 65 + 1;
        }
        return 1;
    }
  }

  factory SeatItem.fromJson(Map<String, dynamic> j) {
    final id = '${j['id'] ?? j['seat_id'] ?? j['seat_code'] ?? j['code'] ?? ''}';
    final code = '${j['seat_code'] ?? j['code'] ?? j['seat_number'] ?? id}';
    final status = '${j['status'] ?? ''}'.toLowerCase();
    final bookedRaw = '${j['is_booked'] ?? ''}'.trim().toLowerCase();
    final isBookedFlag = j['is_booked'] == true ||
        j['is_booked'] == 1 ||
        bookedRaw == '1' ||
        bookedRaw == 'true' ||
        status == 'booked' ||
        status == 'reserved' ||
        status == 'occupied';
    final availableFlag = j['seat_is_available'] ?? j['is_available'];
    final availRaw = '${availableFlag ?? ''}'.trim().toLowerCase();
    final blockedStatus = isBookedFlag ||
        status == 'blocked' ||
        status == 'unavailable' ||
        status == 'disabled';
    final explicitlyUnavailable = availableFlag == false ||
        availableFlag == 0 ||
        availRaw == '0' ||
        availRaw == 'false';
    final rawType = '${j['seat_type'] ?? j['type'] ?? 'standard'}'.toLowerCase();
    final isStructural = const {'empty', 'aisle', 'driver', 'door'}.contains(rawType);
    final isAvail = !isStructural && !blockedStatus && !explicitlyUnavailable;
    return SeatItem(
      id: id,
      code: code,
      status: status.isEmpty
          ? (isAvail ? 'available' : (isBookedFlag ? 'booked' : 'unavailable'))
          : status,
      isAvailable: isAvail,
      isBooked: isBookedFlag,
      seatType: rawType,
      seatGender: j['seat_gender']?.toString(),
      row: int.tryParse('${j['seat_row'] ?? j['row'] ?? 1}') ?? 1,
      column: j['column'] != null
          ? (int.tryParse('${j['column']}') ?? 1)
          : _parseColumn(j['column_code']),
      price: j['price']?.toString(),
    );
  }
}

class SeatMapData {
  SeatMapData({
    required this.segmentId,
    required this.seats,
    this.columns = 4,
    this.rows = 1,
    this.aisleAfterColumn,
    this.driverOnLeft = true,
    this.layoutType = 'auto',
    this.numberingMode = 'auto',
    this.totalCapacity,
  });

  final String? segmentId;
  final List<SeatItem> seats;
  final int columns;
  final int rows;
  final int? aisleAfterColumn;
  final bool driverOnLeft;
  final String layoutType;
  final String numberingMode;
  final int? totalCapacity;

  static bool _hasDistinctGrid(List<SeatItem> items, int rowCount) {
    final passengerSeats = items.where((s) => !s.isStructural).toList();
    if (passengerSeats.isEmpty) return false;
    final hasNonTrivial = items.any((s) => s.row > 1 || s.column > 1) || rowCount > 1;
    if (!hasNonTrivial) return false;
    final coords = <String>{};
    for (final s in passengerSeats) {
      if (!coords.add('${s.row}:${s.column}')) return false;
    }
    return true;
  }

  static int _visualColRank(int col, bool usesCenterCol5) =>
      (usesCenterCol5 && col == 5) ? 5 : col * 2;

  static bool _looksLikeCanonical52Grid(Map<int, List<SeatItem>> byRow) {
    if (byRow.length != 13) return false;
    final keys = byRow.keys.toList()..sort();
    if (byRow[keys.first]!.length != 3 || byRow[keys.last]!.length != 5) return false;
    for (var i = 1; i < keys.length - 1; i++) {
      if (byRow[keys[i]]!.length != 4) return false;
    }
    return true;
  }

  static List<SeatItem> normalizeDisplayNumbers(
    List<SeatItem> items, {
    String layoutType = 'auto',
    String numberingMode = 'auto',
    bool driverOnLeft = true,
  }) {
    if (items.isEmpty) return items;
    final passengerIndices = <int>[];
    for (var i = 0; i < items.length; i++) {
      if (!items[i].isStructural) passengerIndices.add(i);
    }
    if (passengerIndices.isEmpty) return items;

    final maxNum = passengerIndices.length;
    final seen = <String>{};
    final nums = <int>[];
    var allNumeric = true;
    var needsRenumber = false;

    for (final idx in passengerIndices) {
      final raw = items[idx].code.trim();
      if (raw.isEmpty || !seen.add(raw)) {
        needsRenumber = true;
      }
      final n = SeatItem.parseNumericOrder(raw);
      if (n == null) {
        allNumeric = false;
      } else {
        nums.add(n);
        if (n <= 0 || n > maxNum) {
          needsRenumber = true;
        }
      }
    }
    if (!needsRenumber && allNumeric && nums.toSet().length == maxNum) {
      for (var n = 1; n <= maxNum; n++) {
        if (!nums.contains(n)) {
          needsRenumber = true;
          break;
        }
      }
    }
    final force = numberingMode == 'serpentine' ||
        numberingMode == 'canonical_52' ||
        numberingMode == 'sequential';
    if (numberingMode == 'explicit' && !needsRenumber) {
      return items;
    }
    if (!force && !needsRenumber) {
      return items;
    }

    final maxRow = items.fold<int>(1, (m, s) => s.row > m ? s.row : m);
    final hasGrid = _hasDistinctGrid(items, maxRow);
    final assigned = <int, String>{};

    if (hasGrid) {
      final byRow = <int, List<int>>{};
      for (final idx in passengerIndices) {
        byRow.putIfAbsent(items[idx].row, () => []).add(idx);
      }
      final seatByRow = <int, List<SeatItem>>{
        for (final e in byRow.entries) e.key: e.value.map((i) => items[i]).toList(),
      };
      final stdGridRows = seatByRow.values.where((r) => r.length <= 4).toList();
      final usesCol3AsAisle = stdGridRows.isNotEmpty() &&
          stdGridRows.every((r) => !r.any((s) => s.column == 3)) &&
          stdGridRows.any((r) => r.any((s) => s.column == 5));
      final usesCenterCol5 = !usesCol3AsAisle && seatByRow.values.any(
        (r) => r.length >= 5 && r.any((s) => s.column == 5) && r.any((s) => s.column == 3),
      );
      final isCanonical52 = (numberingMode == 'canonical_52' ||
              (numberingMode == 'auto' &&
                  (layoutType == '52' || layoutType == 'coach_52' || passengerIndices.length == 52))) &&
          _looksLikeCanonical52Grid(seatByRow);

      final sortedRows = byRow.keys.toList()..sort();
      if (isCanonical52) {
        final r1 = byRow[sortedRows.first]!
          ..sort((a, b) => _visualColRank(items[a].column, false).compareTo(_visualColRank(items[b].column, false)));
        final r1Ordered = driverOnLeft ? r1 : r1.reversed.toList();
        for (var i = 0; i < r1Ordered.length; i++) {
          assigned[r1Ordered[i]] = '${i + 1}';
        }
        for (var offset = 0; offset < sortedRows.length - 2; offset++) {
          final r = offset + 2;
          final base = r * 4;
          final entries = byRow[sortedRows[offset + 1]]!
            ..sort((a, b) => _visualColRank(items[a].column, false).compareTo(_visualColRank(items[b].column, false)));
          final labels = driverOnLeft
              ? [base - 1, base - 2, base - 3, base - 4]
              : [base - 4, base - 3, base - 2, base - 1];
          for (var c = 0; c < entries.length; c++) {
            assigned[entries[c]] = '${c < labels.length ? labels[c] : base - c}';
          }
        }
        final lastRow = byRow[sortedRows.last]!
          ..sort((a, b) => _visualColRank(items[a].column, usesCenterCol5)
              .compareTo(_visualColRank(items[b].column, usesCenterCol5)));
        final backLabels = driverOnLeft ? [52, 51, 50, 49, 48] : [48, 49, 50, 51, 52];
        for (var c = 0; c < lastRow.length; c++) {
          assigned[lastRow[c]] = '${c < backLabels.length ? backLabels[c] : 48 + c}';
        }
      } else {
        var seq = 1;
        for (var rIdx = 0; rIdx < sortedRows.length; rIdx++) {
          final entries = byRow[sortedRows[rIdx]]!;
          final isCenterBack = usesCenterCol5 && entries.length >= 5;
          entries.sort((a, b) {
            final cmp = _visualColRank(items[a].column, isCenterBack)
                .compareTo(_visualColRank(items[b].column, isCenterBack));
            return cmp != 0 ? cmp : a.compareTo(b);
          });
          final List<int> ordered;
          if (numberingMode == 'sequential') {
            ordered = driverOnLeft ? entries : entries.reversed.toList();
          } else {
            final rev = driverOnLeft ? rIdx.isOdd : rIdx.isEven;
            ordered = rev ? entries.reversed.toList() : entries;
          }
          for (final idx in ordered) {
            assigned[idx] = '${seq++}';
          }
        }
      }
    } else {
      final sorted = List<int>.from(passengerIndices)
        ..sort((a, b) {
          final na = SeatItem.parseNumericOrder(items[a].code) ?? SeatItem.parseNumericOrder(items[a].id) ?? 1 << 30;
          final nb = SeatItem.parseNumericOrder(items[b].code) ?? SeatItem.parseNumericOrder(items[b].id) ?? 1 << 30;
          return na != nb ? na.compareTo(nb) : a.compareTo(b);
        });
      for (var i = 0; i < sorted.length; i++) {
        assigned[sorted[i]] = '${i + 1}';
      }
    }

    return [
      for (var i = 0; i < items.length; i++)
        assigned.containsKey(i) ? items[i].copyWith(displayNumber: assigned[i]) : items[i],
    ];
  }

  /// Returns coach rows with `null` representing an aisle or empty spacer slot.
  /// Supports 52-seat canonical coach, 32-seat (2+2 and 2+1 serpentine), 1+2, 1+1, and explicit coordinates.
  List<List<SeatItem?>> coachRows() {
    if (seats.isEmpty) return const [];
    final passengerSeats = seats.where((s) => !s.isStructural).toList();
    final hasRowMeta = _hasDistinctGrid(seats, rows);

    final useCanonical52 = !hasRowMeta &&
        passengerSeats.length == 52 &&
        numberingMode != 'serpentine' &&
        numberingMode != 'sequential' &&
        layoutType != '2+1' &&
        layoutType != '1+2' &&
        layoutType != '1+1';

    if (useCanonical52) {
      final byNum = <int, SeatItem>{};
      for (final s in passengerSeats) {
        final n = SeatItem.parseNumericOrder(s.displayNumber) ??
            SeatItem.parseNumericOrder(s.code) ??
            SeatItem.parseNumericOrder(s.id);
        if (n != null && n >= 1 && n <= 52 && !byNum.containsKey(n)) {
          byNum[n] = s;
        }
      }
      if (byNum.length == 52) {
        final out = <List<SeatItem?>>[
          [byNum[1], null, null, byNum[2], byNum[3]],
        ];
        for (var r = 2; r <= 12; r++) {
          final base = r * 4;
          out.add([byNum[base - 1], byNum[base - 2], null, byNum[base - 3], byNum[base - 4]]);
        }
        out.add([byNum[52], byNum[51], byNum[50], byNum[49], byNum[48]]);
        return driverOnLeft ? out : out.map((r) => r.reversed.toList()).toList();
      }
    }

    if (!hasRowMeta) {
      final ordered = List<SeatItem>.from(passengerSeats.isNotEmpty ? passengerSeats : seats)
        ..sort((a, b) {
          final na = SeatItem.parseNumericOrder(a.displayNumber) ?? SeatItem.parseNumericOrder(a.code) ?? 1 << 30;
          final nb = SeatItem.parseNumericOrder(b.displayNumber) ?? SeatItem.parseNumericOrder(b.code) ?? 1 << 30;
          return na.compareTo(nb);
        });
      int leftCount = 2;
      int rightCount = 2;
      if (layoutType == '1+1' || columns == 2 || (aisleAfterColumn == 1 && columns <= 2)) {
        leftCount = 1;
        rightCount = 1;
      } else if (layoutType == '1+2' || (columns == 3 && aisleAfterColumn == 1)) {
        leftCount = 1;
        rightCount = 2;
      } else if (layoutType == '2+1' || columns == 3) {
        leftCount = 2;
        rightCount = 1;
      }
      final perRow = leftCount + rightCount;
      final chunks = <List<SeatItem>>[];
      if (perRow == 4 && ordered.length >= 9 && ordered.length % 4 == 1) {
        for (var i = 0; i < ordered.length - 5; i += 4) {
          chunks.add(ordered.sublist(i, i + 4));
        }
        chunks.add(ordered.sublist(ordered.length - 5));
      } else {
        for (var i = 0; i < ordered.length; i += perRow) {
          final end = (i + perRow <= ordered.length) ? i + perRow : ordered.length;
          chunks.add(ordered.sublist(i, end));
        }
      }

      final useSerpentine = numberingMode != 'sequential';
      final out = <List<SeatItem?>>[];
      for (var rIdx = 0; rIdx < chunks.length; rIdx++) {
        final chunk = chunks[rIdx];
        if (chunk.length == 5 && perRow == 4) {
          final rowSlots = (useSerpentine && rIdx.isOdd)
              ? chunk.reversed.cast<SeatItem?>().toList()
              : chunk.cast<SeatItem?>().toList();
          out.add(driverOnLeft ? rowSlots : rowSlots.reversed.toList());
        } else {
          final slots = List<SeatItem?>.filled(perRow, null);
          if (useSerpentine && rIdx.isOdd) {
            for (var i = 0; i < chunk.length; i++) {
              slots[perRow - 1 - i] = chunk[i];
            }
          } else {
            for (var i = 0; i < chunk.length; i++) {
              slots[i] = chunk[i];
            }
          }
          final logicalRow = <SeatItem?>[
            ...slots.sublist(0, leftCount),
            null,
            ...slots.sublist(leftCount),
          ];
          out.add(driverOnLeft ? logicalRow : logicalRow.reversed.toList());
        }
      }
      return out;
    }

    final maxRow = seats.fold<int>(rows, (m, s) => s.row > m ? s.row : m);
    final maxCol = seats.fold<int>(columns, (m, s) => s.column > m ? s.column : m);
    final byRow = <int, List<SeatItem>>{};
    for (final s in seats) {
      byRow.putIfAbsent(s.row, () => []).add(s);
    }

    final standardRows = byRow.values
        .where((row) => row.where((s) => s.seatType != 'empty' && s.seatType != 'aisle').length <= 4)
        .toList();
    final usesCol3AsAisle = maxCol >= 5 &&
        standardRows.isNotEmpty &&
        standardRows.every((row) => !row.any((s) => s.column == 3 && s.seatType != 'empty' && s.seatType != 'aisle')) &&
        standardRows.any((row) => row.any((s) => s.column == 5));

    final result = <List<SeatItem?>>[];
    for (var r = 1; r <= maxRow; r++) {
      final list = byRow[r];
      if (list == null || list.isEmpty) continue;
      list.sort((a, b) => a.column.compareTo(b.column));
      final visible = list.where((s) => s.seatType != 'empty' && s.seatType != 'aisle').toList();
      final byCol = <int, SeatItem>{for (final s in visible) s.column: s};
      if (visible.length >= 5) {
        if (!usesCol3AsAisle && byCol[5] != null && byCol[3] != null && byCol[4] != null) {
          result.add([byCol[1], byCol[2], byCol[5], byCol[3], byCol[4]]);
        } else {
          result.add(visible.take(5).toList());
        }
        continue;
      }
      if (maxCol == 2 || layoutType == '1+1') {
        result.add([byCol[1], null, byCol[2]]);
      } else if (maxCol == 3) {
        if (aisleAfterColumn == 1 || layoutType == '1+2') {
          result.add([byCol[1], null, byCol[2], byCol[3]]);
        } else {
          result.add([byCol[1], byCol[2], null, byCol[3]]);
        }
      } else if (usesCol3AsAisle) {
        result.add([byCol[1], byCol[2], null, byCol[4], byCol[5]]);
      } else {
        final middle = byCol[5];
        if (middle != null) {
          result.add([byCol[1], byCol[2], middle, byCol[3], byCol[4]]);
        } else {
          final aisleAfter = (aisleAfterColumn ?? 2).clamp(1, maxCol > 1 ? maxCol - 1 : 1);
          final slots = <SeatItem?>[];
          for (var c = 1; c <= (maxCol > 4 ? 4 : maxCol); c++) {
            slots.add(byCol[c]);
            if (c == aisleAfter) slots.add(null);
          }
          result.add(slots);
        }
      }
    }
    return result;
  }

  String describeLayout() {
    final count = seats.where((s) => !s.isStructural).length;
    final built = coachRows();
    String config = '';
    for (final row in built) {
      if (row.contains(null) && row.whereType<SeatItem>().length >= 2) {
        final aisleIdx = row.indexOf(null);
        final left = aisleIdx;
        final right = row.length - aisleIdx - 1;
        config = '$left+$right';
        break;
      }
    }
    return config.isNotEmpty ? '$count مقعداً • توزيع $config' : '$count مقعداً';
  }

  static String _normalizeLayoutType(dynamic raw) {
    final s = '${raw ?? ''}'.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    switch (s) {
      case '52':
      case 'coach_52':
      case '52_seats':
      case 'standard_52':
      case 'coach52':
        return 'coach_52';
      case '2+2':
      case '2_2':
      case 'two_plus_two':
      case '2x2':
        return '2+2';
      case '2+1':
      case '2_1':
      case 'two_plus_one':
      case '2x1':
      case 'vip_2_1':
        return '2+1';
      case '1+2':
      case '1_2':
      case 'one_plus_two':
      case '1x2':
        return '1+2';
      case '1+1':
      case '1_1':
      case 'one_plus_one':
      case '1x1':
        return '1+1';
      default:
        return 'auto';
    }
  }

  factory SeatMapData.fromPayload(dynamic payload, {String? fallbackSegmentId}) {
    final map = payload is Map ? Map<String, dynamic>.from(payload) : <String, dynamic>{};
    final rawSeats = extractMapList(
      payload,
      keys: const ['seats', 'items'],
    );
    final layoutType = _normalizeLayoutType(map['layout_type'] ?? map['bus_layout'] ?? map['layout']);
    final rawMode = '${map['numbering_mode'] ?? ''}'.trim().toLowerCase().replaceAll('-', '_');
    String numberingMode = 'auto';
    if (rawMode == 'serpentine' || rawMode == 'zigzag' || rawMode == 'alternating') {
      numberingMode = 'serpentine';
    } else if (rawMode == 'canonical_52' || rawMode == 'coach_52' || rawMode == 'standard_52') {
      numberingMode = 'canonical_52';
    } else if (rawMode == 'sequential' || rawMode == 'ltr' || rawMode == 'linear') {
      numberingMode = 'sequential';
    } else if (rawMode == 'explicit' || rawMode == 'fixed' || rawMode == 'manual') {
      numberingMode = 'explicit';
    } else if (map['serpentine'] == true) {
      numberingMode = 'serpentine';
    } else if (map['serpentine'] == false) {
      numberingMode = 'sequential';
    }
    final driverOnLeft = map['driver_on_left'] == null ? true : (map['driver_on_left'] == true || '${map['driver_on_left']}' == '1');
    final parsedSeats = normalizeDisplayNumbers(
      rawSeats.map(SeatItem.fromJson).toList(),
      layoutType: layoutType,
      numberingMode: numberingMode,
      driverOnLeft: driverOnLeft,
    );
    final maxRow = parsedSeats.fold<int>(1, (m, s) => s.row > m ? s.row : m);
    final maxCol = parsedSeats.fold<int>(4, (m, s) => s.column > m ? s.column : m);
    var resolvedCols = int.tryParse('${map['columns'] ?? ''}') ?? maxCol;
    if (map['columns'] == null && !_hasDistinctGrid(parsedSeats, int.tryParse('${map['rows'] ?? maxRow}') ?? maxRow)) {
      if (layoutType == '1+1') resolvedCols = 2;
      if (layoutType == '2+1' || layoutType == '1+2') resolvedCols = 3;
      if (layoutType == '2+2' || layoutType == 'coach_52') resolvedCols = 4;
    }
    final aisleAfter = int.tryParse('${map['aisle_after_column'] ?? ''}');
    final totalCap = int.tryParse('${map['total_seats'] ?? map['capacity'] ?? ''}');
    return SeatMapData(
      segmentId: (map['segment_id']?.toString().trim().isNotEmpty == true)
          ? map['segment_id'].toString().trim()
          : fallbackSegmentId,
      seats: parsedSeats,
      columns: resolvedCols,
      rows: int.tryParse('${map['rows'] ?? maxRow}') ?? maxRow,
      aisleAfterColumn: aisleAfter,
      driverOnLeft: driverOnLeft,
      layoutType: layoutType,
      numberingMode: numberingMode,
      totalCapacity: totalCap,
    );
  }
}

class BankAccountOption {
  BankAccountOption({
    required this.id,
    required this.bankName,
    required this.accountNumber,
    this.accountHolder = '',
    this.iban = '',
  });

  final String id;
  final String bankName;
  final String accountNumber;
  final String accountHolder;
  final String iban;

  factory BankAccountOption.fromJson(Map<String, dynamic> j) => BankAccountOption(
        id: '${j['id'] ?? j['bank_id'] ?? j['bank_account_id'] ?? ''}',
        bankName: '${j['name_ar'] ?? j['bank_name_ar'] ?? j['bank_name'] ?? j['name'] ?? ''}',
        accountNumber: '${j['account_number'] ?? ''}',
        accountHolder: '${j['account_name_ar'] ?? j['account_holder'] ?? j['beneficiary_name'] ?? ''}',
        iban: '${j['iban'] ?? ''}',
      );

  @override
  bool operator ==(Object other) => other is BankAccountOption && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class PaymentMethodOption {
  PaymentMethodOption({
    required this.code,
    required this.name,
    this.description = '',
    this.requiresBankAccount = false,
    this.requiresReference = false,
    this.bankAccounts = const [],
  });

  final String code;
  final String name;
  final String description;
  final bool requiresBankAccount;
  final bool requiresReference;
  final List<BankAccountOption> bankAccounts;

  factory PaymentMethodOption.fromJson(Map<String, dynamic> j) {
    final rawBanks = extractMapList(j, keys: const ['bank_accounts', 'banks']);
    final code = '${j['code'] ?? j['channel'] ?? j['id'] ?? ''}';
    return PaymentMethodOption(
      code: code,
      name: '${j['name_ar'] ?? j['name'] ?? j['title'] ?? code}',
      description: '${j['description_ar'] ?? j['description'] ?? ''}',
      requiresBankAccount: j['requires_bank_account'] == true ||
          code.toLowerCase().contains('bank') ||
          rawBanks.isNotEmpty,
      requiresReference: j['requires_transfer_reference'] == true ||
          j['requires_reference'] == true ||
          code.toLowerCase().contains('bank'),
      bankAccounts: rawBanks.map(BankAccountOption.fromJson).toList(),
    );
  }

  @override
  bool operator ==(Object other) => other is PaymentMethodOption && other.code == code;

  @override
  int get hashCode => code.hashCode;

  static bool _flag(dynamic raw) =>
      raw == true || raw == 1 || raw?.toString() == '1' || raw?.toString().toLowerCase() == 'true';

  static List<PaymentMethodOption> parseOptionsPayload(dynamic payload) {
    if (payload is List) {
      return payload
          .whereType<Map>()
          .map((e) => PaymentMethodOption.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (payload is Map) {
      final map = Map<String, dynamic>.from(payload);
      final topBanks = extractMapList(map, keys: const ['banks', 'bank_accounts'])
          .map(BankAccountOption.fromJson)
          .toList();
      final rawMethods = extractMapList(
        map,
        keys: const ['methods', 'channels', 'payment_methods', 'options', 'payment_options', 'items'],
      );
      if (rawMethods.isNotEmpty) {
        return rawMethods.map((m) {
          final parsed = PaymentMethodOption.fromJson(m);
          if (parsed.bankAccounts.isEmpty &&
              topBanks.isNotEmpty &&
              parsed.requiresBankAccount) {
            return PaymentMethodOption(
              code: parsed.code,
              name: parsed.name,
              description: parsed.description,
              requiresBankAccount: true,
              requiresReference: parsed.requiresReference,
              bankAccounts: topBanks,
            );
          }
          return parsed;
        }).toList();
      }

      final settings = map['settings'] is Map ? Map<String, dynamic>.from(map['settings'] as Map) : null;
      final gateway = map['gateway'] is Map ? Map<String, dynamic>.from(map['gateway'] as Map) : null;
      final providers = extractMapList(gateway, keys: const ['providers']);
      final options = <PaymentMethodOption>[];

      final allowBank = settings == null || _flag(settings['allow_bank_transfer']);
      if (allowBank && topBanks.isNotEmpty) {
        options.add(
          PaymentMethodOption(
            code: 'bank_transfer',
            name: 'التحويل البنكي',
            requiresBankAccount: true,
            requiresReference: true,
            bankAccounts: topBanks,
          ),
        );
      }
      if (settings != null && _flag(settings['allow_company_payment'])) {
        options.add(
          PaymentMethodOption(
            code: 'company',
            name: 'الدفع لدى الشركة',
          ),
        );
      }
      if (providers.isNotEmpty) {
        final first = providers.first;
        options.add(
          PaymentMethodOption(
            code: 'gateway',
            name: '${first['display_name_ar'] ?? first['provider_name'] ?? 'الدفع الإلكتروني'}',
            description: '${first['description'] ?? ''}',
          ),
        );
      }
      if (settings != null && _flag(settings['allow_agent_payment'])) {
        options.add(
          PaymentMethodOption(
            code: 'agent',
            name: 'الدفع عبر الوكيل',
          ),
        );
      }
      return options;
    }
    return const [];
  }
}

class BookingItem {
  BookingItem(this.raw);

  final Map<String, dynamic> raw;

  factory BookingItem.fromJson(Map<String, dynamic> j) =>
      BookingItem(Map<String, dynamic>.from(j));

  String get id => '${raw['id'] ?? raw['booking_id'] ?? ''}';
  String get bookingNumber =>
      '${raw['booking_number'] ?? raw['reference'] ?? id}';
  String get status => '${raw['status'] ?? 'pending'}'.toLowerCase();
  String get statusLabel => '${raw['status_label'] ?? _arabicStatus(status)}';
  String get routeTitle {
    final summary = raw['route_name'] ?? raw['route_summary'];
    if (summary != null && '$summary'.trim().isNotEmpty) return '$summary';
    final from = '${raw['origin_city_name'] ?? ''}';
    final to = '${raw['destination_city_name'] ?? ''}';
    if (from.isNotEmpty && to.isNotEmpty) return '$from ← $to';
    return 'حجز رقم $bookingNumber';
  }

  String get departureAt =>
      '${raw['departure_at'] ?? raw['departure_time'] ?? ''}';
  String get totalAmount =>
      '${raw['total_amount'] ?? raw['amount'] ?? '--'} ${raw['currency_symbol'] ?? raw['currency_code'] ?? ''}'
          .trim();

  static String _arabicStatus(String s) {
    switch (s) {
      case 'confirmed':
      case 'paid':
        return 'مؤكد';
      case 'cancelled':
      case 'canceled':
        return 'ملغي';
      case 'completed':
        return 'مكتمل';
      default:
        return 'قيد المراجعة';
    }
  }
}

class TicketItem {
  TicketItem(this.raw);

  final Map<String, dynamic> raw;

  factory TicketItem.fromJson(Map<String, dynamic> j) =>
      TicketItem(Map<String, dynamic>.from(j));

  String get id => '${raw['id'] ?? ''}';
  String get ticketNumber => '${raw['ticket_number'] ?? id}';
  String get passengerName =>
      '${raw['full_name_ar'] ?? raw['passenger_name'] ?? ''}';
  String get seatNumber => '${raw['seat_code'] ?? raw['seat_number'] ?? ''}';
  String get routeSummary => '${raw['route_label'] ?? raw['route_summary'] ?? raw['route_name'] ?? ''}';
  String get departureTime =>
      '${raw['departure_at'] ?? raw['departure_time'] ?? ''}';
  String get qrPayload =>
      '${raw['qr_token'] ?? raw['qr_payload'] ?? raw['qr_code'] ?? ticketNumber}';
}

class NotificationItem {
  NotificationItem(this.raw);

  final Map<String, dynamic> raw;

  factory NotificationItem.fromJson(Map<String, dynamic> j) =>
      NotificationItem(Map<String, dynamic>.from(j));

  String get id => '${raw['id'] ?? ''}';
  String get type => '${raw['type'] ?? ''}'.trim();
  String get title => '${raw['title_ar'] ?? raw['title'] ?? raw['subject'] ?? 'إشعار'}';
  String get body => '${raw['body_ar'] ?? raw['body'] ?? raw['message'] ?? ''}';
  String? get referenceType {
    final v = raw['reference_type']?.toString().trim();
    return (v == null || v.isEmpty || v == 'null') ? null : v;
  }

  String? get referenceId {
    final v = raw['reference_id']?.toString().trim();
    return (v == null || v.isEmpty || v == 'null') ? null : v;
  }

  String get createdAt => '${raw['created_at'] ?? ''}';
  bool get isRead {
    final readAt = raw['read_at']?.toString().trim();
    return raw['is_read'] == true ||
        raw['is_read'] == 1 ||
        '${raw['is_read']}'.trim().toLowerCase() == 'true' ||
        (readAt != null && readAt.isNotEmpty && readAt.toLowerCase() != 'null');
  }

  NotificationItem copyAsRead() {
    final next = Map<String, dynamic>.from(raw);
    next['is_read'] = true;
    next['read_at'] ??= DateTime.now().toIso8601String();
    return NotificationItem(next);
  }
}

class OtpChallenge {
  OtpChallenge({
    required this.challengeId,
    required this.purpose,
    this.maskedDestination = '',
    this.channel = '',
    this.resendAfterSeconds = 60,
    this.message,
  });

  final String challengeId;
  final String purpose; // 'login' | 'registration'
  final String maskedDestination;
  final String channel;
  final int resendAfterSeconds;
  final String? message;

  factory OtpChallenge.fromJson(
    dynamic payload, {
    required String purpose,
    String? message,
  }) {
    final map = payload is Map ? Map<String, dynamic>.from(payload) : <String, dynamic>{};
    final nested = map['challenge'] is Map
        ? Map<String, dynamic>.from(map['challenge'] as Map)
        : map;
    return OtpChallenge(
      challengeId: '${nested['challenge_id'] ?? nested['id'] ?? ''}',
      purpose: purpose,
      maskedDestination: '${nested['masked_destination'] ?? nested['destination'] ?? ''}',
      channel: '${nested['channel'] ?? ''}',
      resendAfterSeconds:
          int.tryParse('${nested['resend_after_seconds'] ?? 60}') ?? 60,
      message: message ?? nested['message']?.toString(),
    );
  }
}

class AppUser {
  AppUser(this.data);

  final Map<String, dynamic> data;

  String get name =>
      '${data['name_ar'] ?? data['full_name_ar'] ?? data['full_name'] ?? 'مستخدم رحلة'}';
  String get email => '${data['email'] ?? ''}';
  String get phone => '${data['phone'] ?? ''}';
  String get phoneCountryCode => '${data['phone_country_code'] ?? '+967'}';
  bool get agent => '${data['agent_id'] ?? ''}' != '';
}
