package com.example.ui.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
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
import androidx.compose.material.icons.automirrored.filled.AltRoute
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.ChevronLeft
import androidx.compose.material.icons.filled.ChevronRight
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.GridView
import androidx.compose.material.icons.filled.Star
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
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
import coil.compose.SubcomposeAsyncImage
import coil.compose.SubcomposeAsyncImageContent
import com.example.domain.model.TripSummary
import com.example.ui.theme.LocalRihlaSemanticColors
import kotlinx.coroutines.launch
import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs

@Composable
fun RihlaAvailableTripsHeader(
    count: Int,
    isArabic: Boolean,
    modifier: Modifier = Modifier,
    titleColor: Color = Color.White,
) {
    val semantic = LocalRihlaSemanticColors.current
    val countLabel = if (isArabic) {
        when (count) {
            1 -> "رحلة واحدة قادمة"
            2 -> "رحلتان قادمتان"
            in 3..10 -> "$count رحلات قادمة"
            else -> "$count رحلة قادمة"
        }
    } else {
        if (count == 1) "1 upcoming trip" else "$count upcoming trips"
    }

    Row(
        modifier = modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Box(
                modifier = Modifier
                    .width(4.dp)
                    .height(24.dp)
                    .clip(RoundedCornerShape(50))
                    .background(semantic.tripCardElectricBlue),
            )
            Text(
                text = if (isArabic) "الرحلات المتاحة" else "Available Trips",
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.Bold,
                color = titleColor,
            )
        }

        Surface(
            shape = RoundedCornerShape(50),
            color = semantic.tripCardHeaderPillBg,
            border = BorderStroke(1.dp, semantic.tripCardBorder),
        ) {
            Text(
                text = countLabel,
                style = MaterialTheme.typography.labelMedium,
                color = semantic.tripCardTextMuted,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.padding(horizontal = 14.dp, vertical = 6.dp),
            )
        }
    }
}

