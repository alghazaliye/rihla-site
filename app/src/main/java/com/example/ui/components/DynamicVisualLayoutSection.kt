package com.example.ui.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Campaign
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.LocalOffer
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.example.domain.model.VisualLayoutElement
import com.example.domain.model.VisualLayoutScreen
import com.example.ui.theme.RihlaSpacing

private fun parseSafeHexColor(hex: String, fallback: Color): Color {
    val cleaned = hex.trim().removePrefix("#")
    if (cleaned.length != 6) return fallback
    return runCatching {
        Color(cleaned.toLong(16) or 0xFF000000L)
    }.getOrDefault(fallback)
}

@Composable
fun DynamicVisualLayoutSection(
    layout: VisualLayoutScreen?,
    isArabic: Boolean,
    onAction: (action: String, actionUrl: String?) -> Unit,
    modifier: Modifier = Modifier,
) {
    val elements = layout?.visibleElements().orEmpty()
    if (elements.isEmpty()) return

    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = RihlaSpacing.lg)
            .testTag("dynamic_visual_layout_${layout?.screenKey ?: "unknown"}"),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        elements.forEach { element ->
            DynamicVisualElementCard(
                element = element,
                isArabic = isArabic,
                onAction = onAction,
            )
        }
    }
}

@Composable
private fun DynamicVisualElementCard(
    element: VisualLayoutElement,
    isArabic: Boolean,
    onAction: (action: String, actionUrl: String?) -> Unit,
) {
    val p = element.props
    val bgColor = parseSafeHexColor(p.bgColorHex, MaterialTheme.colorScheme.surface)
    val textColor = parseSafeHexColor(p.textColorHex, MaterialTheme.colorScheme.onSurface)
    val borderColor = parseSafeHexColor(p.borderColorHex, MaterialTheme.colorScheme.outlineVariant)
    val title = p.localizedTitle(isArabic)
    val body = p.localizedBody(isArabic)
    val textAlign = when (p.align.lowercase()) {
        "center" -> TextAlign.Center
        "end" -> TextAlign.End
        else -> TextAlign.Start
    }
    val fontWeight = when (p.fontWeight.lowercase()) {
        "bold" -> FontWeight.Bold
        "semibold" -> FontWeight.SemiBold
        "medium" -> FontWeight.Medium
        else -> FontWeight.Normal
    }
    val shape = RoundedCornerShape(p.cornerRadiusDp.dp)
    val clickable = p.action != "none"

    when (element.type.lowercase()) {
        "divider" -> {
            HorizontalDivider(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 4.dp),
                color = bgColor,
            )
        }

        "button" -> {
            val btnShape = when (p.buttonShape.lowercase()) {
                "pill" -> RoundedCornerShape(999.dp)
                "square" -> RoundedCornerShape(4.dp)
                else -> shape
            }
            if (p.buttonShape.equals("outline", ignoreCase = true)) {
                OutlinedButton(
                    onClick = { onAction(p.action, p.actionUrl) },
                    shape = btnShape,
                    border = BorderStroke(1.5.dp, bgColor),
                    modifier = Modifier
                        .fillMaxWidth(p.widthPercent / 100f)
                        .heightIn(min = 48.dp)
                        .testTag("vb_button_${element.id}"),
                ) {
                    Text(
                        text = title.ifBlank { if (isArabic) "متابعة" else "Continue" },
                        color = textColor,
                        fontSize = p.fontSize.sp,
                        fontWeight = fontWeight,
                    )
                }
            } else {
                Button(
                    onClick = { onAction(p.action, p.actionUrl) },
                    shape = btnShape,
                    colors = ButtonDefaults.buttonColors(containerColor = bgColor, contentColor = textColor),
                    modifier = Modifier
                        .fillMaxWidth(p.widthPercent / 100f)
                        .heightIn(min = 48.dp)
                        .testTag("vb_button_${element.id}"),
                ) {
                    Text(
                        text = title.ifBlank { if (isArabic) "متابعة" else "Continue" },
                        fontSize = p.fontSize.sp,
                        fontWeight = fontWeight,
                    )
                }
            }
        }

        else -> {
            val cardModifier = Modifier
                .fillMaxWidth(p.widthPercent / 100f)
                .then(if (p.heightDp > 0) Modifier.heightIn(min = p.heightDp.dp) else Modifier)
                .then(
                    if (clickable) {
                        Modifier
                            .heightIn(min = 48.dp)
                            .clickable { onAction(p.action, p.actionUrl) }
                    } else Modifier,
                )
                .testTag("vb_el_${element.id}")

            Surface(
                modifier = cardModifier,
                shape = shape,
                color = bgColor,
                border = if (p.borderWidthDp > 0) BorderStroke(p.borderWidthDp.dp, borderColor) else null,
            ) {
                Column(modifier = Modifier.padding(p.paddingDp.dp)) {
                    if (!p.imageUrl.isNullOrBlank()) {
                        val contentScale = when (p.imageFit.lowercase()) {
                            "contain" -> ContentScale.Fit
                            "fill" -> ContentScale.FillBounds
                            else -> ContentScale.Crop
                        }
                        AsyncImage(
                            model = p.imageUrl,
                            contentDescription = p.altText.ifBlank { title.ifBlank { null } },
                            contentScale = contentScale,
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(148.dp)
                                .clip(RoundedCornerShape(12.dp)),
                        )
                        if (title.isNotBlank() || body.isNotBlank()) {
                            Spacer(modifier = Modifier.height(8.dp))
                        }
                    }

                    if (title.isNotBlank()) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                        ) {
                            when (element.type.lowercase()) {
                                "announcement" -> Icon(Icons.Filled.Campaign, contentDescription = null, tint = textColor)
                                "info_box" -> Icon(Icons.Filled.Info, contentDescription = null, tint = textColor)
                                "offer_card" -> Icon(Icons.Filled.LocalOffer, contentDescription = null, tint = textColor)
                                "search_field" -> Icon(Icons.Filled.Search, contentDescription = null, tint = textColor)
                            }
                            Text(
                                text = title,
                                color = textColor,
                                fontSize = p.fontSize.sp,
                                fontWeight = fontWeight,
                                textAlign = textAlign,
                                modifier = Modifier.weight(1f),
                            )
                        }
                    }

                    if (body.isNotBlank()) {
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(
                            text = body,
                            color = textColor.copy(alpha = 0.88f),
                            fontSize = (p.fontSize - 2).coerceAtLeast(11).sp,
                            textAlign = textAlign,
                            modifier = Modifier.fillMaxWidth(),
                        )
                    }
                }
            }
        }
    }
}
