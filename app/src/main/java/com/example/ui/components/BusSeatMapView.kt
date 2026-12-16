package com.example.ui.components

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.DoorFront
import androidx.compose.material3.HorizontalDivider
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
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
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
    Surface(
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        color = semantic.tripCardSurface,
        border = BorderStroke(1.dp, semantic.tripCardBorder),
    ) {
        FlowRow(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 12.dp, vertical = 10.dp),
            horizontalArrangement = Arrangement.spacedBy(10.dp, Alignment.CenterHorizontally),
            verticalArrangement = Arrangement.spacedBy(8.dp),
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
        horizontalArrangement = Arrangement.spacedBy(5.dp),
    ) {
        Canvas(modifier = Modifier.size(16.dp)) {
            val w = size.width
            val h = size.height
            val armW = w * 0.14f
            drawRoundRect(
                color = fillColor,
                topLeft = Offset(armW * 0.6f, 1.dp.toPx()),
                size = Size(w - armW * 1.2f, h - 3.dp.toPx()),
                cornerRadius = CornerRadius(3.5.dp.toPx(), 3.5.dp.toPx()),
            )
            drawRoundRect(
                color = borderColor,
                topLeft = Offset(armW * 0.6f, 1.dp.toPx()),
                size = Size(w - armW * 1.2f, h - 3.dp.toPx()),
                cornerRadius = CornerRadius(3.5.dp.toPx(), 3.5.dp.toPx()),
                style = Stroke(width = 1.dp.toPx()),
            )
            drawRoundRect(
                color = borderColor,
                topLeft = Offset(armW * 0.8f, h - 3.2.dp.toPx()),
                size = Size(w - armW * 1.6f, 2.dp.toPx()),
                cornerRadius = CornerRadius(1.dp.toPx(), 1.dp.toPx()),
            )
        }
        Text(
            text = label,
            color = semantic.tripCardTextPrimary.copy(alpha = 0.86f),
            fontSize = 11.sp,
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
    val hasExplicitDoors = remember(seatMap.seats) {
        seatMap.seats.any { it.type == SeatType.DOOR }
    }

    BoxWithConstraints(
        modifier = modifier.fillMaxWidth(),
        contentAlignment = Alignment.Center,
    ) {
        // 48.dp min touch target per seat slot + 28.dp inner horizontal padding + 14.dp mirrors
        val minChassisForSlots = (maxSlotsInRow * 48 + 30).dp
        val preferredMaxChassis = when {
            maxSlotsInRow <= 3 -> 252.dp // 1+1 compact cabin
            maxSlotsInRow == 4 -> 292.dp // 2+1 / 1+2 cabin
            maxSlotsInRow == 5 -> 322.dp // 2+2 & 5-seat back row
            else -> (maxSlotsInRow * 52 + 30).dp
        }
        val availableForChassis = (maxWidth - 14.dp).coerceAtLeast(minOf(minChassisForSlots, maxWidth))
        val chassisWidth = availableForChassis.coerceAtMost(preferredMaxChassis)
            .coerceAtLeast(minOf(minChassisForSlots, availableForChassis))
        val needsHorizontalScroll = minChassisForSlots > availableForChassis
        val hScrollState = rememberScrollState()

        Row(
            verticalAlignment = Alignment.Top,
            horizontalArrangement = Arrangement.Center,
        ) {
            // Left coach side-view mirror
            CoachSideMirror(
                isLeft = true,
                borderColor = semantic.seatBusBorder,
                bodyColor = semantic.tripCardInnerSurface,
                modifier = Modifier.padding(top = 34.dp),
            )

            Surface(
                modifier = Modifier.width(chassisWidth),
                shape = RoundedCornerShape(
                    topStart = 44.dp,
                    topEnd = 44.dp,
                    bottomStart = 28.dp,
                    bottomEnd = 28.dp,
                ),
                color = semantic.seatBusChassis,
                border = BorderStroke(1.5.dp, semantic.seatBusBorder),
                shadowElevation = 12.dp,
            ) {
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 13.dp, vertical = 12.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        // Front Panoramic Windshield & Headlight Trim
                        CoachFrontWindshield(
                            isArabic = isArabic,
                            accentCyan = semantic.tripCardCyanAccent,
                            accentGold = semantic.tripCardGoldStart,
                            innerSurface = semantic.tripCardInnerSurface,
                            borderColor = semantic.seatBusBorder,
                        )

                        // Driver Cockpit + Layout Pill + Entrance Door Zone
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 4.dp),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            val driverBadge: @Composable () -> Unit = {
                                CockpitStationPill(
                                    label = if (isArabic) "السائق" else "Driver",
                                    isArabic = isArabic,
                                    surfaceColor = semantic.tripCardInnerSurface,
                                    borderColor = semantic.seatBusBorder,
                                ) {
                                    SteeringWheelIcon(
                                        color = semantic.tripCardCyanAccent,
                                        modifier = Modifier.size(18.dp),
                                    )
                                }
                            }
                            val doorBadge: @Composable () -> Unit = {
                                if (!hasExplicitDoors) {
                                    CockpitStationPill(
                                        label = if (isArabic) "الباب" else "Door",
                                        isArabic = isArabic,
                                        surfaceColor = semantic.tripCardInnerSurface,
                                        borderColor = semantic.seatBusBorder,
                                    ) {
                                        Icon(
                                            imageVector = Icons.Filled.DoorFront,
                                            contentDescription = if (isArabic) "باب الحافلة" else "Bus door",
                                            tint = semantic.tripCardGoldStart,
                                            modifier = Modifier.size(17.dp),
                                        )
                                    }
                                } else {
                                    Spacer(modifier = Modifier.width(34.dp))
                                }
                            }

                            if (seatMap.driverOnLeft) {
                                driverBadge()
                                BusLayoutBadge(text = layoutSummary, isArabic = isArabic)
                                doorBadge()
                            } else {
                                doorBadge()
                                BusLayoutBadge(text = layoutSummary, isArabic = isArabic)
                                driverBadge()
                            }
                        }

                        HorizontalDivider(
                            thickness = 1.dp,
                            color = semantic.seatBusBorder.copy(alpha = 0.85f),
                            modifier = Modifier.padding(horizontal = 6.dp),
                        )

                        val rowsContentModifier = if (needsHorizontalScroll) {
                            Modifier
                                .fillMaxWidth()
                                .horizontalScroll(hScrollState)
                        } else {
                            Modifier.fillMaxWidth()
                        }

                        // Passenger Deck with subtle center aisle corridor runner
                        val aisleTint = semantic.tripCardInnerSurface.copy(alpha = 0.72f)
                        val aisleGuideColor = semantic.tripCardCyanAccent.copy(alpha = 0.22f)

                        Column(
                            modifier = rowsContentModifier,
                            verticalArrangement = Arrangement.spacedBy(6.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                        ) {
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
                                            horizontalArrangement = Arrangement.spacedBy(2.dp),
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
                                        // Center Aisle Corridor Segment
                                        Box(
                                            modifier = Modifier
                                                .weight(1f)
                                                .height(48.dp)
                                                .padding(horizontal = 4.dp)
                                                .clip(RoundedCornerShape(8.dp))
                                                .background(aisleTint)
                                                .drawBehind {
                                                    val midX = size.width / 2f
                                                    drawLine(
                                                        color = aisleGuideColor,
                                                        start = Offset(midX, 4.dp.toPx()),
                                                        end = Offset(midX, size.height - 4.dp.toPx()),
                                                        strokeWidth = 1.5.dp.toPx(),
                                                        pathEffect = PathEffect.dashPathEffect(
                                                            floatArrayOf(5.dp.toPx(), 5.dp.toPx()),
                                                            0f,
                                                        ),
                                                    )
                                                },
                                        )
                                        Row(
                                            horizontalArrangement = Arrangement.spacedBy(2.dp),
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
                                    // Full-width row (e.g. 5-seat back bench or multi-aisle row)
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

                        // Rear Coach Bumper & Tail Lights
                        CoachRearTailZone(
                            isArabic = isArabic,
                            tailLightColor = semantic.error.copy(alpha = 0.65f),
                            borderColor = semantic.seatBusBorder,
                            mutedTextColor = semantic.tripCardTextMuted,
                        )
                    }
                }
            }

            // Right coach side-view mirror
            CoachSideMirror(
                isLeft = false,
                borderColor = semantic.seatBusBorder,
                bodyColor = semantic.tripCardInnerSurface,
                modifier = Modifier.padding(top = 34.dp),
            )
        }
    }
}