@Composable
fun RihlaTripShowcaseCard(
    trip: TripSummary,
    isArabic: Boolean,
    onBookClick: () -> Unit,
    modifier: Modifier = Modifier,
    onRatingClick: (() -> Unit)? = null,
    cardTestTag: String = "trip_card_${trip.id}",
    actionTestTag: String = "trip_details_button_${trip.id}",
) {
    val semantic = LocalRihlaSemanticColors.current
    val scope = rememberCoroutineScope()
    val photos = trip.galleryImages
    val pageCount = photos.size.coerceAtLeast(1)
    val pagerState = rememberPagerState(pageCount = { pageCount })

    val routeBadgeText = remember(trip.routeType, isArabic) {
        TripCardFormatters.routeTypeLabel(trip.routeType, isArabic)
    }
    val busTypeText = remember(trip.busClassLabel, isArabic) {
        TripCardFormatters.busTypeLabel(trip.busClassLabel, isArabic)
    }
    val ratingBadgeText = remember(trip.rating, trip.ratingCount, isArabic) {
        TripCardFormatters.ratingLabel(trip.rating, trip.ratingCount, isArabic)
    }
    val formattedDate = remember(trip.departureTime, isArabic) {
        TripCardFormatters.formatTripDate(trip.departureTime, isArabic)
    }

    val hasAttendance = !trip.attendanceTime.isNullOrBlank()
    val rightTimeTitle = if (hasAttendance) {
        if (isArabic) "وقت الحضور" else "Check-in"
    } else {
        if (isArabic) "وقت المغادرة" else "Departure"
    }
    val rightTimeValue = remember(trip.attendanceTime, trip.departureTime, isArabic) {
        val raw = if (hasAttendance) trip.attendanceTime.orEmpty() else trip.departureTime
        TripCardFormatters.formatTime12h(raw, isArabic)
    }
    val leftTimeTitle = if (hasAttendance) {
        if (isArabic) "وقت المغادرة" else "Departure"
    } else {
        if (isArabic) "وقت الوصول" else "Arrival"
    }
    val leftTimeValue = remember(trip.departureTime, trip.arrivalTime, hasAttendance, isArabic) {
        val raw = if (hasAttendance) trip.departureTime else trip.arrivalTime.ifBlank { trip.departureTime }
        TripCardFormatters.formatTime12h(raw, isArabic)
    }
    val centerMetric = remember(trip.attendanceTime, trip.departureTime, trip.arrivalTime, trip.durationText, isArabic) {
        TripCardFormatters.computeCenterMetric(
            attendanceRaw = trip.attendanceTime,
            departureRaw = trip.departureTime,
            arrivalRaw = trip.arrivalTime,
            fallbackDuration = trip.durationText,
            isArabic = isArabic,
        )
    }

    val effectiveTotalSeats = trip.totalSeats.coerceAtLeast(trip.availableSeats).coerceAtLeast(1)
    val seatsRatio = (trip.availableSeats.toFloat() / effectiveTotalSeats.toFloat()).coerceIn(0f, 1f)
    val seatsRatioLabel = if (isArabic) {
        "${trip.availableSeats} مقعدًا متاحًا من $effectiveTotalSeats"
    } else {
        "${trip.availableSeats} of $effectiveTotalSeats seats available"
    }
    val formattedPrice = remember(trip.priceAmount, trip.currencyCode) {
        TripCardFormatters.formatPrice(trip.priceAmount, trip.currencyCode)
    }

    Card(
        modifier = modifier
            .fillMaxWidth()
            .clickable(onClick = onBookClick)
            .testTag(cardTestTag),
        shape = RoundedCornerShape(22.dp),
        colors = CardDefaults.cardColors(containerColor = semantic.tripCardSurface),
        border = BorderStroke(1.dp, semantic.tripCardBorder),
        elevation = CardDefaults.cardElevation(defaultElevation = 6.dp),
    ) {
        Column(modifier = Modifier.fillMaxWidth()) {
            // Top-right (start in RTL) route type pill & Top-left (end in RTL) rating pill ABOVE the photo
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(start = 12.dp, end = 12.dp, top = 12.dp, bottom = 8.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                AmberTripBadge(
                    text = routeBadgeText,
                    icon = Icons.AutoMirrored.Filled.AltRoute,
                )
                AmberTripBadge(
                    text = ratingBadgeText,
                    icon = Icons.Filled.Star,
                    onClick = onRatingClick,
                    testTag = "trip_rating_badge_${trip.id}",
                )
            }

            // Media Carousel + Navigation Arrows + Dots
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 10.dp)
                    .height(176.dp)
                    .clip(RoundedCornerShape(16.dp))
                    .background(semantic.tripCardInnerSurface),
            ) {
                if (photos.isNotEmpty()) {
                    HorizontalPager(
                        state = pagerState,
                        modifier = Modifier.fillMaxSize(),
                    ) { page ->
                        SubcomposeAsyncImage(
                            model = photos[page],
                            contentDescription = trip.carrierName,
                            modifier = Modifier.fillMaxSize(),
                            contentScale = ContentScale.Crop,
                            loading = {
                                Box(
                                    modifier = Modifier
                                        .fillMaxSize()
                                        .background(semantic.tripCardInnerSurface),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    CircularProgressIndicator(
                                        color = semantic.tripCardCyanAccent,
                                        strokeWidth = 2.5.dp,
                                        modifier = Modifier.size(28.dp),
                                    )
                                }
                            },
                            error = {
                                WebsiteTripMediaFallback(isArabic = isArabic)
                            },
                            success = {
                                SubcomposeAsyncImageContent()
                            },
                        )
                    }
                } else {
                    WebsiteTripMediaFallback(isArabic = isArabic)
                }

                // Subtle bottom gradient scrim for pagination dot legibility
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(
                            Brush.verticalGradient(
                                colors = listOf(
                                    Color.Transparent,
                                    Color.Transparent,
                                    Color(0x770B1120),
                                ),
                            ),
                        ),
                )

                // Carousel arrow buttons (left & right)
                if (pageCount > 1) {
                    CarouselNavCircle(
                        icon = Icons.Filled.ChevronRight,
                        contentDescription = if (isArabic) "الصورة السابقة" else "Previous photo",
                        modifier = Modifier
                            .align(Alignment.CenterStart)
                            .padding(start = 8.dp),
                        onClick = {
                            val prev = if (pagerState.currentPage > 0) pagerState.currentPage - 1 else pageCount - 1
                            scope.launch { pagerState.animateScrollToPage(prev) }
                        },
                    )
                    CarouselNavCircle(
                        icon = Icons.Filled.ChevronLeft,
                        contentDescription = if (isArabic) "الصورة التالية" else "Next photo",
                        modifier = Modifier
                            .align(Alignment.CenterEnd)
                            .padding(end = 8.dp),
                        onClick = {
                            val next = (pagerState.currentPage + 1) % pageCount
                            scope.launch { pagerState.animateScrollToPage(next) }
                        },
                    )
                }

                // Pagination dots only when multiple website photos exist
                if (photos.size > 1) {
                    Row(
                        modifier = Modifier
                            .align(Alignment.BottomEnd)
                            .padding(horizontal = 12.dp, vertical = 10.dp),
                        horizontalArrangement = Arrangement.spacedBy(5.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        repeat(photos.size) { idx ->
                            val active = idx == pagerState.currentPage
                            Box(
                                modifier = Modifier
                                    .size(if (active) 7.dp else 6.dp)
                                    .clip(CircleShape)
                                    .background(
                                        if (active) Color.White else Color.White.copy(alpha = 0.4f),
                                    ),
                            )
                        }
                    }
                }
            }

            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 14.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                // Company Logo + Name + Gold Bus Type Pill + Trip Number
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    Surface(
                        modifier = Modifier.size(54.dp),
                        shape = CircleShape,
                        color = Color.White,
                        border = BorderStroke(2.dp, semantic.tripCardCyanAccent),
                        shadowElevation = 2.dp,
                    ) {
                        if (!trip.carrierLogoUrl.isNullOrBlank()) {
                            SubcomposeAsyncImage(
                                model = trip.carrierLogoUrl,
                                contentDescription = trip.carrierName,
                                modifier = Modifier
                                    .fillMaxSize()
                                    .padding(4.dp)
                                    .clip(CircleShape),
                                contentScale = ContentScale.Fit,
                                loading = {
                                    CarrierLogoFallbackIcon(
                                        tint = semantic.tripCardSurface,
                                        contentDescription = trip.carrierName,
                                    )
                                },
                                error = {
                                    CarrierLogoFallbackIcon(
                                        tint = semantic.tripCardSurface,
                                        contentDescription = trip.carrierName,
                                    )
                                },
                                success = {
                                    SubcomposeAsyncImageContent()
                                },
                            )
                        } else {
                            CarrierLogoFallbackIcon(
                                tint = semantic.tripCardSurface,
                                contentDescription = trip.carrierName,
                            )
                        }
                    }

                    Column(
                        modifier = Modifier.weight(1f),
                        verticalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        Text(
                            text = trip.carrierName,
                            color = semantic.tripCardTextPrimary,
                            fontSize = 17.sp,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            if (!busTypeText.isNullOrBlank()) {
                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(50))
                                        .background(
                                            Brush.horizontalGradient(
                                                colors = listOf(
                                                    semantic.tripCardGoldStart,
                                                    semantic.tripCardGoldEnd,
                                                ),
                                            ),
                                        )
                                        .padding(horizontal = 12.dp, vertical = 3.dp),
                                ) {
                                    Text(
                                        text = busTypeText,
                                        color = Color.White,
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold,
                                    )
                                }
                            }
                            if (!trip.tripNumber.isNullOrBlank()) {
                                Text(
                                    text = trip.tripNumber,
                                    color = semantic.tripCardTextMuted,
                                    fontSize = 13.sp,
                                    fontWeight = FontWeight.Medium,
                                )
                            }
                        }
                    }
                }

                // Formatted Travel Date Box
                if (formattedDate.isNotBlank()) {
                    Surface(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp),
                        color = semantic.tripCardInnerSurface,
                        border = BorderStroke(1.dp, semantic.tripCardBorder),
                    ) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 14.dp, vertical = 10.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Filled.CalendarMonth,
                                contentDescription = null,
                                tint = semantic.tripCardCyanAccent,
                                modifier = Modifier.size(18.dp),
                            )
                            Text(
                                text = formattedDate,
                                color = semantic.tripCardTextPrimary,
                                fontSize = 13.5.sp,
                                fontWeight = FontWeight.SemiBold,
                            )
                        }
                    }
                }

                // Route Timeline Row (Origin — Center Blue Bus Connector — Destination)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(
                        modifier = Modifier.weight(1f),
                        horizontalAlignment = Alignment.Start,
                        verticalArrangement = Arrangement.spacedBy(3.dp),
                    ) {
                        Text(
                            text = trip.originCityName,
                            color = semantic.tripCardTextPrimary,
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                        Text(
                            text = rightTimeTitle,
                            color = semantic.tripCardTextMuted,
                            fontSize = 11.5.sp,
                        )
                        Text(
                            text = rightTimeValue,
                            color = semantic.tripCardTextPrimary,
                            fontSize = 13.5.sp,
                            fontWeight = FontWeight.Bold,
                        )
                    }

                    Column(
                        modifier = Modifier
                            .width(114.dp)
                            .padding(horizontal = 4.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        Box(
                            modifier = Modifier.fillMaxWidth(),
                            contentAlignment = Alignment.Center,
                        ) {
                            Box(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(end = 6.dp)
                                    .height(1.5.dp)
                                    .background(semantic.tripCardBorder),
                            )
                            Icon(
                                imageVector = Icons.AutoMirrored.Filled.ArrowForward,
                                contentDescription = null,
                                tint = semantic.tripCardCyanAccent,
                                modifier = Modifier
                                    .align(Alignment.CenterEnd)
                                    .size(14.dp),
                            )
                            Box(
                                modifier = Modifier
                                    .size(34.dp)
                                    .clip(CircleShape)
                                    .background(semantic.tripCardElectricBlue),
                                contentAlignment = Alignment.Center,
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.DirectionsBus,
                                    contentDescription = null,
                                    tint = Color.White,
                                    modifier = Modifier.size(18.dp),
                                )
                            }
                        }
                        if (centerMetric != null) {
                            Text(
                                text = centerMetric.first,
                                color = semantic.tripCardTextMuted,
                                fontSize = 11.sp,
                            )
                            Text(
                                text = centerMetric.second,
                                color = semantic.tripCardCyanAccent,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                            )
                        }
                    }

                    Column(
                        modifier = Modifier.weight(1f),
                        horizontalAlignment = Alignment.End,
                        verticalArrangement = Arrangement.spacedBy(3.dp),
                    ) {
                        Text(
                            text = trip.destinationCityName,
                            color = semantic.tripCardTextPrimary,
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                        Text(
                            text = leftTimeTitle,
                            color = semantic.tripCardTextMuted,
                            fontSize = 11.5.sp,
                        )
                        Text(
                            text = leftTimeValue,
                            color = semantic.tripCardCyanAccent,
                            fontSize = 13.5.sp,
                            fontWeight = FontWeight.Bold,
                        )
                    }
                }

                // Seat Availability Label + Emerald Progress Bar
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Filled.GridView,
                                contentDescription = null,
                                tint = semantic.tripCardTextMuted,
                                modifier = Modifier.size(16.dp),
                            )
                            Text(
                                text = if (isArabic) "المقاعد المتاحة" else "Available seats",
                                color = semantic.tripCardTextMuted,
                                fontSize = 12.5.sp,
                            )
                        }
                        Text(
                            text = seatsRatioLabel,
                            color = semantic.tripCardSeatsGreen,
                            fontSize = 12.5.sp,
                            fontWeight = FontWeight.Bold,
                        )
                    }

                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(5.dp)
                            .clip(RoundedCornerShape(50))
                            .background(semantic.tripCardSeatsTrack),
                    ) {
                        Box(
                            modifier = Modifier
                                .fillMaxWidth(seatsRatio)
                                .height(5.dp)
                                .clip(RoundedCornerShape(50))
                                .background(semantic.tripCardSeatsGreen),
                        )
                    }
                }

                HorizontalDivider(color = semantic.tripCardBorder)

                // Price per passenger + Book Now CTA Pill
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        Text(
                            text = if (isArabic) "السعر للفرد" else "Price per person",
                            color = semantic.tripCardTextMuted,
                            fontSize = 12.sp,
                        )
                        Text(
                            text = formattedPrice,
                            color = semantic.tripCardCyanAccent,
                            fontSize = 21.sp,
                            fontWeight = FontWeight.ExtraBold,
                        )
                    }

                    Button(
                        onClick = onBookClick,
                        shape = RoundedCornerShape(50),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = semantic.tripCardElectricBlue,
                            contentColor = Color.White,
                        ),
                        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 10.dp),
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag(actionTestTag),
                    ) {
                        Text(
                            text = if (isArabic) "احجز الآن" else "Book Now",
                            fontSize = 14.5.sp,
                            fontWeight = FontWeight.Bold,
                        )
                        Spacer(Modifier.width(8.dp))
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.ArrowForward,
                            contentDescription = null,
                            modifier = Modifier.size(18.dp),
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun AmberTripBadge(
    text: String,
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    onClick: (() -> Unit)? = null,
    testTag: String? = null,
) {
    val semantic = LocalRihlaSemanticColors.current
    val baseModifier = if (testTag != null) Modifier.testTag(testTag) else Modifier
    val interactiveModifier = if (onClick != null) {
        baseModifier
            .clip(RoundedCornerShape(50))
            .clickable(onClick = onClick)
    } else {
        baseModifier
    }
    Surface(
        modifier = interactiveModifier,
        shape = RoundedCornerShape(50),
        color = semantic.tripCardAmberBadgeBg,
        border = BorderStroke(1.dp, semantic.tripCardAmberBadgeBorder),
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(5.dp),
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = semantic.tripCardAmberBadgeText,
                modifier = Modifier.size(14.dp),
            )
            Text(
                text = text,
                color = semantic.tripCardAmberBadgeText,
                fontSize = 11.5.sp,
                fontWeight = FontWeight.SemiBold,
                maxLines = 1,
            )
        }
    }
}

