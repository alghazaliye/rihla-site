package com.example.ui.components

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.sizeIn
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.DoorFront
import androidx.compose.material3.Icon
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.core.validation.CoachSlot
import com.example.core.validation.SeatLayoutCalculator
import com.example.domain.model.BusSeat
import com.example.domain.model.SeatMap
import com.example.domain.model.SeatOccupantGender
import com.example.domain.model.SeatStatus
import com.example.domain.model.SeatType
import com.example.ui.theme.LocalRihlaSemanticColors

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SeatLegendBar(
    hasVip: Boolean = false,
    hasLadies: Boolean = false,
    hasAccessible: Boolean = false,
    isArabic: Boolean = true,
    modifier: Modifier = Modifier,
) {
    val semantic = LocalRihlaSemanticColors.current
    FlowRow(
        modifier = modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(5.dp, Alignment.CenterHorizontally),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        SeatLegendSwatch(
            label = if (isArabic) "متاح" else "Available",
            fillColor = semantic.seatAvailableFill,
            borderColor = semantic.seatAvailableBorder,
        )
        SeatLegendSwatch(
            label = if (isArabic) "ذكر" else "Male",
            fillColor = semantic.seatMaleFill,
            borderColor = semantic.seatMaleBorder,
        )
        SeatLegendSwatch(
            label = if (isArabic) "أنثى" else "Female",
            fillColor = semantic.seatFemaleFill,
            borderColor = semantic.seatFemaleBorder,
        )
        SeatLegendSwatch(
            label = if (isArabic) "محجوز" else "Booked",
            fillColor = semantic.seatBookedFill,
            borderColor = semantic.seatBookedBorder,
        )
        SeatLegendSwatch(
            label = if (isArabic) "غير متاح" else "Unavailable",
            fillColor = semantic.seatUnavailableFill,
            borderColor = semantic.seatUnavailableBorder,
        )
        SeatLegendSwatch(
            label = if (isArabic) "اختيارك" else "Selected",
            fillColor = semantic.seatSelectedFill,
            borderColor = semantic.seatSelectedBorder,
        )
        if (hasVip) {
            SeatLegendSwatch(
                label = "VIP",
                fillColor = semantic.seatVipContainer,
                borderColor = semantic.seatVip,
            )
        }
        if (hasLadies) {
            SeatLegendSwatch(
                label = if (isArabic) "سيدات" else "Ladies",
                fillColor = semantic.seatLadiesContainer,
                borderColor = semantic.seatLadies,
            )
        }
        if (hasAccessible) {
            SeatLegendSwatch(
                label = if (isArabic) "أولوية/إتاحة" else "Accessible",
                fillColor = semantic.seatAccessibleContainer,
                borderColor = semantic.seatAccessible,
            )
        }
    }
}

@Composable
private fun SeatLegendSwatch(
    label: String,
    fillColor: Color,
    borderColor: Color,
) {
    val semantic = LocalRihlaSemanticColors.current
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(3.dp),
    ) {
        Box(
            modifier = Modifier
                .size(14.dp)
                .clip(RoundedCornerShape(4.dp))
                .background(semantic.seatBusChassis)
                .padding(2.dp),
            contentAlignment = Alignment.Center,
        ) {
            Surface(
                modifier = Modifier.size(9.dp),
                shape = RoundedCornerShape(2.dp),
                color = fillColor,
                border = BorderStroke(1.dp, borderColor),
            ) {}
        }
        Text(
            text = label,
            color = semantic.tripCardTextMuted,
            fontSize = 10.sp,
            fontWeight = FontWeight.Medium,
            maxLines = 1,
        )
    }
}

