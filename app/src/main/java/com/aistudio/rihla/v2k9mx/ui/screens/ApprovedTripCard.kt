package com.aistudio.rihla.v2k9mx.ui.screens

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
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
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.AltRoute
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.GridView
import androidx.compose.material.icons.filled.Public
import androidx.compose.material.icons.filled.Star
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.aistudio.rihla.v2k9mx.data.TripItem
import com.aistudio.rihla.v2k9mx.ui.theme.BrandBlue
import com.aistudio.rihla.v2k9mx.ui.theme.BrandGold
import com.aistudio.rihla.v2k9mx.ui.theme.BrandNavy
import com.aistudio.rihla.v2k9mx.ui.theme.BrandSkyTint
import com.aistudio.rihla.v2k9mx.ui.theme.LightBorder
import com.aistudio.rihla.v2k9mx.ui.theme.LightSurfaceAlt
import com.aistudio.rihla.v2k9mx.ui.theme.StatusError
import com.aistudio.rihla.v2k9mx.ui.theme.StatusErrorSoft
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccess
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccessSoft
import com.aistudio.rihla.v2k9mx.ui.theme.StatusWarning
import com.aistudio.rihla.v2k9mx.ui.theme.StatusWarningSoft
import java.text.SimpleDateFormat
import java.util.Locale
import kotlin.math.round

private fun formatClassicPrice(amount: Double, currencyCode: String): String {
    val formatted = if (amount == round(amount)) {
        amount.toInt().toString()
    } else {
        String.format(Locale.US, "%.2f", amount)
    }
    val label = when (currencyCode.uppercase(Locale.US)) {
        "SAR" -> "ر.س"
        "YER" -> "ر.ي"
        "USD" -> "دولار"
        else -> currencyCode
    }
    return "$formatted $label"
}

private fun formatArabicTripDate(rawDate: String): String {
    val clean = rawDate.trim().take(10)
    if (clean.length < 10) return rawDate
    return try {
        val parser = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val parsed = parser.parse(clean) ?: return clean
        SimpleDateFormat("EEEE، d MMMM yyyy", Locale.forLanguageTag("ar")).format(parsed)
    } catch (_: Exception) {
        clean
    }
}

private fun formatTime12HourAr(raw: String): String {
    val clean = raw.trim()
    if (clean.isBlank()) return "--:--"
    if (clean.contains("ص") || clean.contains("م")) return clean
    val match = Regex("(\\d{1,2}):(\\d{2})").find(clean) ?: return clean
    val hour24 = match.groupValues[1].toIntOrNull() ?: return clean
    val minute = match.groupValues[2]
    val isPm = hour24 >= 12 || clean.contains("PM", ignoreCase = true)
    val hour12 = when {
        hour24 == 0 -> 12
        hour24 > 12 -> hour24 - 12
        else -> hour24
    }
    val period = if (isPm) "م" else "ص"
    return "$hour12:$minute $period"
}

private fun companyInitials(name: String): String {
    val parts = name.trim().split(Regex("\\s+")).filter { it.isNotBlank() }
    return when {
        parts.isEmpty() -> "ه"
        parts.size == 1 -> parts[0].take(2)
        else -> "${parts[0].take(1)}${parts[1].take(1)}"
    }
}