@Composable
private fun WebsiteTripMediaFallback(isArabic: Boolean) {
    val semantic = LocalRihlaSemanticColors.current
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(
                Brush.linearGradient(
                    colors = listOf(
                        semantic.tripCardInnerSurface,
                        semantic.tripCardSurface,
                    ),
                ),
            ),
        contentAlignment = Alignment.Center,
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Surface(
                modifier = Modifier.size(46.dp),
                shape = CircleShape,
                color = semantic.tripCardHeaderPillBg,
                border = BorderStroke(1.dp, semantic.tripCardBorder),
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(
                        imageVector = Icons.Filled.DirectionsBus,
                        contentDescription = null,
                        tint = semantic.tripCardCyanAccent,
                        modifier = Modifier.size(24.dp),
                    )
                }
            }
            Text(
                text = if (isArabic) "لا توجد صور مضافة على الموقع" else "No trip photo on website",
                color = semantic.tripCardTextMuted,
                fontSize = 12.sp,
                fontWeight = FontWeight.Medium,
            )
        }
    }
}

@Composable
private fun CarrierLogoFallbackIcon(
    tint: Color,
    contentDescription: String,
) {
    Box(contentAlignment = Alignment.Center) {
        Icon(
            imageVector = Icons.Filled.DirectionsBus,
            contentDescription = contentDescription,
            tint = tint,
            modifier = Modifier.size(26.dp),
        )
    }
}

