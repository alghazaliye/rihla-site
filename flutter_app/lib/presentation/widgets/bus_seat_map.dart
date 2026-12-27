import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/booking_models.dart';

class BusSeatMap extends StatelessWidget {
  const BusSeatMap({
    super.key,
    required this.seatMap,
    required this.selectedSeatIds,
    required this.isArabic,
    required this.onToggleSeat,
  });

  final SeatMapData seatMap;
  final Set<String> selectedSeatIds;
  final bool isArabic;
  final ValueChanged<BusSeat> onToggleSeat;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cols = seatMap.columns.clamp(2, 5);

    return Column(
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _legendItem(AppColors.seatAvailable, isArabic ? 'متاح' : 'Available', scheme),
            _legendItem(AppColors.seatSelected, isArabic ? 'مختار' : 'Selected', scheme),
            _legendItem(AppColors.seatBooked, isArabic ? 'محجوز' : 'Booked', scheme),
            _legendItem(AppColors.seatVip, isArabic ? 'مميز' : 'VIP', scheme),
            _legendItem(AppColors.seatLadies, isArabic ? 'للنساء' : 'Ladies', scheme),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withOpacity(0.55),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: scheme.outline.withOpacity(0.5)),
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
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.0,
                ),
                itemCount: seatMap.seats.length,
                itemBuilder: (context, index) {
                  final seat = seatMap.seats[index];
                  if (seat.type == SeatType.aisle || seat.type == SeatType.empty) {
                    return const SizedBox.shrink();
                  }
                  if (seat.type == SeatType.driver) {
                    return const Icon(Icons.airline_seat_recline_normal_rounded);
                  }
                  final isSelected = selectedSeatIds.contains(seat.id);
                  final bg = _seatColor(seat, isSelected);
                  final textColor = seat.status == SeatStatus.available &&
                          !isSelected &&
                          seat.type == SeatType.standard
                      ? const Color(0xFF131B2E)
                      : Colors.white;

                  return Semantics(
                    button: seat.isSelectable,
                    selected: isSelected,
                    label: '${seat.seatNumber}',
                    child: InkWell(
                      onTap: seat.isSelectable ? () => onToggleSeat(seat) : null,
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? Colors.green.shade800
                                : Colors.black.withOpacity(0.12),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            seat.seatNumber,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: textColor,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _seatColor(BusSeat seat, bool isSelected) {
    if (isSelected) return AppColors.seatSelected;
    if (seat.status == SeatStatus.unavailable) return AppColors.seatUnavailable;
    if (seat.status == SeatStatus.reserved) {
      if (seat.occupantGender == 'female') return AppColors.seatLadies;
      if (seat.occupantGender == 'male') return AppColors.seatMale;
      return AppColors.seatBooked;
    }
    return switch (seat.type) {
      SeatType.vip => AppColors.seatVip,
      SeatType.ladies => AppColors.seatLadies,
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
