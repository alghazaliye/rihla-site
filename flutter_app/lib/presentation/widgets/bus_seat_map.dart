import 'package:flutter/material.dart';

import '../../domain/models/booking_models.dart';
import '../../domain/models/config_models.dart';

/// Website-exact TRS bus seat map ported to Flutter with pure Canvas rendering.
/// Preserves remote `seat_map_*` and `seat_numbering_*` settings as well as
/// static helper APIs used by unit tests (`computeNumberingIndices`, `formatSeatLabel`).
class BusSeatMap extends StatelessWidget {
  const BusSeatMap({
    super.key,
    required this.seatMap,
    required this.selectedSeatIds,
    required this.isArabic,
    required this.onToggleSeat,
    this.settings,
  });

  final SeatMapData seatMap;
  final Set<String> selectedSeatIds;
  final bool isArabic;
  final ValueChanged<BusSeat> onToggleSeat;
  final AppRemoteSettings? settings;

  // Website exact TRS colors (`assets/css/app.css`).
  static const Color _trsStroke = Color(0xFF00539A);
  static const Color _trsAvailable = Color(0xFFDCE9F8);
  static const Color _trsSelected = Color(0xFF22C55E);
  static const Color _trsSelectedText = Color(0xFF04310F);
  static const Color _trsBusy = Color(0xFFC3CCD8);
  static const Color _trsMale = Color(0xFF1F9CF0);
  static const Color _trsFemale = Color(0xFFEF5A94);
  static const Color _trsUnavailable = Color(0xFF5B6672);
  static const Color _trsUnavailableText = Color(0xFFF1F5F9);
  static const Color _trsDarkText = Color(0xFF0B1F2E);
  static const Color _trsShellBorder = Color(0xFFE1E1E1);

  // Exact website seat index templates (`assets/js/app.js`).
  static const List<_TemplateRow> _layout32 = [
    _TemplateRow(left: [0, 1], right: [2]),
    _TemplateRow(left: [5, 4], right: [3]),
    _TemplateRow(left: [8, 7], right: [6]),
    _TemplateRow(left: [10, 9]),
    _TemplateRow(left: [12, 11]),
    _TemplateRow(left: [14, 13], right: [24]),
    _TemplateRow(left: [17, 16], right: [15]),
    _TemplateRow(left: [20, 19], right: [18]),
    _TemplateRow(left: [23, 22], right: [21]),
    _TemplateRow(left: [27, 26], right: [25]),
    _TemplateRow(center: [31, 30, 29, 28]),
  ];

  static const List<_TemplateRow> _layout52 = [
    _TemplateRow(left: [0], right: [1, 2]),
    _TemplateRow(left: [6, 5], right: [4, 3]),
    _TemplateRow(left: [10, 9], right: [8, 7]),
    _TemplateRow(left: [14, 13], right: [12, 11]),
    _TemplateRow(left: [18, 17], right: [16, 15]),
    _TemplateRow(left: [22, 21], right: [20, 19]),
    _TemplateRow(left: [26, 25], right: [24, 23]),
    _TemplateRow(left: [30, 29], right: [28, 27]),
    _TemplateRow(left: [34, 33], right: [32, 31]),
    _TemplateRow(left: [38, 37], right: [36, 35]),
    _TemplateRow(left: [42, 41], right: [40, 39]),
    _TemplateRow(left: [46, 45], right: [44, 43]),
    _TemplateRow(center: [51, 50, 49, 48, 47]),
  ];

