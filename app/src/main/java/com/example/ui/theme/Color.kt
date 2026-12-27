package com.example.ui.theme

import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color

// HAYYA NSAFFER Brand & Liquid Glass Identity Palette
// Brand tokens: Navy #0B2D5D, Blue #007BFF, Turquoise #16B8A6, White #FFFFFF
val BrandNavy = Color(0xFF0B2D5D)
val BrandBlue = Color(0xFF007BFF)
val BrandTurquoise = Color(0xFF16B8A6)
val BrandWhite = Color(0xFFFFFFFF)

val RihlaPrimary = BrandNavy                    // Brand Navy (#0B2D5D)
val RihlaOnPrimary = Color(0xFFFFFFFF)
val RihlaPrimaryContainer = Color(0xFFD6E4F7)
val RihlaOnPrimaryContainer = Color(0xFF081F42)

val RihlaBlueAccent = BrandBlue                 // Brand Blue (#007BFF)
val RihlaSecondary = BrandBlue
val RihlaOnSecondary = Color(0xFFFFFFFF)
val RihlaSecondaryContainer = Color(0xFFD6E9FF)
val RihlaOnSecondaryContainer = Color(0xFF052C55)

val RihlaTertiary = BrandTurquoise              // Brand Turquoise (#16B8A6)
val RihlaOnTertiary = Color(0xFFFFFFFF)
val RihlaTertiaryContainer = Color(0xFFD8F5F1)
val RihlaOnTertiaryContainer = Color(0xFF06403A)

val RihlaBackground = Color(0xFFF3F7FA)       // Requested Light Background (#F3F7FA)
val RihlaOnBackground = Color(0xFF0B2239)
val RihlaSurface = Color(0xFFFFFFFF)
val RihlaOnSurface = Color(0xFF0B2239)
val RihlaSurfaceVariant = Color(0xFFE4EEF3)
val RihlaOnSurfaceVariant = Color(0xFF475B66)
val RihlaOutline = Color(0xFFBFD0D9)
val RihlaOutlineVariant = Color(0xFFD9E5EC)

// Dark Theme Palette (Website Midnight-Navy Design)
val RihlaDarkPrimary = Color(0xFF3399FF)
val RihlaDarkOnPrimary = Color(0xFFFFFFFF)
val RihlaDarkPrimaryContainer = Color(0xFF0B2D5D)
val RihlaDarkOnPrimaryContainer = Color(0xFFD6EAFF)
val RihlaDarkSecondary = Color(0xFF5CADFF)
val RihlaDarkOnSecondary = Color(0xFF042238)
val RihlaDarkSecondaryContainer = Color(0xFF0B2D5D)
val RihlaDarkOnSecondaryContainer = Color(0xFFD6ECFB)
val RihlaDarkTertiary = Color(0xFF2DD4BF)
val RihlaDarkOnTertiary = Color(0xFF04302B)
val RihlaDarkTertiaryContainer = Color(0xFF0B3B37)
val RihlaDarkOnTertiaryContainer = Color(0xFF7BE8DB)
val RihlaDarkBackground = Color(0xFF0B1221)
val RihlaDarkSurface = Color(0xFF141D30)
val RihlaDarkSurfaceVariant = Color(0xFF182238)
val RihlaDarkOnBackground = Color(0xFFF8FAFC)
val RihlaDarkOnSurface = Color(0xFFF8FAFC)
val RihlaDarkOnSurfaceVariant = Color(0xFF94A3B8)
val RihlaDarkOutline = Color(0xFF28354E)
val RihlaDarkOutlineVariant = Color(0xFF1E293B)

// Semantic Status & Seat Type Colors
val RihlaSuccess = Color(0xFF1E8E5A)
val RihlaSuccessContainer = Color(0xFFDDF5E8)
val RihlaWarning = Color(0xFFC87A19)
val RihlaWarningContainer = Color(0xFFFDF0DC)
val RihlaError = Color(0xFFC63D3D)
val RihlaErrorContainer = Color(0xFFFBE4E4)

val SeatLadiesColor = Color(0xFF9C3D7A)
val SeatLadiesContainer = Color(0xFFF8E3F0)
val SeatAccessibleColor = Color(0xFF007BFF)
val SeatAccessibleContainer = Color(0xFFE0ECFF)
val SeatVipColor = Color(0xFF0F9E8E)
val SeatVipContainer = Color(0xFFD8F5F1)

