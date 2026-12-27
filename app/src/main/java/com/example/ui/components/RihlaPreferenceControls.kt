package com.example.ui.components

import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.BrightnessAuto
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.DarkMode
import androidx.compose.material.icons.filled.Language
import androidx.compose.material.icons.filled.LightMode
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.R
import com.example.domain.model.AppLanguage
import com.example.domain.model.ThemeMode
import com.example.ui.theme.LocalRihlaSemanticColors

@Composable
fun RihlaThemeModeControl(
    themeMode: ThemeMode,
    isArabic: Boolean,
    onSelectThemeMode: (ThemeMode) -> Unit,
    darkStyle: Boolean = false,
    autoTestTag: String = "theme_system_chip",
    lightTestTag: String = "theme_light_chip",
    darkTestTag: String = "theme_dark_chip",
    modifier: Modifier = Modifier,
) {
    val semantic = LocalRihlaSemanticColors.current
    val titleColor = if (darkStyle) Color.White else MaterialTheme.colorScheme.onSurface
    val mutedColor = if (darkStyle) semantic.tripCardTextMuted else MaterialTheme.colorScheme.onSurfaceVariant
    val trackColor = if (darkStyle) semantic.tripCardInnerSurface else MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.65f)
    val trackBorder = if (darkStyle) semantic.tripCardBorder else MaterialTheme.colorScheme.outlineVariant

    val headerIcon = when (themeMode) {
        ThemeMode.SYSTEM -> Icons.Filled.BrightnessAuto
        ThemeMode.LIGHT -> Icons.Filled.LightMode
        ThemeMode.DARK -> Icons.Filled.DarkMode
    }
    val headerIconTint = when (themeMode) {
        ThemeMode.SYSTEM -> semantic.tripCardCyanAccent
        ThemeMode.LIGHT -> semantic.tripCardGoldStart
        ThemeMode.DARK -> if (darkStyle) semantic.tripCardCyanAccent else MaterialTheme.colorScheme.primary
    }
    val activeLabel = when (themeMode) {
        ThemeMode.SYSTEM -> stringResource(R.string.theme_auto)
        ThemeMode.LIGHT -> stringResource(R.string.theme_light)
        ThemeMode.DARK -> stringResource(R.string.theme_dark)
    }

    Column(
        modifier = modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Box(
                    modifier = Modifier
                        .size(30.dp)
                        .clip(CircleShape)
                        .background(headerIconTint.copy(alpha = 0.16f)),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        imageVector = headerIcon,
                        contentDescription = null,
                        tint = headerIconTint,
                        modifier = Modifier.size(16.dp),
                    )
                }
                Text(
                    text = stringResource(R.string.theme_setting),
                    color = titleColor,
                    fontSize = 14.sp,
                    fontWeight = FontWeight.Bold,
                )
            }
            Surface(
                shape = RoundedCornerShape(50),
                color = if (darkStyle) semantic.tripCardElectricBlue.copy(alpha = 0.18f) else MaterialTheme.colorScheme.primaryContainer,
                border = BorderStroke(
                    1.dp,
                    if (darkStyle) semantic.tripCardCyanAccent.copy(alpha = 0.45f) else MaterialTheme.colorScheme.primary.copy(alpha = 0.25f),
                ),
            ) {
                Text(
                    text = activeLabel,
                    color = if (darkStyle) semantic.tripCardCyanAccent else MaterialTheme.colorScheme.onPrimaryContainer,
                    fontSize = 11.5.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                )
            }
        }

        Surface(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(16.dp),
            color = trackColor,
            border = BorderStroke(1.dp, trackBorder),
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(4.dp),
                horizontalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                ThemeSegmentItem(
                    label = stringResource(R.string.theme_auto),
                    icon = Icons.Filled.BrightnessAuto,
                    selected = themeMode == ThemeMode.SYSTEM,
                    darkStyle = darkStyle,
                    onClick = { onSelectThemeMode(ThemeMode.SYSTEM) },
                    testTag = autoTestTag,
                    modifier = Modifier.weight(1f),
                )
                ThemeSegmentItem(
                    label = stringResource(R.string.theme_light),
                    icon = Icons.Filled.LightMode,
                    selected = themeMode == ThemeMode.LIGHT,
                    darkStyle = darkStyle,
                    onClick = { onSelectThemeMode(ThemeMode.LIGHT) },
                    testTag = lightTestTag,
                    modifier = Modifier.weight(1f),
                )
                ThemeSegmentItem(
                    label = stringResource(R.string.theme_dark),
                    icon = Icons.Filled.DarkMode,
                    selected = themeMode == ThemeMode.DARK,
                    darkStyle = darkStyle,
                    onClick = { onSelectThemeMode(ThemeMode.DARK) },
                    testTag = darkTestTag,
                    modifier = Modifier.weight(1f),
                )
            }
        }

        Text(
            text = when (themeMode) {
                ThemeMode.SYSTEM -> stringResource(R.string.theme_auto_hint)
                ThemeMode.LIGHT -> if (isArabic) "الوضع النهاري مفعّل حسب اختيارك" else "Light mode selected manually"
                ThemeMode.DARK -> if (isArabic) "الوضع الليلي مفعّل حسب اختيارك" else "Dark mode selected manually"
            },
            color = mutedColor,
            fontSize = 11.5.sp,
        )
    }
}

