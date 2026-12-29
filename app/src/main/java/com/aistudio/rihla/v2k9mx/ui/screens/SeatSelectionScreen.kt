package com.aistudio.rihla.v2k9mx.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.GridView
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.TouchApp
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.aistudio.rihla.v2k9mx.R
import com.aistudio.rihla.v2k9mx.data.BusSeat
import com.aistudio.rihla.v2k9mx.ui.BookingExtrasState
import com.aistudio.rihla.v2k9mx.ui.theme.BrandBlue
import com.aistudio.rihla.v2k9mx.ui.theme.BrandNavy
import com.aistudio.rihla.v2k9mx.ui.theme.LightBorder
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccess
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccessSoft
import java.util.Locale
import kotlin.math.round

// Exact website TRS seat colors (assets/css/app.css lines 2335-2374)
private val SeatStrokeBlue = Color(0xFF00539A)
private val SeatAvailableFill = Color(0xFFDCE9F8)
private val SeatSelectedFill = Color(0xFF22C55E)
private val SeatSelectedText = Color(0xFF04310F)
private val SeatBusyFill = Color(0xFFC3CCD8)
private val SeatMaleFill = Color(0xFF1F9CF0)
private val SeatFemaleFill = Color(0xFFEF5A94)
private val SeatFrozenFill = Color(0xFF5B6672)
private val SeatFrozenText = Color(0xFFF1F5F9)
private val SeatDarkText = Color(0xFF0B1F2E)
private val SteeringOutline = Color(0xFF202020)
private val SteeringFill = Color(0xFF647A97)
private val BusShellBorder = Color(0xFFE1E1E1)

private const val TRS_CUSHION_PATH =
    "M106.1,128H14.9C7.8,128,2,122.2,2,115.1V34.8c0-7.1,5.8-12.9,12.9-12.9h91.2c7.1,0,12.9,5.8,12.9,12.9v80.3C119,122.2,113.2,128,106.1,128z"
private const val TRS_FRAME_PATH =
    "M123,20.6c-2.4,0-4.5,0.7-6.3,1.9c0.1-0.6,0.3-1.3,0.3-1.9v0c0-5.2-4.2-9.6-9.6-9.6H44.2C38.8,11,34,15.3,34,20.6v0c0,5.2,4.8,9.4,10.2,9.4h63.2c1.8,0,3.6-0.5,5.1-1.3c-0.3,1.1-0.5,2.2-0.5,3.4v87c0,0.8,0.1,1.5,0.2,2.2c-1.3-0.7-2.8-1.2-4.4-1.2H43.9c-5.2,0-9.5,4.3-9.5,9.5s4.2,9.5,9.5,9.5h63.9c5.2,0,9.5-4.2,9.5-9.4c0-0.4,0-0.7-0.1-1c1.8,1.2,3.5,1.9,5.8,1.9c6.3,0,11-5.1,11-11.5V32C134,25.7,129.3,20.6,123,20.6z"
private const val STEERING_SPOKES_PATH =
    "M32 22c9.1 0 16.3 4 21.3 4A21.6 21.6 0 0 0 32 10a21.6 21.6 0 0 0-21.3 16c4.9 0 12.2-4 21.3-4zm6 14c-2.6 3.6-1.3 11.1.9 16.9C47.4 50 53.6 43.4 54 34c-4.3 0-14.4-.3-16 2zm-12 0c2.6 3.6 1.3 11.1-.9 16.9C16.6 50 10.3 43.4 10 34c4.3 0 14.4-.3 16 2z"

private data class SeatRowSpec(
    val left: List<Int> = emptyList(),
    val right: List<Int> = emptyList(),
    val center: List<Int> = emptyList()
)

// Exact website 32-seat and 52-seat layouts (assets/js/app.js lines 629-656)
private val WEB_SEAT_LAYOUT_32 = listOf(
    SeatRowSpec(left = listOf(0, 1), right = listOf(2)),
    SeatRowSpec(left = listOf(5, 4), right = listOf(3)),
    SeatRowSpec(left = listOf(8, 7), right = listOf(6)),
    SeatRowSpec(left = listOf(10, 9)),
    SeatRowSpec(left = listOf(12, 11)),
    SeatRowSpec(left = listOf(14, 13), right = listOf(24)),
    SeatRowSpec(left = listOf(17, 16), right = listOf(15)),
    SeatRowSpec(left = listOf(20, 19), right = listOf(18)),
    SeatRowSpec(left = listOf(23, 22), right = listOf(21)),
    SeatRowSpec(left = listOf(27, 26), right = listOf(25)),
    SeatRowSpec(center = listOf(31, 30, 29, 28))
)