@OptIn(ExperimentalLayoutApi::class, ExperimentalMaterial3Api::class)
@Composable
fun ApprovedTripCard(
    trip: TripItem,
    modifier: Modifier = Modifier,
    onBookClick: ((TripItem) -> Unit)? = null
) {
    var showDetailsSheet by remember { mutableStateOf(false) }

    val configuredTotal = trip.totalSeats.coerceAtLeast(0)
    val available = if (configuredTotal > 0) {
        trip.availableSeats.coerceIn(0, configuredTotal)
    } else {
        trip.availableSeats.coerceAtLeast(0)
    }
    val seatRatio = when {
        configuredTotal > 0 -> (available.toFloat() / configuredTotal.toFloat()).coerceIn(0f, 1f)
        available > 0 -> 0.65f
        else -> 0f
    }
    val seatColor = when {
        configuredTotal == 0 && available == 0 -> StatusError
        available == 0 -> StatusError
        seatRatio <= 0.1f -> StatusError
        seatRatio <= 0.3f -> StatusWarning
        else -> StatusSuccess
    }
    val seatText = when {
        configuredTotal == 0 && available == 0 -> "لا توجد مقاعد متاحة"
        available == 0 -> "مكتملة"
        configuredTotal > 0 -> "$available مقعدًا متاحًا من $configuredTotal"
        else -> "$available مقعدًا متاحًا"
    }

    val isIndirect = trip.journeyType.equals("indirect", ignoreCase = true)
    val journeyLabel = if (isIndirect) "غير مباشر" else "مباشر"
    val routeTypeLabel = if (trip.routeType.equals("tourist", ignoreCase = true)) "سياحي" else "اقتصادي"
    val tripTypeLabel = if (trip.tripType.equals("international", ignoreCase = true)) "دولي" else "محلي"
    val busTypeLabel = com.aistudio.rihla.v2k9mx.data.busTypeDisplayLabel(trip.busType)
    val ratingText = if (trip.ratingCount > 0 && (trip.rating ?: 0.0) > 0.0) {
        "${String.format(Locale.US, "%.1f", trip.rating)} / 5 (${trip.ratingCount})"
    } else {
        "لا توجد تقييمات بعد"
    }
    val recommendationLabel = if (trip.ratingCount > 0 && trip.recommendationPercent >= 70) {
        "موصى به من العملاء"
    } else {
        "متاحة للحجز"
    }
    val busMeta = listOf(busTypeLabel, trip.modelYear)
        .filter { it.isNotBlank() }
        .joinToString(" · ")
    val hasBookableSeats = available > 0

    Surface(
        shape = RoundedCornerShape(24.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, LightBorder),
        shadowElevation = 5.dp,
        modifier = modifier
            .fillMaxWidth()
            .testTag("approved_trip_card_${trip.id}")
    ) {
        Column(modifier = Modifier.fillMaxWidth()) {
            // 1. Classic Header Bar: Journey badge + Rating badge
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(LightSurfaceAlt)
                    .padding(horizontal = 14.dp, vertical = 10.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Surface(
                    shape = RoundedCornerShape(999.dp),
                    color = if (isIndirect) StatusWarningSoft else BrandSkyTint
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(5.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Filled.AltRoute,
                            contentDescription = null,
                            tint = if (isIndirect) StatusWarning else BrandBlue,
                            modifier = Modifier.size(14.dp)
                        )
                        Text(
                            text = journeyLabel,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = if (isIndirect) StatusWarning else BrandNavy
                        )
                    }
                }

                Surface(
                    shape = RoundedCornerShape(999.dp),
                    color = Color.White,
                    border = BorderStroke(1.dp, LightBorder)
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Star,
                            contentDescription = null,
                            tint = BrandGold,
                            modifier = Modifier.size(14.dp)
                        )
                        Text(
                            text = ratingText,
                            fontSize = 11.5.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = BrandNavy,
                            maxLines = 1
                        )
                    }
                }
            }

            // 2. Bus Image Carousel (up to 3 images) + Full badge overlay
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(164.dp)
                    .background(
                        Brush.linearGradient(
                            listOf(Color(0xFF0A2E5C), Color(0xFF0E4785), Color(0xFF157DFB))
                        )
                    )
            ) {
                if (trip.galleryImages.isNotEmpty()) {
                    val pagerState = rememberPagerState(pageCount = { trip.galleryImages.size })
                    HorizontalPager(
                        state = pagerState,
                        modifier = Modifier.fillMaxSize()
                    ) { idx ->
                        AsyncImage(
                            model = trip.galleryImages[idx],
                            contentDescription = "صورة باص رحلة ${trip.tripNumber}",
                            contentScale = ContentScale.Crop,
                            modifier = Modifier.fillMaxSize()
                        )
                    }
                    if (trip.galleryImages.size > 1) {
                        Row(
                            modifier = Modifier
                                .align(Alignment.BottomCenter)
                                .padding(bottom = 10.dp),
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            repeat(trip.galleryImages.size) { i ->
                                val selected = pagerState.currentPage == i
                                Box(
                                    modifier = Modifier
                                        .height(6.dp)
                                        .width(if (selected) 20.dp else 6.dp)
                                        .clip(CircleShape)
                                        .background(
                                            if (selected) Color.White else Color.White.copy(alpha = 0.55f)
                                        )
                                )
                            }
                        }
                    }
                } else {
                    Column(
                        modifier = Modifier.align(Alignment.Center),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Filled.DirectionsBus,
                            contentDescription = "لا تتوفر صورة باص لهذه الرحلة",
                            tint = Color.White.copy(alpha = 0.9f),
                            modifier = Modifier.size(48.dp)
                        )
                        if (trip.tripNumber.isNotBlank()) {
                            Text(
                                text = trip.tripNumber,
                                color = Color.White.copy(alpha = 0.92f),
                                fontSize = 13.sp,
                                fontWeight = FontWeight.Bold
                            )
                        }
                    }
                }

                if (!hasBookableSeats) {
                    Surface(
                        shape = RoundedCornerShape(999.dp),
                        color = StatusError,
                        modifier = Modifier
                            .align(Alignment.TopEnd)
                            .padding(10.dp)
                    ) {
                        Text(
                            text = seatText,
                            color = Color.White,
                            fontSize = 11.5.sp,
                            fontWeight = FontWeight.Bold,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp)
                        )
                    }
                }
            }

            // Card Body
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(14.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                // 3. Badges Strip (route type, journey type, trip type, recommendation)
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    MiniMetaBadge(label = routeTypeLabel, icon = Icons.Filled.DirectionsBus)
                    MiniMetaBadge(label = journeyLabel, icon = Icons.Filled.AltRoute)
                    MiniMetaBadge(label = tripTypeLabel, icon = Icons.Filled.Public)
                    Surface(
                        shape = RoundedCornerShape(999.dp),
                        color = StatusSuccessSoft
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(3.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Filled.CheckCircle,
                                contentDescription = null,
                                tint = StatusSuccess,
                                modifier = Modifier.size(12.dp)
                            )
                            Text(
                                text = recommendationLabel,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                color = StatusSuccess
                            )
                        }
                    }
                }

                // 4. Company Row: round logo + name + bus type tag + trip number
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Box(
                        modifier = Modifier
                            .size(46.dp)
                            .clip(CircleShape)
                            .background(BrandSkyTint),
                        contentAlignment = Alignment.Center
                    ) {
                        if (trip.companyLogoUrl != null) {
                            AsyncImage(
                                model = trip.companyLogoUrl,
                                contentDescription = trip.companyName,
                                contentScale = ContentScale.Fit,
                                modifier = Modifier
                                    .fillMaxSize()
                                    .padding(4.dp)
                            )
                        } else {
                            Text(
                                text = companyInitials(trip.companyName),
                                fontSize = 15.sp,
                                fontWeight = FontWeight.ExtraBold,
                                color = BrandNavy
                            )
                        }
                    }
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = trip.companyName.ifBlank { "شركة نقل" },
                            fontSize = 15.5.sp,
                            fontWeight = FontWeight.ExtraBold,
                            color = BrandNavy,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            if (busTypeLabel.isNotBlank()) {
                                Surface(
                                    shape = RoundedCornerShape(8.dp),
                                    color = if (busTypeLabel == "سياحي") BrandSkyTint else LightSurfaceAlt
                                ) {
                                    Text(
                                        text = busTypeLabel,
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = if (busTypeLabel == "سياحي") BrandBlue else BrandNavy,
                                        modifier = Modifier.padding(horizontal = 7.dp, vertical = 2.dp)
                                    )
                                }
                            }
                            if (trip.tripNumber.isNotBlank()) {
                                Text(
                                    text = trip.tripNumber,
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                        }
                    }
                }

                // 5. Full Arabic Date Row
                if (trip.travelDate.isNotBlank()) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Filled.CalendarMonth,
                            contentDescription = null,
                            tint = BrandBlue,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = formatArabicTripDate(trip.travelDate),
                            fontSize = 12.5.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }

                // 6. Route Timeline Row: Departure <-> Bus connector + duration <-> Arrival / Attendance
                Surface(
                    shape = RoundedCornerShape(16.dp),
                    color = LightSurfaceAlt,
                    border = BorderStroke(1.dp, LightBorder),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 12.dp, vertical = 12.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column(
                            modifier = Modifier.weight(1f),
                            horizontalAlignment = Alignment.Start
                        ) {
                            Text(
                                text = trip.originCity.ifBlank { "الانطلاق" },
                                fontSize = 14.sp,
                                fontWeight = FontWeight.ExtraBold,
                                color = BrandNavy,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                            Text(
                                text = "وقت المغادرة",
                                fontSize = 10.5.sp,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                            Text(
                                text = formatTime12HourAr(trip.departureTime),
                                fontSize = 14.5.sp,
                                fontWeight = FontWeight.Black,
                                color = BrandBlue,
                                maxLines = 1
                            )
                        }

                        Column(
                            horizontalAlignment = Alignment.CenterHorizontally,
                            modifier = Modifier.padding(horizontal = 6.dp)
                        ) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Box(
                                    modifier = Modifier
                                        .width(18.dp)
                                        .height(2.dp)
                                        .background(BrandBlue.copy(alpha = 0.45f))
                                )
                                Box(
                                    modifier = Modifier
                                        .size(30.dp)
                                        .clip(CircleShape)
                                        .background(BrandSkyTint),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Icon(
                                        imageVector = Icons.Filled.DirectionsBus,
                                        contentDescription = null,
                                        tint = BrandNavy,
                                        modifier = Modifier.size(16.dp)
                                    )
                                }
                                Box(
                                    modifier = Modifier
                                        .width(18.dp)
                                        .height(2.dp)
                                        .background(BrandBlue.copy(alpha = 0.45f))
                                )
                            }
                            if (trip.durationText.isNotBlank()) {
                                Spacer(Modifier.height(3.dp))
                                Text(
                                    text = trip.durationText,
                                    fontSize = 10.5.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                        }

                        Column(
                            modifier = Modifier.weight(1f),
                            horizontalAlignment = Alignment.End
                        ) {
                            Text(
                                text = trip.destinationCity.ifBlank { "الوصول" },
                                fontSize = 14.sp,
                                fontWeight = FontWeight.ExtraBold,
                                color = BrandNavy,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                            Text(
                                text = if (trip.attendanceTime.isNotBlank()) "وقت الحضور" else "وقت الوصول",
                                fontSize = 10.5.sp,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                            Text(
                                text = formatTime12HourAr(trip.attendanceTime.ifBlank { trip.arrivalTime }),
                                fontSize = 14.5.sp,
                                fontWeight = FontWeight.Black,
                                color = BrandNavy,
                                maxLines = 1
                            )
                        }
                    }
                }

                // 7. Seat Availability Section + Progress Bar
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(5.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Filled.GridView,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.size(15.dp)
                            )
                            Text(
                                text = "المقاعد المتاحة",
                                fontSize = 12.sp,
                                fontWeight = FontWeight.SemiBold,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                        Text(
                            text = seatText,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = seatColor
                        )
                    }
                    LinearProgressIndicator(
                        progress = { seatRatio },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(6.dp)
                            .clip(RoundedCornerShape(999.dp)),
                        color = seatColor,
                        trackColor = MaterialTheme.colorScheme.outline.copy(alpha = 0.25f)
                    )
                }

                HorizontalDivider(color = LightBorder)

                // 8. Footer: Price per person + change badge + Details link + Book Now CTA
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text(
                            text = "السعر للفرد",
                            fontSize = 11.5.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                        Text(
                            text = formatClassicPrice(trip.priceAmount, trip.currency),
                            fontSize = 19.sp,
                            fontWeight = FontWeight.Black,
                            color = BrandNavy
                        )
                        if (trip.pricePreviousAmount != null &&
                            (trip.priceChangeType == "increase" || trip.priceChangeType == "decrease")
                        ) {
                            val isUp = trip.priceChangeType == "increase"
                            Surface(
                                shape = RoundedCornerShape(8.dp),
                                color = if (isUp) StatusErrorSoft else StatusSuccessSoft
                            ) {
                                Text(
                                    text = if (isUp) "↑ زيادة في السعر" else "↓ تخفيض في السعر",
                                    fontSize = 10.5.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = if (isUp) StatusError else StatusSuccess,
                                    modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                                )
                            }
                        }
                    }

                    Button(
                        onClick = {
                            if (onBookClick != null) onBookClick(trip) else showDetailsSheet = true
                        },
                        enabled = hasBookableSeats,
                        shape = RoundedCornerShape(16.dp),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = BrandNavy,
                            disabledContainerColor = LightSurfaceAlt
                        ),
                        contentPadding = PaddingValues(horizontal = 18.dp, vertical = 12.dp),
                        modifier = Modifier
                            .height(48.dp)
                            .testTag("trip_book_button_${trip.id}")
                    ) {
                        Text(
                            text = if (hasBookableSeats) "احجز الآن" else "لا توجد مقاعد",
                            color = if (hasBookableSeats) Color.White else MaterialTheme.colorScheme.onSurfaceVariant,
                            fontWeight = FontWeight.Bold,
                            fontSize = 14.sp
                        )
                        if (hasBookableSeats) {
                            Spacer(Modifier.width(6.dp))
                            Icon(
                                imageVector = Icons.AutoMirrored.Filled.ArrowForward,
                                contentDescription = null,
                                tint = Color.White,
                                modifier = Modifier.size(16.dp)
                            )
                        }
                    }
                }

                TextButton(
                    onClick = { showDetailsSheet = true },
                    modifier = Modifier
                        .align(Alignment.Start)
                        .height(48.dp)
                        .testTag("trip_details_button_${trip.id}")
                ) {
                    Text(
                        text = "تفاصيل الرحلة",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                        color = BrandBlue,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
        }
    }

    if (showDetailsSheet) {
        ModalBottomSheet(
            onDismissRequest = { showDetailsSheet = false },
            containerColor = MaterialTheme.colorScheme.surface
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp, vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Text(
                    text = "تفاصيل الرحلة ${trip.tripNumber}",
                    style = MaterialTheme.typography.titleLarge,
                    color = BrandNavy,
                    fontWeight = FontWeight.ExtraBold
                )
                DetailRow("الشركة", trip.companyName)
                DetailRow("المسار", "${trip.originCity} ← ${trip.destinationCity}")
                if (trip.travelDate.isNotBlank()) DetailRow("التاريخ", formatArabicTripDate(trip.travelDate))
                if (trip.departureTime.isNotBlank()) DetailRow("وقت المغادرة", formatTime12HourAr(trip.departureTime))
                if (trip.attendanceTime.isNotBlank()) DetailRow("وقت الحضور", formatTime12HourAr(trip.attendanceTime))
                if (trip.arrivalTime.isNotBlank()) DetailRow("وقت الوصول", formatTime12HourAr(trip.arrivalTime))
                if (busMeta.isNotBlank()) DetailRow("الباص", busMeta)
                DetailRow("المقاعد المتاحة", seatText)
                DetailRow("السعر للفرد", formatClassicPrice(trip.priceAmount, trip.currency))
                Spacer(Modifier.height(6.dp))
                if (onBookClick != null && hasBookableSeats) {
                    Button(
                        onClick = {
                            showDetailsSheet = false
                            onBookClick(trip)
                        },
                        shape = RoundedCornerShape(16.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = BrandBlue),
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(50.dp)
                            .testTag("trip_details_book_button_${trip.id}")
                    ) {
                        Text("اختيار المقاعد والمتابعة", color = Color.White, fontWeight = FontWeight.Bold)
                    }
                    Spacer(Modifier.height(4.dp))
                }
                Button(
                    onClick = { showDetailsSheet = false },
                    shape = RoundedCornerShape(16.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                ) {
                    Text("إغلاق", color = Color.White, fontWeight = FontWeight.Bold)
                }
                Spacer(Modifier.height(16.dp))
            }
        }
    }
}

@Composable
private fun MiniMetaBadge(
    label: String,
    icon: androidx.compose.ui.graphics.vector.ImageVector
) {
    Surface(
        shape = RoundedCornerShape(999.dp),
        color = LightSurfaceAlt,
        border = BorderStroke(1.dp, LightBorder)
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = BrandBlue,
                modifier = Modifier.size(12.dp)
            )
            Text(
                text = label,
                fontSize = 11.sp,
                fontWeight = FontWeight.SemiBold,
                color = BrandNavy
            )
        }
    }
}

@Composable
private fun DetailRow(label: String, value: String) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Text(label, fontSize = 13.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
        Text(value, fontSize = 13.5.sp, fontWeight = FontWeight.Bold, color = BrandNavy)
    }
}