@Composable
private fun ThemeSegmentItem(
    label: String,
    icon: ImageVector,
    selected: Boolean,
    darkStyle: Boolean,
    onClick: () -> Unit,
    testTag: String,
    modifier: Modifier = Modifier,
) {
    val semantic = LocalRihlaSemanticColors.current
    val targetBg = when {
        selected && darkStyle -> semantic.tripCardElectricBlue
        selected -> MaterialTheme.colorScheme.primary
        else -> Color.Transparent
    }
    val containerColor by animateColorAsState(targetValue = targetBg, label = "theme_seg_bg")
    val contentColor by animateColorAsState(
        targetValue = when {
            selected -> Color.White
            darkStyle -> semantic.tripCardTextMuted
            else -> MaterialTheme.colorScheme.onSurfaceVariant
        },
        label = "theme_seg_fg",
    )

    Surface(
        modifier = modifier
            .minimumInteractiveComponentSize()
            .clip(RoundedCornerShape(12.dp))
            .clickable(onClick = onClick)
            .testTag(testTag),
        shape = RoundedCornerShape(12.dp),
        color = containerColor,
        border = if (selected) {
            BorderStroke(
                1.dp,
                if (darkStyle) semantic.tripCardCyanAccent.copy(alpha = 0.65f) else MaterialTheme.colorScheme.primary,
            )
        } else {
            null
        },
        shadowElevation = if (selected) 2.dp else 0.dp,
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 8.dp, vertical = 10.dp),
            horizontalArrangement = Arrangement.Center,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = contentColor,
                modifier = Modifier.size(16.dp),
            )
            Spacer(Modifier.width(5.dp))
            Text(
                text = label,
                color = contentColor,
                fontSize = 12.5.sp,
                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

@Composable
fun RihlaLanguageControl(
    language: AppLanguage,
    onSelectLanguage: (AppLanguage) -> Unit,
    darkStyle: Boolean = false,
    arabicTestTag: String = "lang_arabic_chip",
    englishTestTag: String = "lang_english_chip",
    modifier: Modifier = Modifier,
) {
    val semantic = LocalRihlaSemanticColors.current
    val titleColor = if (darkStyle) Color.White else MaterialTheme.colorScheme.onSurface
    val trackColor = if (darkStyle) semantic.tripCardInnerSurface else MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.65f)
    val trackBorder = if (darkStyle) semantic.tripCardBorder else MaterialTheme.colorScheme.outlineVariant

    Column(
        modifier = modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Box(
                    modifier = Modifier
                        .size(30.dp)
                        .clip(CircleShape)
                        .background(semantic.tripCardCyanAccent.copy(alpha = 0.16f)),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        imageVector = Icons.Filled.Language,
                        contentDescription = null,
                        tint = semantic.tripCardCyanAccent,
                        modifier = Modifier.size(16.dp),
                    )
                }
                Text(
                    text = stringResource(R.string.language_setting),
                    color = titleColor,
                    fontSize = 14.sp,
                    fontWeight = FontWeight.Bold,
                )
            }
            Surface(
                shape = RoundedCornerShape(50),
                color = if (darkStyle) semantic.tripCardAmberBadgeBg else MaterialTheme.colorScheme.secondaryContainer,
                border = BorderStroke(
                    1.dp,
                    if (darkStyle) semantic.tripCardAmberBadgeBorder else MaterialTheme.colorScheme.secondary.copy(alpha = 0.3f),
                ),
            ) {
                Text(
                    text = if (language == AppLanguage.ARABIC) "AR" else "EN",
                    color = if (darkStyle) semantic.tripCardAmberBadgeText else MaterialTheme.colorScheme.onSecondaryContainer,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.ExtraBold,
                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 3.dp),
                )
            }
        }

        Surface(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(16.dp),
            color = trackColor,
            border = BorderStroke(1.dp, trackBorder),
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(4.dp),
                horizontalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                LanguageSegmentItem(
                    badgeText = "ع",
                    label = stringResource(R.string.language_ar),
                    selected = language == AppLanguage.ARABIC,
                    darkStyle = darkStyle,
                    onClick = { onSelectLanguage(AppLanguage.ARABIC) },
                    testTag = arabicTestTag,
                    modifier = Modifier.weight(1f),
                )
                LanguageSegmentItem(
                    badgeText = "EN",
                    label = stringResource(R.string.language_en),
                    selected = language == AppLanguage.ENGLISH,
                    darkStyle = darkStyle,
                    onClick = { onSelectLanguage(AppLanguage.ENGLISH) },
                    testTag = englishTestTag,
                    modifier = Modifier.weight(1f),
                )
            }
        }
    }
}