private val WEB_SEAT_LAYOUT_52 = listOf(
    SeatRowSpec(left = listOf(0), right = listOf(1, 2)),
    SeatRowSpec(left = listOf(6, 5), right = listOf(4, 3)),
    SeatRowSpec(left = listOf(10, 9), right = listOf(8, 7)),
    SeatRowSpec(left = listOf(14, 13), right = listOf(12, 11)),
    SeatRowSpec(left = listOf(18, 17), right = listOf(16, 15)),
    SeatRowSpec(left = listOf(22, 21), right = listOf(20, 19)),
    SeatRowSpec(left = listOf(26, 25), right = listOf(24, 23)),
    SeatRowSpec(left = listOf(30, 29), right = listOf(28, 27)),
    SeatRowSpec(left = listOf(34, 33), right = listOf(32, 31)),
    SeatRowSpec(left = listOf(38, 37), right = listOf(36, 35)),
    SeatRowSpec(left = listOf(42, 41), right = listOf(40, 39)),
    SeatRowSpec(left = listOf(46, 45), right = listOf(44, 43)),
    SeatRowSpec(center = listOf(51, 50, 49, 48, 47))
)

private data class ResolvedSeatRow(
    val left: List<BusSeat> = emptyList(),
    val right: List<BusSeat> = emptyList(),
    val center: List<BusSeat> = emptyList(),
    val isFrontSingleLeft: Boolean = false
)

