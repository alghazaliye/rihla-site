import 'package:flutter/material.dart';

import '../../core/config/network_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/models/core_models.dart';

class TripCard extends StatelessWidget {
  const TripCard({
    super.key,
    required this.trip,
    required this.isArabic,
    required this.onTap,
  });

  final TripSummary trip;
  final bool isArabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    final logoUrl = NetworkConfig.resolveMediaUrl(trip.carrierLogoUrl);
    final seatRatio = trip.totalSeats > 0
        ? (trip.availableSeats / trip.totalSeats).clamp(0.0, 1.0)
        : (trip.availableSeats > 0 ? 0.65 : 0.0);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? AppColors.darkOutline : AppColors.lightSurfaceBorder,
        ),
        boxShadow: AppColors.softCardShadow(isDark),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurfaceAlt : AppColors.brandSkyTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: logoUrl != null
                          ? Image.network(
                              logoUrl,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.directions_bus_rounded,
                                color: AppColors.brandBlue,
                              ),
                            )
                          : const Icon(
                              Icons.directions_bus_rounded,
                              color: AppColors.brandBlue,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trip.carrierName.isNotEmpty
                                ? trip.carrierName
                                : (isArabic ? 'شركة نقل' : 'Carrier'),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: scheme.onSurface,
                            ),
                          ),
                          if (trip.busClassLabel != null && trip.busClassLabel!.isNotEmpty)
                            Text(
                              trip.busClassLabel!,
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (trip.rating != null && trip.rating! > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.brandTurquoise.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 15,
                              color: AppColors.brandTurquoise,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              trip.rating!.toStringAsFixed(1),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                color: AppColors.brandTurquoise,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            BookingFormatters.formatShortTime(trip.departureTime),
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            trip.originCityName,
                            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Icon(Icons.arrow_forward_rounded, size: 18, color: scheme.secondary),
                        if (trip.durationText.isNotEmpty)
                          Text(
                            trip.durationText,
                            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
                          ),
                      ],
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            BookingFormatters.formatShortTime(trip.arrivalTime),
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            trip.destinationCityName,
                            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: seatRatio,
                    minHeight: 5,
                    backgroundColor: scheme.outline.withOpacity(0.25),
                    color: trip.availableSeats > 5 ? AppColors.seatSelected : AppColors.warning,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isArabic
                          ? '${trip.availableSeats} مقعد متاح'
                          : '${trip.availableSeats} seats left',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: trip.availableSeats > 0 ? AppColors.success : AppColors.error,
                      ),
                    ),
                    Text(
                      BookingFormatters.formatPrice(trip.priceAmount, trip.currencyCode, isArabic),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                        color: isDark ? scheme.secondary : AppColors.brandNavy,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