@Composable
private fun LanguageSegmentItem(
    badgeText: String,
    label: String,
    selected: Boolean,
    darkStyle: Boolean,
    onClick: () -> Unit,
    testTag: String,
    modifier: Modifier = Modifier,
) {
    val semantic = LocalRihlaSemanticColors.current
    val targetBg = when {
        selected && darkStyle -> semantic.tripCardElectricBlue
        selected -> MaterialTheme.colorScheme.primary
        else -> Color.Transparent
    }
    val containerColor by animateColorAsState(targetValue = targetBg, label = "lang_seg_bg")
    val contentColor by animateColorAsState(
        targetValue = when {
            selected -> Color.White
            darkStyle -> semantic.tripCardTextMuted
            else -> MaterialTheme.colorScheme.onSurfaceVariant
        },
        label = "lang_seg_fg",
    )

    Surface(
        modifier = modifier
            .minimumInteractiveComponentSize()
            .clip(RoundedCornerShape(12.dp))
            .clickable(onClick = onClick)
            .testTag(testTag),
        shape = RoundedCornerShape(12.dp),
        color = containerColor,
        border = if (selected) {
            BorderStroke(
                1.dp,
                if (darkStyle) semantic.tripCardCyanAccent.copy(alpha = 0.65f) else MaterialTheme.colorScheme.primary,
            )
        } else {
            null
        },
        shadowElevation = if (selected) 2.dp else 0.dp,
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 10.dp, vertical = 10.dp),
            horizontalArrangement = Arrangement.Center,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Box(
                modifier = Modifier
                    .size(22.dp)
                    .clip(CircleShape)
                    .background(
                        if (selected) Color.White.copy(alpha = 0.22f)
                        else contentColor.copy(alpha = 0.14f),
                    ),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = badgeText,
                    color = contentColor,
                    fontSize = 10.5.sp,
                    fontWeight = FontWeight.ExtraBold,
                )
            }
            Spacer(Modifier.width(7.dp))
            Text(
                text = label,
                color = contentColor,
                fontSize = 13.sp,
                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            if (selected) {
                Spacer(Modifier.width(5.dp))
                Icon(
                    imageVector = Icons.Filled.Check,
                    contentDescription = null,
                    tint = Color.White,
                    modifier = Modifier.size(14.dp),
                )
            }
        }
    }
}