@Composable
private fun CoachSideMirror(
    isLeft: Boolean,
    borderColor: Color,
    bodyColor: Color,
    modifier: Modifier = Modifier,
) {
    Surface(
        modifier = modifier
            .width(7.dp)
            .height(22.dp),
        shape = if (isLeft) {
            RoundedCornerShape(topStart = 5.dp, bottomStart = 5.dp)
        } else {
            RoundedCornerShape(topEnd = 5.dp, bottomEnd = 5.dp)
        },
        color = bodyColor,
        border = BorderStroke(1.dp, borderColor),
    ) {}
}

@Composable
private fun CoachFrontWindshield(
    isArabic: Boolean,
    accentCyan: Color,
    accentGold: Color,
    innerSurface: Color,
    borderColor: Color,
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(24.dp)
            .clip(
                RoundedCornerShape(
                    topStart = 28.dp,
                    topEnd = 28.dp,
                    bottomStart = 10.dp,
                    bottomEnd = 10.dp,
                ),
            )
            .background(
                Brush.verticalGradient(
                    colors = listOf(
                        accentCyan.copy(alpha = 0.22f),
                        innerSurface.copy(alpha = 0.95f),
                    ),
                ),
            )
            .drawBehind {
                // Subtle panoramic glass outline
                val path = Path().apply {
                    moveTo(10.dp.toPx(), size.height - 2.dp.toPx())
                    quadraticTo(size.width / 2f, 2.dp.toPx(), size.width - 10.dp.toPx(), size.height - 2.dp.toPx())
                }
                drawPath(
                    path = path,
                    color = accentCyan.copy(alpha = 0.35f),
                    style = Stroke(width = 1.2.dp.toPx(), cap = StrokeCap.Round),
                )
                // Headlight pips on outer front corners
                drawRoundRect(
                    color = accentGold.copy(alpha = 0.85f),
                    topLeft = Offset(8.dp.toPx(), 4.dp.toPx()),
                    size = Size(18.dp.toPx(), 3.dp.toPx()),
                    cornerRadius = CornerRadius(2.dp.toPx(), 2.dp.toPx()),
                )
                drawRoundRect(
                    color = accentGold.copy(alpha = 0.85f),
                    topLeft = Offset(size.width - 26.dp.toPx(), 4.dp.toPx()),
                    size = Size(18.dp.toPx(), 3.dp.toPx()),
                    cornerRadius = CornerRadius(2.dp.toPx(), 2.dp.toPx()),
                )
                drawRoundRect(
                    color = borderColor.copy(alpha = 0.55f),
                    topLeft = Offset(0f, 0f),
                    size = size,
                    cornerRadius = CornerRadius(28.dp.toPx(), 28.dp.toPx()),
                    style = Stroke(width = 1.dp.toPx()),
                )
            },
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = if (isArabic) "مقدمة الحافلة" else "Front",
            color = accentCyan.copy(alpha = 0.92f),
            fontSize = 9.5.sp,
            fontWeight = FontWeight.Bold,
            maxLines = 1,
        )
    }
}