  static String toArabicIndicDigits(String input) {
    const western = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var out = input;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(western[i], arabic[i]);
    }
    return out;
  }

  static bool _isStructural(BusSeat seat) =>
      seat.type == SeatType.aisle ||
      seat.type == SeatType.empty ||
      seat.type == SeatType.driver ||
      seat.type == SeatType.door;

  /// Computes sequential seat numbering according to `seat_numbering_order`.
  static Map<String, int> computeNumberingIndices(
    List<BusSeat> seats, {
    String order = 'row_major',
  }) {
    final passengers = seats.where((s) => !_isStructural(s)).toList();
    passengers.sort((a, b) {
      if (order == 'column_major') {
        final colCmp = a.column.compareTo(b.column);
        return colCmp != 0 ? colCmp : a.row.compareTo(b.row);
      }
      final rowCmp = a.row.compareTo(b.row);
      return rowCmp != 0 ? rowCmp : a.column.compareTo(b.column);
    });
    return {for (var i = 0; i < passengers.length; i++) passengers[i].id: i};
  }

  /// Formats the visible label of a single seat using remote `seat_numbering_*` rules.
  static String formatSeatLabel({
    required BusSeat seat,
    required int displayIndex,
    AppRemoteSettings? settings,
  }) {
    final s = settings;
    if (s == null) return seat.seatNumber;
    if (!s.seatNumberingVisible) return '';
    final rowPart = s.seatNumberingShowRowLabel && seat.row > 0
        ? 'R${seat.row}-'
        : '';
    final prefix = s.seatNumberingPrefix;
    final numValue = '${s.seatNumberingStart + displayIndex}';
    final raw = '$rowPart$prefix$numValue';
    return s.seatNumberingFormat == 'arabic' ? toArabicIndicDigits(raw) : raw;
  }

  /// Sort matching website: row ascending, then seatNumber lexicographically.
  List<BusSeat> _sortedPassengerSeats() {
    final list = seatMap.seats.where((s) => !_isStructural(s)).toList();
    list.sort((a, b) {
      final rowCmp = a.row.compareTo(b.row);
      if (rowCmp != 0) return rowCmp;
      return a.seatNumber.compareTo(b.seatNumber);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final cfg = settings;
    final showLegend = cfg?.seatMapShowLegend ?? true;
    final showPrices = cfg?.seatMapShowPrices ?? false;
    final showGender = cfg?.seatMapShowGender ?? true;
    final isLandscape = (cfg?.seatMapOrientation ?? 'portrait') == 'landscape';
    final numberingOrder = cfg?.seatNumberingOrder ?? 'row_major';
    final seqMap = computeNumberingIndices(
      seatMap.seats,
      order: numberingOrder,
    );

    final passengerSeats = _sortedPassengerSeats();
    final template = passengerSeats.length == 32
        ? _layout32
        : passengerSeats.length == 52
        ? _layout52
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showLegend) ...[
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _legendItem(
                _trsAvailable,
                isArabic ? 'متاح' : 'Available',
                scheme,
                bordered: true,
              ),
              if (showGender) ...[
                _legendItem(_trsMale, isArabic ? 'ذكر' : 'Male', scheme),
                _legendItem(_trsFemale, isArabic ? 'أنثى' : 'Female', scheme),
              ],
              _legendItem(_trsBusy, isArabic ? 'محجوز' : 'Booked', scheme),
              _legendItem(
                _trsUnavailable,
                isArabic ? 'غير متاح' : 'Unavailable',
                scheme,
              ),
              _legendItem(
                _trsSelected,
                isArabic ? 'اختيارك' : 'Selected',
                scheme,
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        // Bus Cabin Shell (always LTR inside cabin to match website geometry).
        Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF141D30) : Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(46),
                bottom: Radius.circular(24),
              ),
              border: Border.all(
                color: isDark ? const Color(0xFF28354E) : _trsShellBorder,
                width: 1.5,
              ),
              boxShadow: isDark
                  ? const []
                  : [
                      BoxShadow(
                        color: const Color(0xFF0A2E5C).withOpacity(0.06),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
            ),
            child: Column(
              children: [
                // Cockpit header with right-aligned steering wheel (website layout).
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1A253B)
                              : const Color(0xFFF2F6FC),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isArabic ? 'باب الصعود' : 'Entry Door',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          const SizedBox(
                            width: 44,
                            height: 44,
                            child: CustomPaint(
                              painter: _SteeringWheelPainter(),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isArabic ? 'السائق' : 'Driver',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final maxInnerWidth = constraints.maxWidth;
                    final cabinContent = template != null
                        ? _buildTemplateCabin(
                            template: template,
                            seats: passengerSeats,
                            seqMap: seqMap,
                            showGender: showGender,
                            showPrices: showPrices,
                            maxWidth: maxInnerWidth,
                          )
                        : _buildDynamicCabin(
                            seats: seatMap.seats,
                            seqMap: seqMap,
                            showGender: showGender,
                            showPrices: showPrices,
                            maxWidth: maxInnerWidth,
                            maxCols: (cfg?.seatMapMaxColumns ?? 6).clamp(2, 6),
                          );

                    final needsHorizontalScroll =
                        isLandscape ||
                        (template == null &&
                            seatMap.columns * 56.0 > maxInnerWidth);
                    if (needsHorizontalScroll) {
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: cabinContent,
                      );
                    }
                    return cabinContent;
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTemplateCabin({
    required List<_TemplateRow> template,
    required List<BusSeat> seats,
    required Map<String, int> seqMap,
    required bool showGender,
    required bool showPrices,
    required double maxWidth,
  }) {
    final maxPerRow = seats.length == 52 ? 5 : 4;
    final tileSize = ((maxWidth - 48) / maxPerRow).clamp(48.0, 58.0);
    final aisleWidth = (maxWidth - (tileSize * 4)).clamp(14.0, 44.0);

    return Column(
      children: template.map((row) {
        if (row.center != null) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: row.center!.map((idx) {
                if (idx >= seats.length)
                  return SizedBox(width: tileSize, height: tileSize);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _buildTrsSeatTile(
                    seat: seats[idx],
                    size: tileSize,
                    seqMap: seqMap,
                    showGender: showGender,
                    showPrices: showPrices,
                  ),
                );
              }).toList(),
            ),
          );
        }

        final leftIndices = row.left ?? const [];
        final rightIndices = row.right ?? const [];
        final rightTargetCount = seats.length == 52 ? 2 : 1;
        final isMiddleDoorRow = rightIndices.isEmpty;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Left bank (keep 2-seat width even for single-seat front row on 52-seat coach).
              SizedBox(
                width: tileSize * 2 + 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: leftIndices.map((idx) {
                    if (idx >= seats.length)
                      return SizedBox(width: tileSize, height: tileSize);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: _buildTrsSeatTile(
                        seat: seats[idx],
                        size: tileSize,
                        seqMap: seqMap,
                        showGender: showGender,
                        showPrices: showPrices,
                      ),
                    );
                  }).toList(),
                ),
              ),
              SizedBox(width: aisleWidth),
              // Right bank (keep spacer width when middle-door rows have no right seat).
              SizedBox(
                width:
                    tileSize * rightTargetCount +
                    (rightTargetCount > 1 ? 6 : 2),
                child: isMiddleDoorRow
                    ? Center(
                        child: Text(
                          isArabic ? 'باب' : 'Door',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: rightIndices.map((idx) {
                          if (idx >= seats.length) {
                            return SizedBox(width: tileSize, height: tileSize);
                          }
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 1.5,
                            ),
                            child: _buildTrsSeatTile(
                              seat: seats[idx],
                              size: tileSize,
                              seqMap: seqMap,
                              showGender: showGender,
                              showPrices: showPrices,
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDynamicCabin({
    required List<BusSeat> seats,
    required Map<String, int> seqMap,
    required bool showGender,
    required bool showPrices,
    required double maxWidth,
    required int maxCols,
  }) {
    final cols = seatMap.columns.clamp(2, maxCols);
    final rows = <int, List<BusSeat>>{};
    for (final s in seats) {
      rows.putIfAbsent(s.row, () => []).add(s);
    }
    final sortedKeys = rows.keys.toList()..sort();
    final tileSize = ((maxWidth - (cols * 10)) / cols).clamp(48.0, 60.0);

    return Column(
      children: sortedKeys.map((rowKey) {
        final rowSeats = rows[rowKey]!
          ..sort((a, b) => a.column.compareTo(b.column));
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: rowSeats.map((seat) {
              if (seat.type == SeatType.aisle || seat.type == SeatType.empty) {
                return SizedBox(width: tileSize * 0.55, height: tileSize);
              }
              if (seat.type == SeatType.driver) {
                return SizedBox(
                  width: tileSize,
                  height: tileSize,
                  child: const CustomPaint(painter: _SteeringWheelPainter()),
                );
              }
              if (seat.type == SeatType.door) {
                return SizedBox(
                  width: tileSize,
                  height: tileSize,
                  child: const Center(
                    child: Icon(
                      Icons.sensor_door_outlined,
                      size: 22,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _buildTrsSeatTile(
                  seat: seat,
                  size: tileSize,
                  seqMap: seqMap,
                  showGender: showGender,
                  showPrices: showPrices,
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTrsSeatTile({
    required BusSeat seat,
    required double size,
    required Map<String, int> seqMap,
    required bool showGender,
    required bool showPrices,
  }) {
    final isSelected = selectedSeatIds.contains(seat.id);
    final colors = _resolveColors(seat, isSelected, showGender: showGender);
    final label = formatSeatLabel(
      seat: seat,
      displayIndex: seqMap[seat.id] ?? 0,
      settings: settings,
    );
    final semanticLabel = seat.seatNumber.isNotEmpty ? seat.seatNumber : label;

    return Semantics(
      button: seat.isSelectable,
      selected: isSelected,
      label: semanticLabel,
      child: InkWell(
        onTap: seat.isSelectable ? () => onToggleSeat(seat) : null,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: size < 48 ? 48 : size,
          height: size < 48 ? 48 : size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _TrsSeatPainter(
                    fillColor: colors.fill,
                    strokeColor: colors.stroke,
                    isSelected: isSelected,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (label.isNotEmpty)
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: size >= 52 ? 12.5 : 11,
                          fontWeight: FontWeight.w800,
                          color: colors.text,
                          height: 1.0,
                        ),
                      )
                    else
                      Icon(
                        Icons.event_seat_rounded,
                        size: 16,
                        color: colors.text,
                      ),
                    if (showPrices &&
                        seat.priceAmount != null &&
                        seat.priceAmount! > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          seat.priceAmount!.toStringAsFixed(0),
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            color: colors.text.withOpacity(0.9),
                            height: 1.0,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _SeatPalette _resolveColors(
    BusSeat seat,
    bool isSelected, {
    required bool showGender,
  }) {
    if (isSelected) {
      return const _SeatPalette(
        fill: _trsSelected,
        stroke: Color(0xFF15803D),
        text: _trsSelectedText,
      );
    }
    if (seat.status == SeatStatus.unavailable) {
      return const _SeatPalette(
        fill: _trsUnavailable,
        stroke: Color(0xFF334155),
        text: _trsUnavailableText,
      );
    }
    if (seat.status == SeatStatus.reserved) {
      if (showGender) {
        if (seat.occupantGender == 'female') {
          return const _SeatPalette(
            fill: _trsFemale,
            stroke: Color(0xFFBE185D),
            text: Colors.white,
          );
        }
        if (seat.occupantGender == 'male') {
          return const _SeatPalette(
            fill: _trsMale,
            stroke: Color(0xFF0369A1),
            text: Colors.white,
          );
        }
      }
      return const _SeatPalette(
        fill: _trsBusy,
        stroke: Color(0xFF64748B),
        text: _trsDarkText,
      );
    }
    if (showGender && seat.type == SeatType.ladies) {
      return const _SeatPalette(
        fill: _trsFemale,
        stroke: Color(0xFFBE185D),
        text: Colors.white,
      );
    }
    return const _SeatPalette(
      fill: _trsAvailable,
      stroke: _trsStroke,
      text: _trsDarkText,
    );
  }

  Widget _legendItem(
    Color color,
    String label,
    ColorScheme scheme, {
    bool bordered = false,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: bordered ? Border.all(color: _trsStroke, width: 1.2) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _TemplateRow {
  const _TemplateRow({this.left, this.right, this.center});
  final List<int>? left;
  final List<int>? right;
  final List<int>? center;
}

class _SeatPalette {
  const _SeatPalette({
    required this.fill,
    required this.stroke,
    required this.text,
  });
  final Color fill;
  final Color stroke;
  final Color text;
}

/// Draws the rotated TRS cushion + frame silhouette matching the website bus seat SVG.
class _TrsSeatPainter extends CustomPainter {
  const _TrsSeatPainter({
    required this.fillColor,
    required this.strokeColor,
    required this.isSelected,
  });

  final Color fillColor;
  final Color strokeColor;
  final bool isSelected;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    final framePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = strokeColor
      ..strokeWidth = isSelected ? 2.0 : 1.4
      ..style = PaintingStyle.stroke;

    // Cushion body (rotated 90° CW proportions of 134x148 TRS SVG).
    final cushion = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.08, w * 0.72, h * 0.70),
      Radius.circular(w * 0.14),
    );
    canvas.drawRRect(cushion, fillPaint);
    canvas.drawRRect(cushion, strokePaint);

    // Left armrest.
    final leftArm = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.05, h * 0.22, w * 0.12, h * 0.56),
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(leftArm, framePaint);
    canvas.drawRRect(leftArm, strokePaint);

    // Right armrest.
    final rightArm = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.83, h * 0.22, w * 0.12, h * 0.56),
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(rightArm, framePaint);
    canvas.drawRRect(rightArm, strokePaint);

    // Backrest bar along bottom edge (faces forward toward top of bus).
    final backrest = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.11, h * 0.74, w * 0.78, h * 0.18),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(backrest, framePaint);
    canvas.drawRRect(backrest, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _TrsSeatPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.isSelected != isSelected;
}

/// Draws the website steering wheel indicator (`#202020` rim, `#647A97` spokes).
class _SteeringWheelPainter extends CustomPainter {
  const _SteeringWheelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.shortestSide * 0.44;

    final rimPaint = Paint()
      ..color = const Color(0xFF202020)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.2;
    canvas.drawCircle(Offset(cx, cy), r * 0.85, rimPaint);

    final spokePaint = Paint()
      ..color = const Color(0xFF647A97)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.18
      ..strokeCap = StrokeCap.round;

    // Horizontal crossbar & lower vertical spoke.
    canvas.drawLine(
      Offset(cx - r * 0.78, cy),
      Offset(cx + r * 0.78, cy),
      spokePaint,
    );
    canvas.drawLine(Offset(cx, cy), Offset(cx, cy + r * 0.78), spokePaint);

    final hubPaint = Paint()..color = const Color(0xFF647A97);
    canvas.drawCircle(Offset(cx, cy), r * 0.22, hubPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