@Immutable
data class RihlaSemanticColors(
    val success: Color = RihlaSuccess,
    val successContainer: Color = RihlaSuccessContainer,
    val warning: Color = RihlaWarning,
    val warningContainer: Color = RihlaWarningContainer,
    val error: Color = RihlaError,
    val errorContainer: Color = RihlaErrorContainer,
    val seatLadies: Color = SeatLadiesColor,
    val seatLadiesContainer: Color = SeatLadiesContainer,
    val seatAccessible: Color = SeatAccessibleColor,
    val seatAccessibleContainer: Color = SeatAccessibleContainer,
    val seatVip: Color = SeatVipColor,
    val seatVipContainer: Color = SeatVipContainer,
    val qrSurface: Color = Color(0xFFFFFFFF),
    val qrInk: Color = Color(0xFF11181A),
    val heroScrimTop: Color = Color(0x28081422),
    val heroScrimBottom: Color = Color(0xDB0B1221),
    val heroText: Color = Color(0xFFFFFFFF),
    val brandTeal: Color = BrandTurquoise,
    val brandBlue: Color = BrandBlue,
    val glassSurface: Color = Color(0xCCFFFFFF),
    val glassSurfaceElevated: Color = Color(0xEBFFFFFF),
    val glassFieldBg: Color = Color(0xB8EEF5F9),
    val glassBorder: Color = Color(0x99FFFFFF),
    val glassStrokeSubtle: Color = Color(0x260B2D5D),
    val ambientGlowTeal: Color = Color(0x2216B8A6),
    val ambientGlowBlue: Color = Color(0x20007BFF),
    val navDockSurface: Color = Color(0xFF0E1526),
    val navDockBorder: Color = Color(0xFF22304A),
    val tripCardSurface: Color = Color(0xFF141D30),
    val tripCardInnerSurface: Color = Color(0xFF182238),
    val tripCardBorder: Color = Color(0xFF263450),
    val tripCardTextPrimary: Color = Color(0xFFFFFFFF),
    val tripCardTextMuted: Color = Color(0xFF94A3B8),
    val tripCardAmberBadgeBg: Color = Color(0xCC0B2D5D),
    val tripCardAmberBadgeBorder: Color = Color(0xFF16B8A6),
    val tripCardAmberBadgeText: Color = Color(0xFF7BE8DB),
    val tripCardGoldStart: Color = Color(0xFF007BFF),
    val tripCardGoldEnd: Color = Color(0xFF0B2D5D),
    val tripCardElectricBlue: Color = Color(0xFF007BFF),
    val tripCardElectricBlueEnd: Color = Color(0xFF0063CC),
    val tripCardCyanAccent: Color = Color(0xFF16B8A6),
    val tripCardSeatsGreen: Color = Color(0xFF22C55E),
    val tripCardSeatsTrack: Color = Color(0xFF1F2D47),
    val tripCardHeaderPillBg: Color = Color(0xFF1B273F),
    val seatCanvasBg: Color = Color(0xFF0B1221),
    val seatBusChassis: Color = Color(0xFF1E2534),
    val seatBusBorder: Color = Color(0xFF2E3950),
    val seatAvailableFill: Color = Color(0xFFE3EFFD),
    val seatAvailableBorder: Color = Color(0xFF3E5B88),
    val seatAvailableText: Color = Color(0xFF131B2E),
    val seatMaleFill: Color = Color(0xFF007BFF),
    val seatMaleBorder: Color = Color(0xFF0063CC),
    val seatFemaleFill: Color = Color(0xFFEC4899),
    val seatFemaleBorder: Color = Color(0xFFBE185D),
    val seatBookedFill: Color = Color(0xFF94A3B8),
    val seatBookedBorder: Color = Color(0xFF64748B),
    val seatUnavailableFill: Color = Color(0xFF334155),
    val seatUnavailableBorder: Color = Color(0xFF475569),
    val seatSelectedFill: Color = Color(0xFF22C55E),
    val seatSelectedBorder: Color = Color(0xFF16A34A),
    val formFieldBg: Color = Color(0xFF101829),
    val formFieldBorder: Color = Color(0xFF28354E),
    val formRequiredRed: Color = Color(0xFFEF4444),
    val isDarkPalette: Boolean = true,
)

val LocalRihlaSemanticColors = staticCompositionLocalOf { RihlaSemanticColors() }
