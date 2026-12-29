import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/booking_models.dart';
import '../../domain/models/config_models.dart';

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
    return {
      for (var i = 0; i < passengers.length; i++) passengers[i].id: i,
    };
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
    final rowPart = s.seatNumberingShowRowLabel && seat.row > 0 ? 'R${seat.row}-' : '';
    final prefix = s.seatNumberingPrefix;
    final numValue = '${s.seatNumberingStart + displayIndex}';
    final raw = '$rowPart$prefix$numValue';
    return s.seatNumberingFormat == 'arabic' ? toArabicIndicDigits(raw) : raw;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cfg = settings;
    final maxCols = (cfg?.seatMapMaxColumns ?? 6).clamp(2, 6);
    final cols = seatMap.columns.clamp(2, maxCols);
    final style = cfg?.seatMapStyle ?? 'grid';
    final template = cfg?.seatMapTemplate ?? 'mobile_compact';
    final isLandscape = (cfg?.seatMapOrientation ?? 'portrait') == 'landscape';
    final showLegend = cfg?.seatMapShowLegend ?? true;
    final showPrices = cfg?.seatMapShowPrices ?? false;
    final showGender = cfg?.seatMapShowGender ?? true;
    final showVehicleShell = (cfg?.seatMapShowVehicleShell ?? false) || template == 'coach_shell';
    final numberingOrder = cfg?.seatNumberingOrder ?? 'row_major';
    final seqMap = computeNumberingIndices(seatMap.seats, order: numberingOrder);

    final spacing = switch (style) {
      'compact' => 6.0,
      'coach' => 12.0,
      _ => 10.0,
    };
    final seatRadius = switch (style) {
      'compact' => 8.0,
      'coach' => 14.0,
      _ => 12.0,
    };
    final containerPadding = switch (template) {
      'web_like' => 20.0,
      'coach_shell' => 18.0,
      _ => 14.0,
    };

    Widget buildSeatTile(BusSeat seat) {
      if (seat.type == SeatType.aisle || seat.type == SeatType.empty) {
        return const SizedBox.shrink();
      }
      if (seat.type == SeatType.driver) {
        return const Center(child: Icon(Icons.airline_seat_recline_normal_rounded));
      }
      if (seat.type == SeatType.door) {
        return Center(
          child: Icon(Icons.sensor_door_outlined, color: scheme.onSurfaceVariant, size: 22),
        );
      }
      final isSelected = selectedSeatIds.contains(seat.id);
      final bg = _seatColor(seat, isSelected, showGender: showGender);
      final textColor = seat.status == SeatStatus.available &&
              !isSelected &&
              seat.type == SeatType.standard
          ? const Color(0xFF131B2E)
          : Colors.white;
      final label = formatSeatLabel(
        seat: seat,
        displayIndex: seqMap[seat.id] ?? 0,
        settings: cfg,
      );
      final semanticLabel = seat.seatNumber.isNotEmpty ? seat.seatNumber : label;

      return Semantics(
        button: seat.isSelectable,
        selected: isSelected,
        label: semanticLabel,
        child: InkWell(
          onTap: seat.isSelectable ? () => onToggleSeat(seat) : null,
          borderRadius: BorderRadius.circular(seatRadius),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(seatRadius),
              border: Border.all(
                color: isSelected
                    ? Colors.green.shade800
                    : Colors.black.withOpacity(0.12),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (label.isNotEmpty)
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: textColor,
                      fontSize: style == 'compact' ? 11.5 : 13,
                    ),
                  )
                else
                  Icon(
                    Icons.event_seat_rounded,
                    size: 18,
                    color: textColor,
                  ),
                if (showPrices && seat.priceAmount != null && seat.priceAmount! > 0)
                  Text(
                    seat.priceAmount!.toStringAsFixed(0),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: textColor.withOpacity(0.88),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    Widget buildGrid() {
      if (isLandscape) {
        final totalSeats = seatMap.seats.length;
        final rowCount = (totalSeats / cols).ceil().clamp(1, 30);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(rowCount, (r) {
              return Padding(
                padding: EdgeInsetsDirectional.only(end: spacing),
                child: Column(
                  children: List.generate(cols, (c) {
                    final idx = r * cols + c;
                    if (idx >= totalSeats) return const SizedBox(width: 48, height: 48);
                    return Padding(
                      padding: EdgeInsets.only(bottom: spacing),
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: buildSeatTile(seatMap.seats[idx]),
                      ),
                    );
                  }),
                ),
              );
            }),
          ),
        );
      }

      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
          childAspectRatio: showPrices ? 0.92 : 1.0,
        ),
        itemCount: seatMap.seats.length,
        itemBuilder: (context, index) => buildSeatTile(seatMap.seats[index]),
      );
    }

    return Column(
      children: [
        if (showLegend) ...[
          Wrap(
            spacing: 14,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _legendItem(AppColors.seatAvailable, isArabic ? 'متاح' : 'Available', scheme),
              _legendItem(AppColors.seatSelected, isArabic ? 'مختار' : 'Selected', scheme),
              _legendItem(AppColors.seatBooked, isArabic ? 'محجوز' : 'Booked', scheme),
              _legendItem(AppColors.seatVip, isArabic ? 'مميز' : 'VIP', scheme),
              if (showGender)
                _legendItem(AppColors.seatLadies, isArabic ? 'للنساء' : 'Ladies', scheme),
            ],
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: EdgeInsets.all(containerPadding),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withOpacity(0.55),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(showVehicleShell ? 42 : 24),
              bottom: Radius.circular(showVehicleShell ? 28 : 24),
            ),
            border: Border.all(
              color: showVehicleShell
                  ? scheme.primary.withOpacity(0.35)
                  : scheme.outline.withOpacity(0.5),
              width: showVehicleShell ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(Icons.directions_bus_filled_rounded, size: 22),
                  Text(
                    isArabic ? 'مقدمة الحافلة (السائق)' : 'Front (Driver)',
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
                  ),
                ],
              ),
              const Divider(height: 24),
              buildGrid(),
            ],
          ),
        ),
      ],
    );
  }

  Color _seatColor(BusSeat seat, bool isSelected, {required bool showGender}) {
    if (isSelected) return AppColors.seatSelected;
    if (seat.status == SeatStatus.unavailable) return AppColors.seatUnavailable;
    if (seat.status == SeatStatus.reserved) {
      if (showGender) {
        if (seat.occupantGender == 'female') return AppColors.seatLadies;
        if (seat.occupantGender == 'male') return AppColors.seatMale;
      }
      return AppColors.seatBooked;
    }
    return switch (seat.type) {
      SeatType.vip => AppColors.seatVip,
      SeatType.ladies => showGender ? AppColors.seatLadies : AppColors.seatAvailable,
      SeatType.accessible => AppColors.seatAccessible,
      _ => AppColors.seatAvailable,
    };
  }

  Widget _legendItem(Color color, String label, ColorScheme scheme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
      ],
    );
  }
}