@Composable
private fun CarouselNavCircle(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    contentDescription: String,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    Box(
        modifier = modifier
            .size(48.dp)
            .clip(CircleShape)
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Surface(
            modifier = Modifier.size(32.dp),
            shape = CircleShape,
            color = Color(0x990B1120),
            border = BorderStroke(1.dp, Color.White.copy(alpha = 0.2f)),
        ) {
            Box(contentAlignment = Alignment.Center) {
                Icon(
                    imageVector = icon,
                    contentDescription = contentDescription,
                    tint = Color.White,
                    modifier = Modifier.size(20.dp),
                )
            }
        }
    }
}

object TripCardFormatters {
    private val inputFormats = listOf(
        "yyyy-MM-dd HH:mm:ss",
        "yyyy-MM-dd'T'HH:mm:ss",
        "yyyy-MM-dd HH:mm",
        "yyyy-MM-dd",
        "HH:mm:ss",
        "HH:mm",
    )

    fun parseDateTime(raw: String?): Date? {
        val clean = raw?.trim()?.takeIf { it.isNotBlank() } ?: return null
        for (pattern in inputFormats) {
            val sdf = SimpleDateFormat(pattern, Locale.US).apply { isLenient = false }
            val parsed = runCatching { sdf.parse(clean) }.getOrNull()
            if (parsed != null) return parsed
        }
        return null
    }

