package com.aistudio.rihla.v2k9mx.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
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
import androidx.compose.material.icons.filled.AirlineSeatReclineNormal
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.aistudio.rihla.v2k9mx.R
import com.aistudio.rihla.v2k9mx.data.BusSeat
import com.aistudio.rihla.v2k9mx.ui.BookingExtrasState
import com.aistudio.rihla.v2k9mx.ui.theme.BrandBlue
import com.aistudio.rihla.v2k9mx.ui.theme.BrandNavy
import com.aistudio.rihla.v2k9mx.ui.theme.BrandSkyTint
import com.aistudio.rihla.v2k9mx.ui.theme.BrandTurquoise
import com.aistudio.rihla.v2k9mx.ui.theme.LightBorder
import com.aistudio.rihla.v2k9mx.ui.theme.LightSurfaceAlt
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccess
import com.aistudio.rihla.v2k9mx.ui.theme.StatusWarning
import java.util.Locale
import kotlin.math.round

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

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        // Header
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 8.dp, vertical = 8.dp),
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
                    text = "اختيار المقاعد",
                    style = MaterialTheme.typography.titleLarge,
                    color = BrandNavy,
                    fontWeight = FontWeight.ExtraBold
                )
                if (trip != null) {
                    Text(
                        text = "${trip.originCity} ← ${trip.destinationCity} • اختر حتى $maxPassengers",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
            IconButton(onClick = onReload, modifier = Modifier.testTag("seats_refresh_button")) {
                Icon(Icons.Filled.Refresh, contentDescription = "تحديث", tint = BrandBlue)
            }
        }

        // Legend
        FlowRow(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 4.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            LegendChip("متاح", BrandSkyTint, BrandNavy)
            LegendChip("محدد", StatusSuccess, Color.White)
            LegendChip("محجوز", Color(0xFF94A3B8), Color.White)
            LegendChip("VIP", BrandTurquoise, Color.White)
            LegendChip("سيدات", Color(0xFFEC4899), Color.White)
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
            state.seatMap == null || state.seatMap.seats.isEmpty() -> Box(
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
            else -> {
                val seats = state.seatMap.seats
                val rows = seats.groupBy { it.row }.toSortedMap()
                val cols = maxOf(state.seatMap.columns, (seats.maxOfOrNull { it.column } ?: 3) + 1)

                LazyColumn(
                    modifier = Modifier
                        .weight(1f)
                        .fillMaxWidth(),
                    contentPadding = PaddingValues(16.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    // Bus front driver banner
                    item {
                        Surface(
                            shape = RoundedCornerShape(topStart = 32.dp, topEnd = 32.dp, bottomStart = 14.dp, bottomEnd = 14.dp),
                            color = BrandNavy,
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 18.dp, vertical = 12.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Text(
                                    text = "مقدمة الحافلة • السائق",
                                    color = Color.White,
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 14.sp
                                )
                                Icon(
                                    imageVector = Icons.Filled.DirectionsBus,
                                    contentDescription = null,
                                    tint = Color.White
                                )
                            }
                        }
                    }

                    // Seat Rows
                    item {
                        Surface(
                            shape = RoundedCornerShape(22.dp),
                            color = MaterialTheme.colorScheme.surface,
                            border = BorderStroke(1.dp, LightBorder),
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Column(
                                modifier = Modifier.padding(14.dp),
                                verticalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                rows.forEach { (_, rowSeats) ->
                                    val byCol = rowSeats.associateBy { it.column }
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally)
                                    ) {
                                        for (c in 0 until cols) {
                                            val seat = byCol[c]
                                            if (seat == null || seat.type in setOf("aisle", "empty", "door")) {
                                                Spacer(
                                                    modifier = Modifier
                                                        .weight(1f)
                                                        .height(52.dp)
                                                )
                                            } else {
                                                val isSelected = state.selectedSeats.any { it.id == seat.id }
                                                SeatTile(
                                                    seat = seat,
                                                    isSelected = isSelected,
                                                    onClick = { onToggleSeat(seat) },
                                                    modifier = Modifier.weight(1f)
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
                        maxLines = 1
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
private fun SeatTile(
    seat: BusSeat,
    isSelected: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val bg = when {
        isSelected -> StatusSuccess
        seat.status == "reserved" -> Color(0xFF94A3B8)
        seat.status == "unavailable" -> Color(0xFF334155)
        seat.type == "vip" -> BrandTurquoise.copy(alpha = 0.22f)
        seat.type == "ladies" -> Color(0xFFEC4899).copy(alpha = 0.20f)
        seat.type == "driver" -> StatusWarning.copy(alpha = 0.2f)
        else -> BrandSkyTint
    }
    val fg = when {
        isSelected -> Color.White
        seat.status in setOf("reserved", "unavailable") -> Color.White
        seat.type == "ladies" -> Color(0xFFBE185D)
        seat.type == "vip" -> Color(0xFF0F766E)
        else -> BrandNavy
    }

    Surface(
        shape = RoundedCornerShape(12.dp),
        color = bg,
        border = BorderStroke(
            width = if (isSelected) 2.dp else 1.dp,
            color = if (isSelected) StatusSuccess else LightBorder
        ),
        modifier = modifier
            .height(52.dp)
            .clip(RoundedCornerShape(12.dp))
            .clickable(enabled = seat.isSelectable, onClick = onClick)
            .testTag("seat_tile_${seat.seatNumber}")
    ) {
        Column(
            modifier = Modifier.fillMaxSize(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Icon(
                imageVector = Icons.Filled.AirlineSeatReclineNormal,
                contentDescription = "مقعد ${seat.seatNumber}",
                tint = fg,
                modifier = Modifier.size(18.dp)
            )
            Text(
                text = seat.seatNumber,
                fontSize = 11.sp,
                fontWeight = FontWeight.Bold,
                color = fg
            )
        }
    }
}

@Composable
private fun LegendChip(label: String, color: Color, contentColor: Color) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(5.dp)
    ) {
        Box(
            modifier = Modifier
                .size(14.dp)
                .clip(CircleShape)
                .background(color)
        )
        Text(label, fontSize = 11.5.sp, color = MaterialTheme.colorScheme.onSurfaceVariant, fontWeight = FontWeight.Medium)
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
