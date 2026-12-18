package com.example.ui.theme

import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color

// Rihla Brand & Liquid Glass Identity Palette
val RihlaPrimary = Color(0xFF075D66)          // Requested Petroleum Teal (#075D66)
val RihlaOnPrimary = Color(0xFFFFFFFF)
val RihlaPrimaryContainer = Color(0xFFCDE9EC)
val RihlaOnPrimaryContainer = Color(0xFF03282C)

val RihlaBlueAccent = Color(0xFF0875B9)       // Requested Ocean Blue (#0875B9)
val RihlaSecondary = Color(0xFF0875B9)
val RihlaOnSecondary = Color(0xFFFFFFFF)
val RihlaSecondaryContainer = Color(0xFFD6ECFB)
val RihlaOnSecondaryContainer = Color(0xFF062C47)

val RihlaTertiary = Color(0xFFD48C2E)         // Warm Amber Highlight
val RihlaOnTertiary = Color(0xFFFFFFFF)
val RihlaTertiaryContainer = Color(0xFFFAE8CC)
val RihlaOnTertiaryContainer = Color(0xFF3B2304)

val RihlaBackground = Color(0xFFF3F7FA)       // Requested Light Background (#F3F7FA)
val RihlaOnBackground = Color(0xFF102027)
val RihlaSurface = Color(0xFFFFFFFF)
val RihlaOnSurface = Color(0xFF102027)
val RihlaSurfaceVariant = Color(0xFFE4EEF3)
val RihlaOnSurfaceVariant = Color(0xFF475B66)
val RihlaOutline = Color(0xFFBFD0D9)
val RihlaOutlineVariant = Color(0xFFD9E5EC)

// Dark Theme Palette (Website Midnight-Navy Design)
val RihlaDarkPrimary = Color(0xFF0E84F5)
val RihlaDarkOnPrimary = Color(0xFFFFFFFF)
val RihlaDarkPrimaryContainer = Color(0xFF16325C)
val RihlaDarkOnPrimaryContainer = Color(0xFFD6EAFF)
val RihlaDarkSecondary = Color(0xFF1CB4F2)
val RihlaDarkOnSecondary = Color(0xFF042238)
val RihlaDarkSecondaryContainer = Color(0xFF123654)
val RihlaDarkOnSecondaryContainer = Color(0xFFD6ECFB)
val RihlaDarkTertiary = Color(0xFFDBA026)
val RihlaDarkOnTertiary = Color(0xFF2B1C02)
val RihlaDarkTertiaryContainer = Color(0xFF42310F)
val RihlaDarkOnTertiaryContainer = Color(0xFFF3C649)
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
val SeatAccessibleColor = Color(0xFF2563EB)
val SeatAccessibleContainer = Color(0xFFE0ECFF)
val SeatVipColor = Color(0xFFB47418)
val SeatVipContainer = Color(0xFFFBF0D9)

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
    val brandTeal: Color = RihlaPrimary,
    val brandBlue: Color = RihlaBlueAccent,
    val glassSurface: Color = Color(0xCCFFFFFF),
    val glassSurfaceElevated: Color = Color(0xEBFFFFFF),
    val glassFieldBg: Color = Color(0xB8EEF5F9),
    val glassBorder: Color = Color(0x99FFFFFF),
    val glassStrokeSubtle: Color = Color(0x26075D66),
    val ambientGlowTeal: Color = Color(0x22075D66),
    val ambientGlowBlue: Color = Color(0x200875B9),
    val navDockSurface: Color = Color(0xFF0E1526),
    val navDockBorder: Color = Color(0xFF22304A),
    val tripCardSurface: Color = Color(0xFF141D30),
    val tripCardInnerSurface: Color = Color(0xFF182238),
    val tripCardBorder: Color = Color(0xFF263450),
    val tripCardTextPrimary: Color = Color(0xFFFFFFFF),
    val tripCardTextMuted: Color = Color(0xFF94A3B8),
    val tripCardAmberBadgeBg: Color = Color(0xCC2B2412),
    val tripCardAmberBadgeBorder: Color = Color(0xFF8C6E23),
    val tripCardAmberBadgeText: Color = Color(0xFFF3C649),
    val tripCardGoldStart: Color = Color(0xFFDBA026),
    val tripCardGoldEnd: Color = Color(0xFFB57C12),
    val tripCardElectricBlue: Color = Color(0xFF0E84F5),
    val tripCardElectricBlueEnd: Color = Color(0xFF0969DA),
    val tripCardCyanAccent: Color = Color(0xFF1CB4F2),
    val tripCardSeatsGreen: Color = Color(0xFF22C55E),
    val tripCardSeatsTrack: Color = Color(0xFF1F2D47),
    val tripCardHeaderPillBg: Color = Color(0xFF1B273F),
    val seatCanvasBg: Color = Color(0xFF0B1221),
    val seatBusChassis: Color = Color(0xFF1E2534),
    val seatBusBorder: Color = Color(0xFF2E3950),
    val seatAvailableFill: Color = Color(0xFFE3EFFD),
    val seatAvailableBorder: Color = Color(0xFF3E5B88),
    val seatAvailableText: Color = Color(0xFF131B2E),
    val seatMaleFill: Color = Color(0xFF1D8CF8),
    val seatMaleBorder: Color = Color(0xFF1565C0),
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