    fun formatTripDate(raw: String?, isArabic: Boolean): String {
        val parsed = parseDateTime(raw) ?: return raw?.substringBefore(" ").orEmpty()
        val pattern = if (isArabic) "EEEE، d MMMM yyyy" else "EEE, d MMM yyyy"
        val locale = if (isArabic) Locale("ar") else Locale.US
        return SimpleDateFormat(pattern, locale).format(parsed)
    }

    fun formatTime12h(raw: String?, isArabic: Boolean): String {
        val clean = raw?.trim().orEmpty()
        if (clean.isBlank()) return "--"
        val parsed = parseDateTime(clean)
        if (parsed == null) return clean
        val out = SimpleDateFormat("hh:mm", Locale.US).format(parsed)
        val hour24 = SimpleDateFormat("H", Locale.US).format(parsed).toIntOrNull() ?: 0
        val suffix = if (isArabic) {
            if (hour24 >= 12) "مساءً" else "صباحًا"
        } else {
            if (hour24 >= 12) "PM" else "AM"
        }
        return "$out $suffix"
    }

    private val timeOnlyRegex = Regex("""^\d{1,2}:\d{2}(:\d{2})?$""")

    private fun extractMinutesOfDay(date: Date): Int {
        val hh = SimpleDateFormat("H", Locale.US).format(date).toIntOrNull() ?: 0
        val mm = SimpleDateFormat("m", Locale.US).format(date).toIntOrNull() ?: 0
        return hh * 60 + mm
    }

