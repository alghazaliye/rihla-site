import 'package:flutter/material.dart';

/// HAYYA NSAFFER brand palette derived from the existing Android theme tokens.
class AppColors {
  AppColors._();

  static const Color brandNavy = Color(0xFF0B2D5D);
  static const Color brandBlue = Color(0xFF007BFF);
  static const Color brandTurquoise = Color(0xFF16B8A6);
  static const Color brandWhite = Color(0xFFFFFFFF);

  // Light Surfaces
  static const Color lightBg = Color(0xFFF3F7FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFE4EEF3);
  static const Color lightText = Color(0xFF0B2239);
  static const Color lightTextMuted = Color(0xFF475B66);
  static const Color lightOutline = Color(0xFFBFD0D9);

  // Dark Midnight-Navy Surfaces
  static const Color darkBg = Color(0xFF0B1221);
  static const Color darkSurface = Color(0xFF141D30);
  static const Color darkSurfaceAlt = Color(0xFF182238);
  static const Color darkText = Color(0xFFF8FAFC);
  static const Color darkTextMuted = Color(0xFF94A3B8);
  static const Color darkOutline = Color(0xFF28354E);
  static const Color darkNavDock = Color(0xFF0E1526);

  // Semantic Status
  static const Color success = Color(0xFF1E8E5A);
  static const Color successSoft = Color(0xFFDDF5E8);
  static const Color warning = Color(0xFFC87A19);
  static const Color warningSoft = Color(0xFFFDF0DC);
  static const Color error = Color(0xFFC63D3D);
  static const Color errorSoft = Color(0xFFFBE4E4);

  // Seat Map Semantic Colors
  static const Color seatAvailable = Color(0xFFE3EFFD);
  static const Color seatSelected = Color(0xFF22C55E);
  static const Color seatBooked = Color(0xFF94A3B8);
  static const Color seatUnavailable = Color(0xFF334155);
  static const Color seatVip = Color(0xFF0F9E8E);
  static const Color seatLadies = Color(0xFFEC4899);
  static const Color seatMale = Color(0xFF007BFF);
  static const Color seatAccessible = Color(0xFF007BFF);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B2D5D), Color(0xFF0D4480), Color(0xFF0E7490)],
  );

  static const LinearGradient primaryButtonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF007BFF), Color(0xFF0B5ED7)],
  );
}