private fun buildWebOrderedRows(rawSeats: List<BusSeat>): List<ResolvedSeatRow> {
    if (rawSeats.isEmpty()) return emptyList()
    // Match assets/js/app.js line 703 exact sort order
    val ordered = rawSeats.sortedWith(
        compareBy<BusSeat>({ if (it.row > 0) it.row else 1 }, { it.seatNumber })
    )
    val template = when (ordered.size) {
        32 -> WEB_SEAT_LAYOUT_32
        52 -> WEB_SEAT_LAYOUT_52
        else -> null
    }
    if (template != null) {
        return template.map { spec ->
            if (spec.center.isNotEmpty()) {
                ResolvedSeatRow(center = spec.center.mapNotNull { ordered.getOrNull(it) })
            } else {
                ResolvedSeatRow(
                    left = spec.left.mapNotNull { ordered.getOrNull(it) },
                    right = spec.right.mapNotNull { ordered.getOrNull(it) },
                    isFrontSingleLeft = spec.left.size == 1
                )
            }
        }
    }
    // Generic fallback matching assets/js/app.js lines 672-674
    val byRow = ordered.groupBy { if (it.row > 0) it.row else 1 }
    return byRow.values.map { rowSeats ->
        if (rowSeats.size >= 5) {
            ResolvedSeatRow(center = rowSeats)
        } else {
            ResolvedSeatRow(
                left = rowSeats.take(2),
                right = rowSeats.drop(2).take(2)
            )
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SeatSelectionScreen(
    state: BookingExtrasState,
    maxPassengers: Int,
    onBack: () -> Unit,
    onReload: () -> Unit,
    onToggleSeat: (BusSeat) -> Unit,
    onContinue: () -> Unit,
    modifier: Modifier = Modifier
) {
    BackHandler(onBack = onBack)
    val trip = state.activeTrip
    val unitPrice = trip?.priceAmount ?: 0.0
    val totalPrice = state.selectedSeats.sumOf { it.priceAmount ?: unitPrice }
    val currency = state.seatMap?.currencyCode ?: trip?.currency ?: "SAR"
    val allSeats = state.seatMap?.seats.orEmpty()
    val totalSeats = allSeats.size.takeIf { it > 0 } ?: (trip?.totalSeats ?: 0)
    val availableSeats = allSeats.count { it.status == "available" }

    val cushionPath = remember { PathParser().parsePathString(TRS_CUSHION_PATH).toPath() }
    val framePath = remember { PathParser().parsePathString(TRS_FRAME_PATH).toPath() }
    val steeringSpokesPath = remember { PathParser().parsePathString(STEERING_SPOKES_PATH).toPath() }
    val resolvedRows = remember(allSeats) { buildWebOrderedRows(allSeats) }

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        // Header
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .background(MaterialTheme.colorScheme.surface)
                .padding(horizontal = 8.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(onClick = onBack, modifier = Modifier.testTag("seats_back_button")) {
                Icon(
                    imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                    contentDescription = stringResource(R.string.cd_back),
                    tint = BrandNavy
                )
            }
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = "اختر مقعدك",
                    style = MaterialTheme.typography.titleLarge,
                    color = BrandNavy,
                    fontWeight = FontWeight.ExtraBold
                )
                if (trip != null) {
                    Text(
                        text = "${trip.originCity} ← ${trip.destinationCity} • حتى $maxPassengers مقعد",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
            IconButton(onClick = onReload, modifier = Modifier.testTag("seats_refresh_button")) {
                Icon(Icons.Filled.Refresh, contentDescription = "تحديث", tint = BrandBlue)
            }
        }

        when {
            state.isLoadingSeats -> Box(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth(),
                contentAlignment = Alignment.Center
            ) {
                CircularProgressIndicator(color = BrandNavy)
            }
            state.seatsError != null -> Box(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .padding(24.dp),
                contentAlignment = Alignment.Center
            ) {
                Surface(
                    shape = RoundedCornerShape(22.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(1.dp, LightBorder),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Column(
                        modifier = Modifier.padding(20.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        Text(state.seatsError, color = BrandNavy, textAlign = TextAlign.Center)
                        Button(onClick = onReload) { Text("إعادة المحاولة") }
                    }
                }
            }
            allSeats.isEmpty() -> Box(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .padding(24.dp),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = "لا توجد خريطة مقاعد متاحة لهذه الرحلة حاليًا.",
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    textAlign = TextAlign.Center
                )
            }
            else -> LazyColumn(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth(),
                contentPadding = PaddingValues(start = 14.dp, end = 14.dp, top = 12.dp, bottom = 24.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                // Website availability strip (.scs-stats)
                item {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        StatMiniBox(
                            icon = Icons.Filled.GridView,
                            label = "مقاعد الرحلة",
                            value = "$totalSeats",
                            accent = BrandNavy,
                            modifier = Modifier.weight(1f)
                        )
                        StatMiniBox(
                            icon = Icons.Filled.CheckCircle,
                            label = "المتاح الآن",
                            value = "$availableSeats",
                            accent = StatusSuccess,
                            modifier = Modifier.weight(1f)
                        )
                        StatMiniBox(
                            icon = Icons.Filled.TouchApp,
                            label = "المختار",
                            value = "${state.selectedSeats.size}",
                            accent = BrandBlue,
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                // Selected seats chips card (.seat-picked)
                item {
                    Surface(
                        shape = RoundedCornerShape(18.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(1.dp, LightBorder),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(
                            modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
                            verticalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(
                                    text = "المقاعد المختارة",
                                    fontSize = 12.5.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = BrandNavy
                                )
                                Text(
                                    text = if (state.selectedSeats.isEmpty()) "لم تختر بعد"
                                    else "${state.selectedSeats.size} / $maxPassengers",
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.ExtraBold,
                                    color = BrandBlue
                                )
                            }
                            if (state.selectedSeats.isNotEmpty()) {
                                FlowRow(
                                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                                    verticalArrangement = Arrangement.spacedBy(6.dp)
                                ) {
                                    state.selectedSeats.forEach { seat ->
                                        Surface(
                                            shape = RoundedCornerShape(8.dp),
                                            color = StatusSuccessSoft,
                                            border = BorderStroke(1.dp, StatusSuccess.copy(alpha = 0.45f)),
                                            modifier = Modifier
                                                .clip(RoundedCornerShape(8.dp))
                                                .clickable { onToggleSeat(seat) }
                                        ) {
                                            Row(
                                                modifier = Modifier.padding(horizontal = 9.dp, vertical = 5.dp),
                                                verticalAlignment = Alignment.CenterVertically,
                                                horizontalArrangement = Arrangement.spacedBy(4.dp)
                                            ) {
                                                Icon(
                                                    imageVector = Icons.Filled.Check,
                                                    contentDescription = null,
                                                    tint = StatusSuccess,
                                                    modifier = Modifier.size(13.dp)
                                                )
                                                Text(
                                                    text = seat.seatNumber,
                                                    fontSize = 12.sp,
                                                    fontWeight = FontWeight.ExtraBold,
                                                    color = Color(0xFF047857)
                                                )
                                            }
                                        }
                                    }
                                }
                            } else {
                                Text(
                                    text = "اضغط على مقعد متاح من المخطط بالأسفل",
                                    fontSize = 12.sp,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                        }
                    }
                }

                // Exact website bus shell (.seat-bus-shell)
                item {
                    BoxWithConstraints(
                        modifier = Modifier.fillMaxWidth(),
                        contentAlignment = Alignment.Center
                    ) {
                        val shellOuterMax = (maxWidth - 8.dp).coerceAtMost(380.dp)
                        val maxSeatsInRow = remember(resolvedRows) {
                            resolvedRows.maxOfOrNull { r ->
                                if (r.center.isNotEmpty()) r.center.size
                                else maxOf(r.left.size, 2) + maxOf(r.right.size, 1)
                            } ?: 4
                        }
                        val aisleWidth = 34.dp
                        val shellPadding = 12.dp
                        val availableForSeats = shellOuterMax - (shellPadding * 2)
                        val seatSlotSize = if (maxSeatsInRow >= 5) {
                            (availableForSeats / maxSeatsInRow).coerceIn(48.dp, 54.dp)
                        } else {
                            ((availableForSeats - aisleWidth) / 4).coerceIn(48.dp, 56.dp)
                        }

                        val busShape = RoundedCornerShape(
                            topStart = 44.dp,
                            topEnd = 44.dp,
                            bottomStart = 12.dp,
                            bottomEnd = 12.dp
                        )

                        Surface(
                            shape = busShape,
                            color = Color.White,
                            border = BorderStroke(1.dp, BusShellBorder),
                            modifier = Modifier
                                .shadow(
                                    elevation = 10.dp,
                                    shape = busShape,
                                    ambientColor = SeatStrokeBlue.copy(alpha = 0.2f),
                                    spotColor = SeatStrokeBlue.copy(alpha = 0.28f)
                                )
                                .testTag("web_bus_seat_shell")
                        ) {
                            // Force LTR inside bus cabin exactly like assets/css/app.css line 2344
                            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                                Column(
                                    modifier = Modifier.padding(
                                        horizontal = shellPadding,
                                        vertical = 14.dp
                                    ),
                                    horizontalAlignment = Alignment.CenterHorizontally,
                                    verticalArrangement = Arrangement.spacedBy(4.dp)
                                ) {
                                    // Front steering wheel aligned right (.bus-front justify-content: flex-end)
                                    Box(
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .padding(end = 6.dp, bottom = 6.dp),
                                        contentAlignment = Alignment.CenterEnd
                                    ) {
                                        SteeringWheelIcon(
                                            spokesPath = steeringSpokesPath,
                                            modifier = Modifier.size(width = 36.dp, height = 28.dp)
                                        )
                                    }

                                    // Exact rows from website layout
                                    resolvedRows.forEach { row ->
                                        if (row.center.isNotEmpty()) {
                                            Row(
                                                horizontalArrangement = Arrangement.Center,
                                                verticalAlignment = Alignment.CenterVertically
                                            ) {
                                                row.center.forEach { seat ->
                                                    TrsSeatItem(
                                                        seat = seat,
                                                        isSelected = state.selectedSeats.any { it.id == seat.id },
                                                        slotSize = seatSlotSize,
                                                        cushionPath = cushionPath,
                                                        framePath = framePath,
                                                        onClick = { onToggleSeat(seat) }
                                                    )
                                                }
                                            }
                                        } else {
                                            Row(
                                                horizontalArrangement = Arrangement.Center,
                                                verticalAlignment = Alignment.CenterVertically
                                            ) {
                                                // Left side (keep 2-seat width for front single seat alignment)
                                                Box(
                                                    modifier = if (row.isFrontSingleLeft) {
                                                        Modifier.width(seatSlotSize * 2)
                                                    } else {
                                                        Modifier
                                                    },
                                                    contentAlignment = Alignment.CenterStart
                                                ) {
                                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                                        row.left.forEach { seat ->
                                                            TrsSeatItem(
                                                                seat = seat,
                                                                isSelected = state.selectedSeats.any { it.id == seat.id },
                                                                slotSize = seatSlotSize,
                                                                cushionPath = cushionPath,
                                                                framePath = framePath,
                                                                onClick = { onToggleSeat(seat) }
                                                            )
                                                        }
                                                    }
                                                }

                                                // Aisle
                                                Spacer(modifier = Modifier.width(aisleWidth))

                                                // Right side (keep 1-seat spacer when empty so 2-seat rows stay aligned)
                                                if (row.right.isEmpty()) {
                                                    Spacer(modifier = Modifier.width(seatSlotSize))
                                                } else {
                                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                                        row.right.forEach { seat ->
                                                            TrsSeatItem(
                                                                seat = seat,
                                                                isSelected = state.selectedSeats.any { it.id == seat.id },
                                                                slotSize = seatSlotSize,
                                                                cushionPath = cushionPath,
                                                                framePath = framePath,
                                                                onClick = { onToggleSeat(seat) }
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
                }

                // Exact website legend (.seat-legend)
                item {
                    Surface(
                        shape = RoundedCornerShape(16.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(1.dp, LightBorder),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        FlowRow(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 12.dp, vertical = 10.dp),
                            horizontalArrangement = Arrangement.spacedBy(14.dp, Alignment.CenterHorizontally),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            WebLegendDot("متاح", SeatAvailableFill, SeatStrokeBlue)
                            WebLegendDot("ذكر", SeatMaleFill, null)
                            WebLegendDot("أنثى", SeatFemaleFill, null)
                            WebLegendDot("محجوز", SeatBusyFill, null)
                            WebLegendDot("غير متاح", SeatFrozenFill, null)
                            WebLegendDot("اختيارك", SeatSelectedFill, null)
                        }
                    }
                }
            }
        }

        // Bottom Checkout Summary Bar
        Surface(
            color = MaterialTheme.colorScheme.surface,
            shadowElevation = 10.dp,
            border = BorderStroke(1.dp, LightBorder),
            modifier = Modifier.fillMaxWidth()
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 12.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = if (state.selectedSeats.isEmpty()) "لم تختر مقاعد بعد"
                        else "المقاعد: ${state.selectedSeats.joinToString("، ") { it.seatNumber }}",
                        style = MaterialTheme.typography.bodyMedium,
                        color = BrandNavy,
                        fontWeight = FontWeight.SemiBold,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                    Text(
                        text = "${formatSeatPrice(totalPrice)} ${currencyLabel(currency)}",
                        style = MaterialTheme.typography.titleLarge,
                        color = BrandNavy,
                        fontWeight = FontWeight.Black
                    )
                }
                Spacer(Modifier.width(10.dp))
                Button(
                    onClick = onContinue,
                    enabled = state.selectedSeats.isNotEmpty(),
                    shape = RoundedCornerShape(16.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
                    modifier = Modifier
                        .height(50.dp)
                        .testTag("seats_continue_button")
                ) {
                    Text("المتابعة", color = Color.White, fontWeight = FontWeight.Bold)
                    Spacer(Modifier.width(6.dp))
                    Icon(
                        imageVector = Icons.AutoMirrored.Filled.ArrowForward,
                        contentDescription = null,
                        tint = Color.White,
                        modifier = Modifier.size(18.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun TrsSeatItem(
    seat: BusSeat,
    isSelected: Boolean,
    slotSize: Dp,
    cushionPath: Path,
    framePath: Path,
    onClick: () -> Unit
) {
    val isFrozen = seat.status == "unavailable"
    val isBooked = seat.status == "reserved"
    val gender = seat.occupantGender.lowercase()

    val cushionColor = when {
        isSelected -> SeatSelectedFill
        isFrozen -> SeatFrozenFill
        isBooked && gender == "male" -> SeatMaleFill
        isBooked && gender == "female" -> SeatFemaleFill
        isBooked -> SeatBusyFill
        else -> SeatAvailableFill
    }
    val textColor = when {
        isSelected -> SeatSelectedText
        isFrozen -> SeatFrozenText
        isBooked && (gender == "male" || gender == "female") -> Color.White
        else -> SeatDarkText
    }
    val stateDescription = when {
        isSelected -> "محدد"
        isFrozen -> "غير متاح"
        isBooked && gender == "male" -> "محجوز (ذكر)"
        isBooked && gender == "female" -> "محجوز (أنثى)"
        isBooked -> "محجوز"
        else -> "متاح"
    }

    Box(
        modifier = Modifier
            .size(slotSize)
            .clip(RoundedCornerShape(10.dp))
            .clickable(enabled = seat.isSelectable, onClick = onClick)
            .semantics {
                contentDescription = "مقعد ${seat.seatNumber} - $stateDescription"
            }
            .testTag("seat_tile_${seat.seatNumber}"),
        contentAlignment = Alignment.Center
    ) {
        val iconSize = (slotSize * 0.80f).coerceAtLeast(36.dp)
        Canvas(
            modifier = Modifier
                .size(iconSize)
                .rotate(90f)
        ) {
            val sx = size.width / 134f
            val sy = size.height / 148f
            val s = minOf(sx, sy)
            val dx = (size.width - 134f * s) / 2f
            val dy = (size.height - 148f * s) / 2f
            translate(left = dx, top = dy) {
                scale(scaleX = s, scaleY = s, pivot = androidx.compose.ui.geometry.Offset.Zero) {
                    drawPath(path = cushionPath, color = cushionColor)
                    drawPath(
                        path = cushionPath,
                        color = SeatStrokeBlue,
                        style = Stroke(width = 4.2f, cap = StrokeCap.Round, join = StrokeJoin.Round)
                    )
                    drawPath(path = framePath, color = Color.White)
                    drawPath(
                        path = framePath,
                        color = SeatStrokeBlue,
                        style = Stroke(width = 4.2f, cap = StrokeCap.Round, join = StrokeJoin.Round)
                    )
                }
            }
        }
        Text(
            text = seat.seatNumber,
            fontSize = 11.sp,
            fontWeight = FontWeight.ExtraBold,
            color = textColor,
            maxLines = 1,
            modifier = Modifier.padding(bottom = 2.dp)
        )
    }
}

@Composable
private fun SteeringWheelIcon(
    spokesPath: Path,
    modifier: Modifier = Modifier
) {
    Canvas(modifier = modifier) {
        val s = minOf(size.width / 64f, size.height / 64f)
        val dx = (size.width - 64f * s) / 2f
        val dy = (size.height - 64f * s) / 2f
        translate(left = dx, top = dy) {
            scale(scaleX = s, scaleY = s, pivot = androidx.compose.ui.geometry.Offset.Zero) {
                drawCircle(
                    color = SteeringOutline,
                    radius = 30f,
                    center = androidx.compose.ui.geometry.Offset(32f, 32f),
                    style = Stroke(width = 2.5f)
                )
                drawPath(path = spokesPath, color = SteeringFill)
                drawPath(
                    path = spokesPath,
                    color = SteeringOutline,
                    style = Stroke(width = 2.2f, cap = StrokeCap.Round, join = StrokeJoin.Round)
                )
            }
        }
    }
}

@Composable
private fun StatMiniBox(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    label: String,
    value: String,
    accent: Color,
    modifier: Modifier = Modifier
) {
    Surface(
        shape = RoundedCornerShape(14.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, LightBorder),
        modifier = modifier
    ) {
        Column(
            modifier = Modifier.padding(horizontal = 8.dp, vertical = 9.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(2.dp)
        ) {
            Icon(icon, contentDescription = null, tint = accent, modifier = Modifier.size(16.dp))
            Text(
                text = label,
                fontSize = 10.5.sp,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                maxLines = 1
            )
            Text(
                text = value,
                fontSize = 14.sp,
                fontWeight = FontWeight.Black,
                color = BrandNavy
            )
        }
    }
}

@Composable
private fun WebLegendDot(
    label: String,
    fillColor: Color,
    borderColor: Color?
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(5.dp)
    ) {
        Box(
            modifier = Modifier
                .size(13.dp)
                .clip(CircleShape)
                .background(fillColor)
                .then(
                    if (borderColor != null) Modifier.border(1.dp, borderColor, CircleShape)
                    else Modifier
                )
        )
        Text(
            text = label,
            fontSize = 11.5.sp,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            fontWeight = FontWeight.SemiBold
        )
    }
}

private fun formatSeatPrice(amount: Double): String =
    if (amount == round(amount)) amount.toInt().toString()
    else String.format(Locale.US, "%.2f", amount)

private fun currencyLabel(code: String): String = when (code.uppercase(Locale.US)) {
    "SAR" -> "ر.س"
    "YER" -> "ر.ي"
    "USD" -> "دولار"
    else -> code
}
