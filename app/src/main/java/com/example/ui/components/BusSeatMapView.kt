package com.example.ui.components

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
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
    val maxRowCols = remember(coachRows) { coachRows.maxOfOrNull { it.size } ?: 5 }
    val isNarrowCoach = maxRowCols <= 4

    Box(
        modifier = modifier.fillMaxWidth(),
        contentAlignment = Alignment.Center,
    ) {
        Surface(
            modifier = Modifier.widthIn(
                min = if (isNarrowCoach) 240.dp else 276.dp,
                max = if (isNarrowCoach) 248.dp else 294.dp,
            ),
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
                    // Steering wheel aligned cleanly directly above far-left Seat 1
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 12.dp, vertical = 2.dp),
                        horizontalArrangement = if (seatMap.driverOnLeft) Arrangement.Start else Arrangement.End,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        SteeringWheelIcon(
                            color = Color(0xFF64748B),
                            modifier = Modifier.size(22.dp),
                        )
                    }

                    // Dynamic coach rows: 2+2 or 2+1 rows keep aligned left/right columns with aisle;
                    // back row distributes evenly across the bus width.
                    coachRows.forEach { rowSlots ->
                        val aisleIndex = rowSlots.indexOf(CoachSlot.Aisle)
                        if (aisleIndex >= 0) {
                            val leftSlots = rowSlots.subList(0, aisleIndex)
                            val rightSlots = rowSlots.subList(aisleIndex + 1, rowSlots.size)
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Row(
                                    horizontalArrangement = Arrangement.spacedBy(if (isNarrowCoach) 9.dp else 0.dp),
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
                                Spacer(modifier = Modifier.weight(1f))
                                Row(
                                    horizontalArrangement = Arrangement.spacedBy(if (isNarrowCoach) 9.dp else 0.dp),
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
                                modifier = Modifier.fillMaxWidth(),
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
            if (seat.type == SeatType.DOOR) {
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
            } else {
                SeatCell(
                    seat = seat,
                    isSelected = seat.id in selectedSeatIds,
                    isArabic = isArabic,
                    onClick = { onSeatClick(seat) },
                )
            }
        }
        CoachSlot.Aisle, CoachSlot.Empty -> {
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
    val displayNumber = remember(seat.seatNumber, isArabic) {
        SeatLayoutCalculator.formatSeatDisplay(seat.seatNumber, isArabic)
    }

    val (fillColor, borderColor, textColor) = when {
        isSelected -> Triple(
            semantic.seatSelectedFill,
            semantic.seatSelectedBorder,
            Color.White,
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
            Color(0xFF0F172A),
        )
        else -> Triple(
            semantic.seatUnavailableFill,
            semantic.seatUnavailableBorder,
            Color(0xFF94A3B8),
        )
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
                    "مقعد $displayNumber، $statusText"
                } else {
                    "Seat $displayNumber, $statusText"
                }
            }
            .testTag("seat_cell_${seat.seatNumber}"),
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