@Composable
fun BusSeatMapView(
    seatMap: SeatMap,
    selectedSeatIds: Set<String>,
    onSeatClick: (BusSeat) -> Unit,
    isArabic: Boolean = true,
    modifier: Modifier = Modifier,
) {
    val semantic = LocalRihlaSemanticColors.current
    val coachRows = remember(seatMap) { SeatLayoutCalculator.buildCoachRows(seatMap) }
    val layoutSummary = remember(seatMap, isArabic) {
        SeatLayoutCalculator.describeLayout(seatMap, isArabic)
    }
    val maxSlotsInRow = remember(coachRows) {
        coachRows.maxOfOrNull { it.size }?.coerceAtLeast(3) ?: 5
    }

    BoxWithConstraints(
        modifier = modifier.fillMaxWidth(),
        contentAlignment = Alignment.Center,
    ) {
        // 48.dp min touch target per seat slot + 26.dp inner horizontal padding
        val minChassisForSlots = (maxSlotsInRow * 48 + 26).dp
        val preferredMaxChassis = when {
            maxSlotsInRow <= 3 -> 244.dp // 1+1 compact cabin
            maxSlotsInRow == 4 -> 276.dp // 2+1 / 1+2 cabin
            maxSlotsInRow == 5 -> 304.dp // 2+2 & 5-seat back row
            else -> (maxSlotsInRow * 52 + 28).dp
        }
        val chassisWidth = maxWidth.coerceAtMost(preferredMaxChassis)
            .coerceAtLeast(minOf(minChassisForSlots, maxWidth))
        val needsHorizontalScroll = minChassisForSlots > maxWidth
        val hScrollState = rememberScrollState()

        Surface(
            modifier = Modifier.width(chassisWidth),
            shape = RoundedCornerShape(32.dp),
            color = semantic.seatBusChassis,
            border = BorderStroke(1.2.dp, semantic.seatBusBorder),
            shadowElevation = 8.dp,
        ) {
            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 13.dp, vertical = 16.dp),
                    verticalArrangement = Arrangement.spacedBy(5.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    // Header row: steering wheel + bus capacity/layout pill
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 10.dp, vertical = 2.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        if (seatMap.driverOnLeft) {
                            SteeringWheelIcon(
                                color = Color(0xFF64748B),
                                modifier = Modifier.size(22.dp),
                            )
                            BusLayoutBadge(
                                text = layoutSummary,
                                isArabic = isArabic,
                            )
                        } else {
                            BusLayoutBadge(
                                text = layoutSummary,
                                isArabic = isArabic,
                            )
                            SteeringWheelIcon(
                                color = Color(0xFF64748B),
                                modifier = Modifier.size(22.dp),
                            )
                        }
                    }

                    val rowsContentModifier = if (needsHorizontalScroll) {
                        Modifier
                            .fillMaxWidth()
                            .horizontalScroll(hScrollState)
                    } else {
                        Modifier.fillMaxWidth()
                    }

                    Column(
                        modifier = rowsContentModifier,
                        verticalArrangement = Arrangement.spacedBy(5.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        // Dynamic coach rows: supports 52-seat, 32-seat, 2+2, 2+1, 1+2, 1+1, and custom back rows
                        coachRows.forEach { rowSlots ->
                            val rowWidthMod = if (needsHorizontalScroll) {
                                Modifier.width((maxSlotsInRow * 48).dp)
                            } else {
                                Modifier.fillMaxWidth()
                            }
                            val aisleCount = rowSlots.count { it == CoachSlot.Aisle }
                            val aisleIndex = rowSlots.indexOf(CoachSlot.Aisle)
                            if (aisleCount == 1 && aisleIndex >= 0) {
                                val leftSlots = rowSlots.subList(0, aisleIndex)
                                val rightSlots = rowSlots.subList(aisleIndex + 1, rowSlots.size)
                                Row(
                                    modifier = rowWidthMod,
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically,
                                ) {
                                    Row(
                                        horizontalArrangement = Arrangement.spacedBy(0.dp),
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        leftSlots.forEach { slot ->
                                            CoachSlotCell(
                                                slot = slot,
                                                selectedSeatIds = selectedSeatIds,
                                                isArabic = isArabic,
                                                onSeatClick = onSeatClick,
                                            )
                                        }
                                    }
                                    Box(
                                        modifier = Modifier
                                            .weight(1f)
                                            .height(34.dp),
                                        contentAlignment = Alignment.Center,
                                    ) {
                                        Box(
                                            modifier = Modifier
                                                .width(2.dp)
                                                .height(26.dp)
                                                .clip(RoundedCornerShape(999.dp))
                                                .background(semantic.seatBusBorder.copy(alpha = 0.55f)),
                                        )
                                    }
                                    Row(
                                        horizontalArrangement = Arrangement.spacedBy(0.dp),
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        rightSlots.forEach { slot ->
                                            CoachSlotCell(
                                                slot = slot,
                                                selectedSeatIds = selectedSeatIds,
                                                isArabic = isArabic,
                                                onSeatClick = onSeatClick,
                                            )
                                        }
                                    }
                                }
                            } else {
                                Row(
                                    modifier = rowWidthMod,
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically,
                                ) {
                                    rowSlots.forEach { slot ->
                                        CoachSlotCell(
                                            slot = slot,
                                            selectedSeatIds = selectedSeatIds,
                                            isArabic = isArabic,
                                            onSeatClick = onSeatClick,
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun BusLayoutBadge(
    text: String,
    isArabic: Boolean,
) {
    val semantic = LocalRihlaSemanticColors.current
    val dir = if (isArabic) LayoutDirection.Rtl else LayoutDirection.Ltr
    CompositionLocalProvider(LocalLayoutDirection provides dir) {
        Surface(
            modifier = Modifier.testTag("bus_layout_badge"),
            shape = RoundedCornerShape(999.dp),
            color = semantic.tripCardInnerSurface,
            border = BorderStroke(1.dp, semantic.seatBusBorder),
        ) {
            Text(
                text = text,
                color = semantic.tripCardTextMuted,
                fontSize = 10.5.sp,
                fontWeight = FontWeight.SemiBold,
                maxLines = 1,
                modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
            )
        }
    }
}

@Composable
private fun CoachSlotCell(
    slot: CoachSlot,
    selectedSeatIds: Set<String>,
    isArabic: Boolean,
    onSeatClick: (BusSeat) -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    when (slot) {
        is CoachSlot.Seat -> {
            val seat = slot.seat
            when (seat.type) {
                SeatType.DOOR -> {
                    Box(
                        modifier = Modifier
                            .size(48.dp)
                            .clip(RoundedCornerShape(10.dp))
                            .background(semantic.tripCardInnerSurface),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = Icons.Filled.DoorFront,
                            contentDescription = if (isArabic) "باب الحافلة" else "Bus door",
                            tint = semantic.tripCardCyanAccent,
                            modifier = Modifier.size(20.dp),
                        )
                    }
                }
                SeatType.DRIVER -> {
                    Box(
                        modifier = Modifier
                            .size(48.dp)
                            .clip(RoundedCornerShape(10.dp))
                            .background(semantic.tripCardInnerSurface)
                            .semantics {
                                contentDescription = if (isArabic) "مقعد السائق" else "Driver seat"
                            },
                        contentAlignment = Alignment.Center,
                    ) {
                        SteeringWheelIcon(
                            color = semantic.tripCardTextMuted,
                            modifier = Modifier.size(22.dp),
                        )
                    }
                }
                else -> {
                    SeatCell(
                        seat = seat,
                        isSelected = seat.id in selectedSeatIds,
                        isArabic = isArabic,
                        onClick = { onSeatClick(seat) },
                    )
                }
            }
        }
        CoachSlot.Aisle -> {
            Box(
                modifier = Modifier.size(48.dp),
                contentAlignment = Alignment.Center,
            ) {
                Box(
                    modifier = Modifier
                        .width(2.dp)
                        .height(26.dp)
                        .clip(RoundedCornerShape(999.dp))
                        .background(semantic.seatBusBorder.copy(alpha = 0.55f)),
                )
            }
        }
        CoachSlot.Empty -> {
            Spacer(modifier = Modifier.size(48.dp))
        }
    }
}

@Composable
private fun SteeringWheelIcon(
    color: Color,
    modifier: Modifier = Modifier,
) {
    Canvas(modifier = modifier) {
        val stroke = size.minDimension * 0.145f
        val r = (size.minDimension - stroke) / 2f
        val center = Offset(size.width / 2f, size.height / 2f)
        drawCircle(
            color = color,
            radius = r,
            center = center,
            style = Stroke(width = stroke),
        )
        drawLine(
            color = color,
            start = Offset(center.x - r * 0.88f, center.y - r * 0.08f),
            end = Offset(center.x + r * 0.88f, center.y - r * 0.08f),
            strokeWidth = stroke,
            cap = StrokeCap.Round,
        )
        drawLine(
            color = color,
            start = Offset(center.x, center.y - r * 0.08f),
            end = Offset(center.x, center.y + r * 0.88f),
            strokeWidth = stroke,
            cap = StrokeCap.Round,
        )
        drawCircle(
            color = color,
            radius = stroke * 0.92f,
            center = center,
        )
    }
}

@Composable
private fun SeatCell(
    seat: BusSeat,
    isSelected: Boolean,
    isArabic: Boolean,
    onClick: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val selectable = SeatLayoutCalculator.isSelectable(seat)
    val displayNumber = remember(seat.displayNumber, seat.seatNumber, isArabic) {
        SeatLayoutCalculator.formatSeatDisplay(seat.displayNumber.ifBlank { seat.seatNumber }, isArabic)
    }

    val (fillColor, borderColor, textColor) = when {
        isSelected -> Triple(
            semantic.seatSelectedFill,
            semantic.seatSelectedBorder,
            Color.White,
        )
        seat.status == SeatStatus.AVAILABLE && seat.type == SeatType.VIP -> Triple(
            semantic.seatVipContainer,
            semantic.seatVip,
            semantic.seatAvailableText,
        )
        seat.status == SeatStatus.AVAILABLE && seat.type == SeatType.LADIES -> Triple(
            semantic.seatLadiesContainer,
            semantic.seatLadies,
            semantic.seatAvailableText,
        )
        seat.status == SeatStatus.AVAILABLE && seat.type == SeatType.ACCESSIBLE -> Triple(
            semantic.seatAccessibleContainer,
            semantic.seatAccessible,
            semantic.seatAvailableText,
        )
        seat.status == SeatStatus.AVAILABLE -> Triple(
            semantic.seatAvailableFill,
            semantic.seatAvailableBorder,
            semantic.seatAvailableText,
        )
        seat.status == SeatStatus.RESERVED && seat.occupantGender == SeatOccupantGender.MALE -> Triple(
            semantic.seatMaleFill,
            semantic.seatMaleBorder,
            Color.White,
        )
        seat.status == SeatStatus.RESERVED && seat.occupantGender == SeatOccupantGender.FEMALE -> Triple(
            semantic.seatFemaleFill,
            semantic.seatFemaleBorder,
            Color.White,
        )
        seat.status == SeatStatus.RESERVED -> Triple(
            semantic.seatBookedFill,
            semantic.seatBookedBorder,
            semantic.seatAvailableText,
        )
        else -> Triple(
            semantic.seatUnavailableFill,
            semantic.seatUnavailableBorder,
            semantic.tripCardTextMuted,
        )
    }

    val typeSuffix = when (seat.type) {
        SeatType.VIP -> if (isArabic) " (VIP)" else " (VIP)"
        SeatType.LADIES -> if (isArabic) " (سيدات)" else " (Ladies)"
        SeatType.ACCESSIBLE -> if (isArabic) " (ذوي الاحتياجات)" else " (Accessible)"
        else -> ""
    }
    val statusText = when {
        isSelected -> if (isArabic) "مختار" else "Selected"
        seat.status == SeatStatus.AVAILABLE -> if (isArabic) "متاح" else "Available"
        seat.occupantGender == SeatOccupantGender.MALE -> if (isArabic) "محجوز (ذكر)" else "Booked (Male)"
        seat.occupantGender == SeatOccupantGender.FEMALE -> if (isArabic) "محجوز (أنثى)" else "Booked (Female)"
        seat.status == SeatStatus.RESERVED -> if (isArabic) "محجوز" else "Booked"
        else -> if (isArabic) "غير متاح" else "Unavailable"
    }

    val scale by animateFloatAsState(
        targetValue = if (isSelected) 1.07f else 1f,
        animationSpec = spring(dampingRatio = 0.65f, stiffness = 500f),
        label = "seat_select_scale",
    )

    Box(
        modifier = Modifier
            .sizeIn(minWidth = 48.dp, minHeight = 48.dp)
            .graphicsLayer {
                scaleX = scale
                scaleY = scale
            }
            .clip(RoundedCornerShape(12.dp))
            .clickable(enabled = selectable, onClick = onClick)
            .semantics {
                contentDescription = if (isArabic) {
                    "مقعد $displayNumber$typeSuffix، $statusText"
                } else {
                    "Seat $displayNumber$typeSuffix, $statusText"
                }
            }
            .testTag("seat_cell_${seat.displayNumber.ifBlank { seat.seatNumber }}"),
        contentAlignment = Alignment.Center,
    ) {
        // Top-down bus armchair silhouette matching reference screenshot
        Canvas(modifier = Modifier.size(width = 36.dp, height = 38.dp)) {
            val w = size.width
            val h = size.height
            val armW = w * 0.125f
            val bodyLeft = armW * 0.58f
            val bodyW = w - armW * 1.16f

            // Main seat cushion
            drawRoundRect(
                color = fillColor,
                topLeft = Offset(bodyLeft, 1.5.dp.toPx()),
                size = Size(bodyW, h - 4.5.dp.toPx()),
                cornerRadius = CornerRadius(6.5.dp.toPx(), 6.5.dp.toPx()),
            )
            drawRoundRect(
                color = borderColor.copy(alpha = 0.72f),
                topLeft = Offset(bodyLeft, 1.5.dp.toPx()),
                size = Size(bodyW, h - 4.5.dp.toPx()),
                cornerRadius = CornerRadius(6.5.dp.toPx(), 6.5.dp.toPx()),
                style = Stroke(width = 1.25.dp.toPx()),
            )

            // Left armrest
            drawRoundRect(
                color = fillColor,
                topLeft = Offset(0f, h * 0.23f),
                size = Size(armW * 1.15f, h * 0.56f),
                cornerRadius = CornerRadius(2.8.dp.toPx(), 2.8.dp.toPx()),
            )
            drawRoundRect(
                color = borderColor,
                topLeft = Offset(0f, h * 0.23f),
                size = Size(armW * 1.15f, h * 0.56f),
                cornerRadius = CornerRadius(2.8.dp.toPx(), 2.8.dp.toPx()),
                style = Stroke(width = 1.2.dp.toPx()),
            )

            // Right armrest
            drawRoundRect(
                color = fillColor,
                topLeft = Offset(w - armW * 1.15f, h * 0.23f),
                size = Size(armW * 1.15f, h * 0.56f),
                cornerRadius = CornerRadius(2.8.dp.toPx(), 2.8.dp.toPx()),
            )
            drawRoundRect(
                color = borderColor,
                topLeft = Offset(w - armW * 1.15f, h * 0.23f),
                size = Size(armW * 1.15f, h * 0.56f),
                cornerRadius = CornerRadius(2.8.dp.toPx(), 2.8.dp.toPx()),
                style = Stroke(width = 1.2.dp.toPx()),
            )

            // Bottom backrest band
            drawRoundRect(
                color = borderColor,
                topLeft = Offset(bodyLeft + 1.5.dp.toPx(), h - 5.2.dp.toPx()),
                size = Size(bodyW - 3.dp.toPx(), 3.dp.toPx()),
                cornerRadius = CornerRadius(2.dp.toPx(), 2.dp.toPx()),
            )
        }

        Text(
            text = displayNumber,
            fontSize = if (displayNumber.length > 3) 9.5.sp else 11.5.sp,
            fontWeight = FontWeight.ExtraBold,
            color = textColor,
            textAlign = TextAlign.Center,
            maxLines = 1,
            modifier = Modifier.padding(bottom = 3.dp),
        )
    }
}
