package com.aistudio.rihla.v2k9mx.ui.theme

import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

val BrandNavy = Color(0xFF0A2E5C)
val BrandNavyDeep = Color(0xFF082246)
val BrandBlue = Color(0xFF157DFB)
val BrandSkyTint = Color(0xFFE5F1FE)
val BrandGold = Color(0xFFF4B400)
val BrandTurquoise = Color(0xFF16B8A6)

val LightBg = Color(0xFFF3F8FF)
val LightSurface = Color(0xFFFFFFFF)
val LightSurfaceAlt = Color(0xFFF2F6FC)
val LightBorder = Color(0xFFE2ECF7)
val LightText = Color(0xFF0A2E5C)
val LightTextBody = Color(0xFF263B59)
val LightTextMuted = Color(0xFF6B7F99)

val DarkBg = Color(0xFF0B1221)
val DarkSurface = Color(0xFF141D30)
val DarkSurfaceAlt = Color(0xFF1A253B)
val DarkText = Color(0xFFF8FAFC)
val DarkTextMuted = Color(0xFF94A3B8)
val DarkBorder = Color(0xFF28354E)

val StatusSuccess = Color(0xFF1E8E5A)
val StatusSuccessSoft = Color(0xFFDDF5E8)
val StatusWarning = Color(0xFFC87A19)
val StatusWarningSoft = Color(0xFFFDF0DC)
val StatusError = Color(0xFFE53935)
val StatusErrorSoft = Color(0xFFFDEAEA)

private val HayyaLightColorScheme = lightColorScheme(
    primary = BrandNavy,
    onPrimary = Color.White,
    primaryContainer = BrandSkyTint,
    onPrimaryContainer = BrandNavy,
    secondary = BrandBlue,
    onSecondary = Color.White,
    secondaryContainer = Color(0xFFDBEAFE),
    onSecondaryContainer = BrandNavyDeep,
    tertiary = BrandGold,
    onTertiary = BrandNavyDeep,
    background = LightBg,
    onBackground = LightText,
    surface = LightSurface,
    onSurface = LightText,
    surfaceVariant = LightSurfaceAlt,
    onSurfaceVariant = LightTextMuted,
    outline = LightBorder,
    error = StatusError,
    onError = Color.White,
    errorContainer = StatusErrorSoft,
    onErrorContainer = Color(0xFF8C1D18)
)

private val HayyaDarkColorScheme = darkColorScheme(
    primary = BrandBlue,
    onPrimary = Color.White,
    primaryContainer = Color(0xFF15315A),
    onPrimaryContainer = DarkText,
    secondary = BrandTurquoise,
    onSecondary = DarkBg,
    tertiary = BrandGold,
    onTertiary = BrandNavyDeep,
    background = DarkBg,
    onBackground = DarkText,
    surface = DarkSurface,
    onSurface = DarkText,
    surfaceVariant = DarkSurfaceAlt,
    onSurfaceVariant = DarkTextMuted,
    outline = DarkBorder,
    error = Color(0xFFFF6B6B),
    onError = DarkBg
)

private val HayyaTypography = Typography(
    headlineSmall = TextStyle(
        fontSize = 22.sp,
        lineHeight = 30.sp,
        fontWeight = FontWeight.Bold
    ),
    titleLarge = TextStyle(
        fontSize = 19.sp,
        lineHeight = 26.sp,
        fontWeight = FontWeight.Bold
    ),
    titleMedium = TextStyle(
        fontSize = 16.sp,
        lineHeight = 24.sp,
        fontWeight = FontWeight.SemiBold
    ),
    bodyLarge = TextStyle(
        fontSize = 15.sp,
        lineHeight = 22.sp,
        fontWeight = FontWeight.Normal
    ),
    bodyMedium = TextStyle(
        fontSize = 13.sp,
        lineHeight = 20.sp,
        fontWeight = FontWeight.Normal
    ),
    labelLarge = TextStyle(
        fontSize = 14.sp,
        lineHeight = 20.sp,
        fontWeight = FontWeight.SemiBold
    ),
    labelSmall = TextStyle(
        fontSize = 11.sp,
        lineHeight = 16.sp,
        fontWeight = FontWeight.Medium
    )
)

private val HayyaShapes = Shapes(
    small = RoundedCornerShape(12.dp),
    medium = RoundedCornerShape(18.dp),
    large = RoundedCornerShape(26.dp),
    extraLarge = RoundedCornerShape(32.dp)
)

@Composable
fun HayyaNsafferTheme(
    darkTheme: Boolean = false,
    content: @Composable () -> Unit
) {
    MaterialTheme(
        colorScheme = if (darkTheme) HayyaDarkColorScheme else HayyaLightColorScheme,
        typography = HayyaTypography,
        shapes = HayyaShapes,
        content = content
    )
}