    fun computeCenterMetric(
        attendanceRaw: String?,
        departureRaw: String?,
        arrivalRaw: String?,
        fallbackDuration: String,
        isArabic: Boolean,
    ): Pair<String, String>? {
        val cleanAtt = attendanceRaw?.trim().orEmpty()
        val cleanDep = departureRaw?.trim().orEmpty()
        val attDate = parseDateTime(cleanAtt)
        val depDate = parseDateTime(cleanDep)
        if (attDate != null && depDate != null) {
            val diffMinutes = if (timeOnlyRegex.matches(cleanAtt) || timeOnlyRegex.matches(cleanDep)) {
                val attMins = extractMinutesOfDay(attDate)
                val depMins = extractMinutesOfDay(depDate)
                ((depMins - attMins) + 1440) % 1440
            } else {
                (abs(depDate.time - attDate.time) / 60_000L).toInt()
            }
            val label = if (isArabic) "مدة الانتظار" else "Wait time"
            return label to formatMinutesDuration(diffMinutes, isArabic)
        }
        val cleanArr = arrivalRaw?.trim().orEmpty()
        val arrDate = parseDateTime(cleanArr)
        if (depDate != null && arrDate != null) {
            val diffMinutes = if (timeOnlyRegex.matches(cleanDep) || timeOnlyRegex.matches(cleanArr)) {
                val depMins = extractMinutesOfDay(depDate)
                val arrMins = extractMinutesOfDay(arrDate)
                ((arrMins - depMins) + 1440) % 1440
            } else {
                (abs(arrDate.time - depDate.time) / 60_000L).toInt()
            }
            if (diffMinutes > 0) {
                val label = if (isArabic) "مدة الرحلة" else "Duration"
                return label to formatMinutesDuration(diffMinutes, isArabic)
            }
        }
        if (fallbackDuration.isNotBlank()) {
            val label = if (isArabic) "مدة الرحلة" else "Duration"
            return label to fallbackDuration
        }
        return null
    }

    fun formatMinutesDuration(totalMinutes: Int, isArabic: Boolean): String {
        val mins = totalMinutes.coerceAtLeast(0)
        val hours = mins / 60
        val rem = mins % 60
        return if (isArabic) {
            when {
                hours > 0 && rem > 0 -> "$hours س $rem د"
                hours > 0 -> "$hours س"
                else -> "$rem د"
            }
        } else {
            when {
                hours > 0 && rem > 0 -> "${hours}h ${rem}m"
                hours > 0 -> "${hours}h"
                else -> "${rem}m"
            }
        }
    }