@Composable
private fun CockpitStationPill(
    label: String,
    isArabic: Boolean,
    surfaceColor: Color,
    borderColor: Color,
    icon: @Composable () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val dir = if (isArabic) LayoutDirection.Rtl else LayoutDirection.Ltr
    CompositionLocalProvider(LocalLayoutDirection provides dir) {
        Surface(
            shape = RoundedCornerShape(12.dp),
            color = surfaceColor,
            border = BorderStroke(1.dp, borderColor),
        ) {
            Column(
                modifier = Modifier.padding(horizontal = 8.dp, vertical = 5.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(2.dp),
            ) {
                icon()
                Text(
                    text = label,
                    color = semantic.tripCardTextMuted,
                    fontSize = 8.5.sp,
                    fontWeight = FontWeight.SemiBold,
                    maxLines = 1,
                )
            }
        }
    }
}

@Composable
private fun CoachRearTailZone(
    isArabic: Boolean,
    tailLightColor: Color,
    borderColor: Color,
    mutedTextColor: Color,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(top = 4.dp, start = 8.dp, end = 8.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(
            modifier = Modifier
                .width(24.dp)
                .height(4.dp)
                .clip(RoundedCornerShape(999.dp))
                .background(tailLightColor),
        )
        Text(
            text = if (isArabic) "مؤخرة الحافلة" else "Rear Cabin",
            color = mutedTextColor.copy(alpha = 0.72f),
            fontSize = 9.sp,
            fontWeight = FontWeight.Medium,
            maxLines = 1,
        )
        Box(
            modifier = Modifier
                .width(24.dp)
                .height(4.dp)
                .clip(RoundedCornerShape(999.dp))
                .background(tailLightColor),
        )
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
            border = BorderStroke(1.dp, semantic.tripCardCyanAccent.copy(alpha = 0.45f)),
        ) {
            Text(
                text = text,
                color = semantic.tripCardTextPrimary,
                fontSize = 10.5.sp,
                fontWeight = FontWeight.Bold,
                maxLines = 1,
                modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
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
    val displayNumber = remember(seat.displayNumber, seat.seatNumber, isArabic) {
        SeatLayoutCalculator.formatSeatDisplay(seat.displayNumber.ifBlank { seat.seatNumber }, isArabic)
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
            semantic.tripCardTextMuted,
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
        targetValue = if (isSelected) 1.08f else 1f,
        animationSpec = spring(dampingRatio = 0.62f, stiffness = 500f),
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
            .testTag("seat_cell_${seat.displayNumber.ifBlank { seat.seatNumber }}"),
        contentAlignment = Alignment.Center,
    ) {
        // Ergonomic top-down luxury coach armchair silhouette
        Canvas(modifier = Modifier.size(width = 41.dp, height = 42.dp)) {
            val w = size.width
            val h = size.height
            val armW = w * 0.135f
            val bodyLeft = armW * 0.56f
            val bodyW = w - armW * 1.12f

            // Soft selection aura
            if (isSelected) {
                drawRoundRect(
                    color = borderColor.copy(alpha = 0.32f),
                    topLeft = Offset(0f, 0f),
                    size = Size(w, h),
                    cornerRadius = CornerRadius(10.dp.toPx(), 10.dp.toPx()),
                )
            }

            // Main contoured seat cushion
            drawRoundRect(
                brush = Brush.verticalGradient(
                    colors = listOf(
                        fillColor,
                        fillColor.copy(alpha = 0.88f),
                    ),
                ),
                topLeft = Offset(bodyLeft, 2.dp.toPx()),
                size = Size(bodyW, h - 5.5.dp.toPx()),
                cornerRadius = CornerRadius(7.5.dp.toPx(), 7.5.dp.toPx()),
            )
            drawRoundRect(
                color = borderColor.copy(alpha = 0.85f),
                topLeft = Offset(bodyLeft, 2.dp.toPx()),
                size = Size(bodyW, h - 5.5.dp.toPx()),
                cornerRadius = CornerRadius(7.5.dp.toPx(), 7.5.dp.toPx()),
                style = Stroke(width = if (isSelected) 1.7.dp.toPx() else 1.25.dp.toPx()),
            )

            // Front cushion edge highlight
            drawLine(
                color = Color.White.copy(alpha = if (isSelected) 0.45f else 0.25f),
                start = Offset(bodyLeft + 5.dp.toPx(), 4.dp.toPx()),
                end = Offset(bodyLeft + bodyW - 5.dp.toPx(), 4.dp.toPx()),
                strokeWidth = 1.2.dp.toPx(),
                cap = StrokeCap.Round,
            )

            // Left sculpted armrest
            drawRoundRect(
                color = fillColor,
                topLeft = Offset(0.5.dp.toPx(), h * 0.22f),
                size = Size(armW * 1.12f, h * 0.54f),
                cornerRadius = CornerRadius(3.dp.toPx(), 3.dp.toPx()),
            )
            drawRoundRect(
                color = borderColor,
                topLeft = Offset(0.5.dp.toPx(), h * 0.22f),
                size = Size(armW * 1.12f, h * 0.54f),
                cornerRadius = CornerRadius(3.dp.toPx(), 3.dp.toPx()),
                style = Stroke(width = 1.15.dp.toPx()),
            )

            // Right sculpted armrest
            drawRoundRect(
                color = fillColor,
                topLeft = Offset(w - armW * 1.12f - 0.5.dp.toPx(), h * 0.22f),
                size = Size(armW * 1.12f, h * 0.54f),
                cornerRadius = CornerRadius(3.dp.toPx(), 3.dp.toPx()),
            )
            drawRoundRect(
                color = borderColor,
                topLeft = Offset(w - armW * 1.12f - 0.5.dp.toPx(), h * 0.22f),
                size = Size(armW * 1.12f, h * 0.54f),
                cornerRadius = CornerRadius(3.dp.toPx(), 3.dp.toPx()),
                style = Stroke(width = 1.15.dp.toPx()),
            )

            // Contoured backrest + headrest pillow
            drawRoundRect(
                color = borderColor,
                topLeft = Offset(bodyLeft + 1.5.dp.toPx(), h - 6.dp.toPx()),
                size = Size(bodyW - 3.dp.toPx(), 4.2.dp.toPx()),
                cornerRadius = CornerRadius(2.5.dp.toPx(), 2.5.dp.toPx()),
            )
            drawRoundRect(
                color = fillColor.copy(alpha = 0.5f),
                topLeft = Offset(bodyLeft + bodyW * 0.26f, h - 5.2.dp.toPx()),
                size = Size(bodyW * 0.48f, 2.2.dp.toPx()),
                cornerRadius = CornerRadius(1.2.dp.toPx(), 1.2.dp.toPx()),
            )
        }

        // Subtle VIP gold indicator pip when available
        if (seat.type == SeatType.VIP && seat.status == SeatStatus.AVAILABLE && !isSelected) {
            Box(
                modifier = Modifier
                    .align(Alignment.TopEnd)
                    .padding(top = 6.dp, end = 7.dp)
                    .size(5.dp)
                    .clip(CircleShape)
                    .background(semantic.seatVip),
            )
        }

        Text(
            text = displayNumber,
            fontSize = when {
                displayNumber.length >= 4 -> 9.5.sp
                displayNumber.length == 3 -> 11.sp
                else -> 13.sp
            },
            fontWeight = FontWeight.ExtraBold,
            color = textColor,
            textAlign = TextAlign.Center,
            maxLines = 1,
            modifier = Modifier.padding(bottom = 4.dp),
        )
    }
}