    fun routeTypeLabel(routeType: String?, isArabic: Boolean): String {
        val normalized = routeType?.trim()?.lowercase()?.replace('-', '_')?.replace(' ', '_').orEmpty()
        return when (normalized) {
            "direct" -> if (isArabic) "مباشر" else "Direct"
            "indirect", "non_direct", "transit", "stopover" -> if (isArabic) "غير مباشر" else "Indirect"
            "round_trip", "two_way" -> if (isArabic) "ذهاب وعودة" else "Round Trip"
            "one_way" -> if (isArabic) "ذهاب فقط" else "One Way"
            else -> if (normalized.isNotBlank()) routeType!!.trim() else if (isArabic) "غير مباشر" else "Indirect"
        }
    }

    fun busTypeLabel(busType: String?, isArabic: Boolean): String? {
        val clean = busType?.trim()?.takeIf { it.isNotBlank() } ?: return null
        val normalized = clean.lowercase()
            .replace('-', '_')
            .replace(' ', '_')
            .replace('ة', 'ه')
            .replace('أ', 'ا')
            .replace('إ', 'ا')
            .replace('آ', 'ا')
        return when {
            normalized in setOf("vip", "vip_bus", "bus_vip", "vip_coach") || normalized.contains("vip") ->
                "VIP"
            normalized in setOf("tourist", "tourist_bus", "touristic", "tourism", "coach", "coaster", "سياحي", "سياحه", "حافله_سياحيه") ||
                normalized.contains("tourist") || normalized.contains("coach") || normalized.contains("سياح") ->
                if (isArabic) "سياحي" else "Tourist"
            normalized in setOf("economy", "economic", "eco", "standard", "regular", "normal", "اقتصادي", "عادي") ||
                normalized.contains("econom") || normalized.contains("standard") || normalized.contains("regular") || normalized.contains("اقتصاد") ->
                if (isArabic) "إقتصادي" else "Economy"
            normalized in setOf("luxury", "deluxe", "premium", "first_class", "first", "royal", "فاخر") ||
                normalized.contains("luxur") || normalized.contains("deluxe") || normalized.contains("premium") || normalized.contains("royal") || normalized.contains("فاخر") ->
                if (isArabic) "فاخر" else "Luxury"
            normalized in setOf("business", "executive", "رجال_اعمال", "اعمال") ||
                normalized.contains("business") || normalized.contains("executive") || normalized.contains("اعمال") ->
                if (isArabic) "رجال أعمال" else "Business"
            normalized in setOf("sleeper", "نوم") || normalized.contains("sleeper") ->
                if (isArabic) "نوم" else "Sleeper"
            normalized in setOf("express", "سريع") || normalized.contains("express") ->
                if (isArabic) "سريع" else "Express"
            normalized in setOf("minibus", "mini_bus", "microbus", "van", "ميني_باص", "ميكروباص") ||
                normalized.contains("mini") || normalized.contains("microbus") || normalized.contains("ميني") ->
                if (isArabic) "ميني باص" else "Minibus"
            normalized in setOf("family", "families", "عائلي") ||
                normalized.contains("family") || normalized.contains("عائل") ->
                if (isArabic) "عائلي" else "Family"
            else -> clean
        }
    }

    fun ratingLabel(rating: Double?, ratingCount: Int, isArabic: Boolean): String {
        if (rating == null || rating <= 0.0 || ratingCount <= 0) {
            return if (isArabic) "لا توجد تقييمات بعد" else "No ratings yet"
        }
        val formatted = if (rating % 1.0 == 0.0) "${rating.toInt()}" else String.format(Locale.US, "%.1f", rating)
        return "$formatted ($ratingCount)"
    }

    fun formatPrice(amount: Double, currency: String): String {
        val symbols = DecimalFormatSymbols(Locale.US)
        val pattern = if (amount % 1.0 == 0.0) "#,##0" else "#,##0.##"
        val numberText = DecimalFormat(pattern, symbols).format(amount)
        return if (currency.isBlank()) numberText else "$numberText $currency"
    }
}
