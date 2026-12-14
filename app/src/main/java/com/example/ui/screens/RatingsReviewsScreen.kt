package com.example.ui.screens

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
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.RateReview
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.StarBorder
import androidx.compose.material.icons.filled.ThumbUp
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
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
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.SubcomposeAsyncImage
import coil.compose.SubcomposeAsyncImageContent
import com.example.R
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.CompanyRatingSummary
import com.example.domain.model.TripSummary
import com.example.ui.components.EmptyStateCard
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.TripCardFormatters
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.RatingsUiState
import com.example.ui.viewmodel.SessionState
import java.util.Locale

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun RatingsReviewsScreen(
    state: RatingsUiState,
    bookings: List<BookingRecord>,
    sessionState: SessionState,
    isArabic: Boolean,
    preselectedCompanyId: String? = null,
    onLoad: () -> Unit,
    onSubmitReview: (
        bookingId: String,
        rating: Int,
        companyRating: Int?,
        agentRating: Int?,
        recommendation: Boolean,
        comment: String?,
        onSubmitted: () -> Unit,
    ) -> Unit,
    onClearFeedback: () -> Unit,
    onOpenLogin: () -> Unit,
    onOpenTrip: (TripSummary) -> Unit,
    onBack: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val isAuthenticated = sessionState is SessionState.Authenticated
    var activeCompanyFilterId by remember(preselectedCompanyId) {
        mutableStateOf(preselectedCompanyId?.takeIf { it.isNotBlank() })
    }
    var reviewTargetBooking by remember { mutableStateOf<BookingRecord?>(null) }

    LaunchedEffect(isAuthenticated) {
        onLoad()
    }

    val completedBookings = remember(bookings) {
        bookings.filter { it.status == BookingStatus.COMPLETED }
    }
    val pendingReviewBookings = remember(completedBookings) {
        completedBookings.filter { !it.reviewSubmitted }
    }

    val displayedCompanies = remember(state.companies, activeCompanyFilterId) {
        val filterId = activeCompanyFilterId
        if (filterId.isNullOrBlank()) state.companies
        else state.companies.filter { it.id == filterId }
    }
    val displayedTrips = remember(state.ratedTrips, activeCompanyFilterId) {
        val filterId = activeCompanyFilterId
        if (filterId.isNullOrBlank()) state.ratedTrips
        else state.ratedTrips.filter { it.companyId == filterId }
    }

    val ratedCompanies = remember(state.companies) {
        state.companies.filter { (it.rating ?: 0.0) > 0.0 && it.ratingCount > 0 }
    }
    val overallAverage = remember(ratedCompanies) {
        if (ratedCompanies.isEmpty()) null
        else ratedCompanies.mapNotNull { it.rating }.average()
    }

    Scaffold(
        containerColor = semantic.seatCanvasBg,
        topBar = {
            Surface(
                color = semantic.seatCanvasBg,
                shadowElevation = 2.dp,
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 8.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween,
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        IconButton(
                            onClick = onBack,
                            modifier = Modifier
                                .minimumInteractiveComponentSize()
                                .testTag("ratings_back_button"),
                        ) {
                            Icon(
                                imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                                contentDescription = stringResource(R.string.cd_back),
                                tint = Color.White,
                            )
                        }
                        Text(
                            text = stringResource(R.string.ratings_title),
                            style = MaterialTheme.typography.titleLarge,
                            fontWeight = FontWeight.Bold,
                            color = Color.White,
                        )
                    }
                    IconButton(
                        onClick = onLoad,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("ratings_refresh_button"),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Refresh,
                            contentDescription = stringResource(R.string.cd_refresh),
                            tint = semantic.tripCardCyanAccent,
                        )
                    }
                }
            }
        },
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(semantic.seatCanvasBg)
                .padding(padding)
                .navigationBarsPadding(),
            contentAlignment = Alignment.TopCenter,
        ) {
            Column(
                modifier = Modifier
                    .widthIn(max = 640.dp)
                    .fillMaxSize()
                    .padding(horizontal = 16.dp),
            ) {
                when {
                    state.isLoading && state.companies.isEmpty() && state.ratedTrips.isEmpty() -> {
                        Spacer(Modifier.height(12.dp))
                        LoadingSkeletonList(count = 4, darkWebsiteStyle = true)
                    }

                    state.error != null && state.companies.isEmpty() && state.ratedTrips.isEmpty() -> {
                        Spacer(Modifier.height(12.dp))
                        NetworkErrorState(
                            message = state.error,
                            onRetry = onLoad,
                            darkWebsiteStyle = true,
                        )
                    }

                    else -> {
                        LazyColumn(
                            verticalArrangement = Arrangement.spacedBy(14.dp),
                            contentPadding = PaddingValues(top = 6.dp, bottom = 28.dp),
                        ) {
                            // Summary KPI Hero Card
                            item(key = "ratings_summary_hero") {
                                RatingsOverviewHeroCard(
                                    companiesCount = state.companies.size,
                                    overallAverage = overallAverage,
                                    totalReviews = state.companies.sumOf { it.ratingCount },
                                    pendingCount = pendingReviewBookings.size,
                                    isArabic = isArabic,
                                )
                            }

                            // Review feedback banner
                            if (!state.reviewSubmitSuccess.isNullOrBlank()) {
                                item(key = "review_success_banner") {
                                    Surface(
                                        modifier = Modifier.fillMaxWidth(),
                                        shape = RoundedCornerShape(16.dp),
                                        color = semantic.successContainer,
                                        border = BorderStroke(1.dp, semantic.success.copy(alpha = 0.5f)),
                                    ) {
                                        Row(
                                            modifier = Modifier.padding(14.dp),
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                                        ) {
                                            Icon(
                                                imageVector = Icons.Filled.CheckCircle,
                                                contentDescription = null,
                                                tint = semantic.success,
                                            )
                                            Text(
                                                text = state.reviewSubmitSuccess,
                                                color = semantic.success,
                                                fontWeight = FontWeight.SemiBold,
                                                modifier = Modifier.weight(1f),
                                            )
                                            TextButton(
                                                onClick = onClearFeedback,
                                                modifier = Modifier.minimumInteractiveComponentSize(),
                                            ) {
                                                Text(stringResource(R.string.close), color = semantic.success)
                                            }
                                        }
                                    }
                                }
                            }

                            // Company Filter Pill when opened from a specific trip card
                            if (!activeCompanyFilterId.isNullOrBlank()) {
                                item(key = "active_company_filter") {
                                    Row(
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                                    ) {
                                        FilterChip(
                                            selected = true,
                                            onClick = { activeCompanyFilterId = null },
                                            label = {
                                                Text(
                                                    if (isArabic) "تصفية حسب الشركة المختارة • عرض الكل" else "Filtered by selected carrier • Show all",
                                                )
                                            },
                                            colors = FilterChipDefaults.filterChipColors(
                                                selectedContainerColor = semantic.tripCardHeaderPillBg,
                                                selectedLabelColor = semantic.tripCardCyanAccent,
                                            ),
                                            modifier = Modifier
                                                .minimumInteractiveComponentSize()
                                                .testTag("ratings_clear_company_filter"),
                                        )
                                    }
                                }
                            }

                            // Completed Trips Review Section (Auth vs Guest)
                            item(key = "review_eligibility_section") {
                                if (!isAuthenticated) {
                                    Surface(
                                        modifier = Modifier.fillMaxWidth(),
                                        shape = RoundedCornerShape(20.dp),
                                        color = semantic.tripCardSurface,
                                        border = BorderStroke(1.dp, semantic.tripCardBorder),
                                    ) {
                                        Row(
                                            modifier = Modifier.padding(16.dp),
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.spacedBy(12.dp),
                                        ) {
                                            Icon(
                                                imageVector = Icons.Filled.RateReview,
                                                contentDescription = null,
                                                tint = semantic.tripCardGoldStart,
                                                modifier = Modifier.size(28.dp),
                                            )
                                            Column(modifier = Modifier.weight(1f)) {
                                                Text(
                                                    text = if (isArabic) "شارك تقييم رحلتك" else "Share Your Trip Review",
                                                    color = Color.White,
                                                    fontWeight = FontWeight.Bold,
                                                    style = MaterialTheme.typography.titleSmall,
                                                )
                                                Text(
                                                    text = if (isArabic) {
                                                        "سجّل دخولك لتقييم حجوزاتك المكتملة ومساعدة المسافرين."
                                                    } else {
                                                        "Sign in to rate your completed bookings."
                                                    },
                                                    color = semantic.tripCardTextMuted,
                                                    style = MaterialTheme.typography.bodySmall,
                                                )
                                            }
                                            OutlinedButton(
                                                onClick = onOpenLogin,
                                                border = BorderStroke(1.dp, semantic.tripCardCyanAccent),
                                                colors = ButtonDefaults.outlinedButtonColors(
                                                    contentColor = semantic.tripCardCyanAccent,
                                                ),
                                                modifier = Modifier
                                                    .minimumInteractiveComponentSize()
                                                    .testTag("ratings_login_button"),
                                            ) {
                                                Text(stringResource(R.string.action_login))
                                            }
                                        }
                                    }
                                } else if (completedBookings.isNotEmpty()) {
                                    RatingsSectionHeading(
                                        title = if (isArabic) "رحلاتك المكتملة للتقييم" else "Your Completed Trips to Rate",
                                        count = completedBookings.size,
                                    )
                                }
                            }

                            if (isAuthenticated && completedBookings.isNotEmpty()) {
                                items(completedBookings, key = { "review_booking_${it.id}" }) { booking ->
                                    CompletedBookingReviewCard(
                                        booking = booking,
                                        isArabic = isArabic,
                                        onRateClick = {
                                            onClearFeedback()
                                            reviewTargetBooking = booking
                                        },
                                    )
                                }
                            }

                            // Carrier Ratings Directory
                            item(key = "carriers_section_header") {
                                RatingsSectionHeading(
                                    title = if (isArabic) "تقييمات شركات النقل" else "Carrier Ratings",
                                    count = displayedCompanies.size,
                                )
                            }

                            if (displayedCompanies.isEmpty()) {
                                item(key = "carriers_empty") {
                                    EmptyStateCard(
                                        title = if (isArabic) "لا توجد تقييمات شركات بعد" else "No carrier ratings yet",
                                        subtitle = if (isArabic) {
                                            "ستظهر تقييمات شركات النقل فور إرسال المسافرين لتقييماتهم."
                                        } else {
                                            "Carrier ratings will appear once travelers submit reviews."
                                        },
                                        darkWebsiteStyle = true,
                                    )
                                }
                            } else {
                                items(displayedCompanies, key = { "company_${it.id}_${it.name}" }) { company ->
                                    CompanyRatingCard(
                                        company = company,
                                        isArabic = isArabic,
                                    )
                                }
                            }

                            // Top Rated Upcoming Trips
                            if (displayedTrips.isNotEmpty()) {
                                item(key = "rated_trips_header") {
                                    RatingsSectionHeading(
                                        title = if (isArabic) "رحلات حاصلة على تقييمات" else "Top-Rated Upcoming Trips",
                                        count = displayedTrips.size,
                                    )
                                }
                                items(displayedTrips.take(8), key = { "rated_trip_${it.id}" }) { trip ->
                                    RatedTripCompactCard(
                                        trip = trip,
                                        isArabic = isArabic,
                                        onOpenTrip = { onOpenTrip(trip) },
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    reviewTargetBooking?.let { booking ->
        SubmitTripReviewDialog(
            booking = booking,
            isSubmitting = state.isSubmittingReview,
            errorMessage = state.reviewSubmitError,
            isArabic = isArabic,
            onDismiss = {
                if (!state.isSubmittingReview) {
                    reviewTargetBooking = null
                }
            },
            onSubmit = { rating, companyRating, agentRating, recommendation, comment ->
                onSubmitReview(
                    booking.id,
                    rating,
                    companyRating,
                    agentRating,
                    recommendation,
                    comment,
                ) {
                    reviewTargetBooking = null
                }
            },
        )
    }
}

@Composable
private fun RatingsOverviewHeroCard(
    companiesCount: Int,
    overallAverage: Double?,
    totalReviews: Int,
    pendingCount: Int,
    isArabic: Boolean,
) {
    val semantic = LocalRihlaSemanticColors.current
    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(22.dp),
        color = semantic.tripCardSurface,
        border = BorderStroke(1.dp, semantic.tripCardBorder),
    ) {
        Column(
            modifier = Modifier
                .background(
                    Brush.linearGradient(
                        listOf(
                            semantic.tripCardSurface,
                            semantic.tripCardInnerSurface,
                        ),
                    ),
                )
                .padding(18.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                Surface(
                    shape = CircleShape,
                    color = semantic.tripCardAmberBadgeBg,
                    border = BorderStroke(1.dp, semantic.tripCardAmberBadgeBorder),
                    modifier = Modifier.size(42.dp),
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            imageVector = Icons.Filled.Star,
                            contentDescription = null,
                            tint = semantic.tripCardAmberBadgeText,
                            modifier = Modifier.size(22.dp),
                        )
                    }
                }
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = if (isArabic) "تقييمات شركات النقل والرحلات" else "Carriers & Trips Ratings",
                        color = Color.White,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                    Text(
                        text = if (isArabic) {
                            "تقييمات حقيقية من المسافرين بعد إتمام رحلاتهم عبر منصة رِحلة"
                        } else {
                            "Verified ratings submitted by travelers after completing trips"
                        },
                        color = semantic.tripCardTextMuted,
                        style = MaterialTheme.typography.bodySmall,
                    )
                }
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                RatingKpiPill(
                    label = if (isArabic) "متوسط التقييم" else "Avg. Score",
                    value = overallAverage?.let { String.format(Locale.US, "%.1f ★", it) } ?: "--",
                    highlight = semantic.tripCardAmberBadgeText,
                    modifier = Modifier.weight(1f),
                )
                RatingKpiPill(
                    label = if (isArabic) "شركات النقل" else "Carriers",
                    value = "$companiesCount",
                    highlight = semantic.tripCardCyanAccent,
                    modifier = Modifier.weight(1f),
                )
                RatingKpiPill(
                    label = if (isArabic) {
                        if (pendingCount > 0) "بانتظار تقييمك" else "إجمالي التقييمات"
                    } else {
                        if (pendingCount > 0) "Pending" else "Total Reviews"
                    },
                    value = if (pendingCount > 0) "$pendingCount" else "$totalReviews",
                    highlight = semantic.tripCardElectricBlue,
                    modifier = Modifier.weight(1f),
                )
            }
        }
    }
}

@Composable
private fun RatingKpiPill(
    label: String,
    value: String,
    highlight: Color,
    modifier: Modifier = Modifier,
) {
    val semantic = LocalRihlaSemanticColors.current
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(14.dp),
        color = semantic.formFieldBg,
        border = BorderStroke(1.dp, semantic.tripCardBorder),
    ) {
        Column(
            modifier = Modifier.padding(horizontal = 10.dp, vertical = 10.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(3.dp),
        ) {
            Text(
                text = value,
                color = highlight,
                fontWeight = FontWeight.ExtraBold,
                fontSize = 15.sp,
                maxLines = 1,
            )
            Text(
                text = label,
                color = semantic.tripCardTextMuted,
                fontSize = 11.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

@Composable
private fun RatingsSectionHeading(
    title: String,
    count: Int,
) {
    val semantic = LocalRihlaSemanticColors.current
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(top = 4.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Box(
                modifier = Modifier
                    .width(4.dp)
                    .height(20.dp)
                    .clip(RoundedCornerShape(50))
                    .background(semantic.tripCardElectricBlue),
            )
            Text(
                text = title,
                color = Color.White,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold,
            )
        }
        Surface(
            shape = RoundedCornerShape(50),
            color = semantic.tripCardHeaderPillBg,
            border = BorderStroke(1.dp, semantic.tripCardBorder),
        ) {
            Text(
                text = "$count",
                color = semantic.tripCardCyanAccent,
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
                modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
            )
        }
    }
}

@Composable
private fun CompletedBookingReviewCard(
    booking: BookingRecord,
    isArabic: Boolean,
    onRateClick: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("completed_review_card_${booking.id}"),
        shape = RoundedCornerShape(18.dp),
        colors = CardDefaults.cardColors(containerColor = semantic.tripCardSurface),
        border = BorderStroke(1.dp, semantic.tripCardBorder),
    ) {
        Column(
            modifier = Modifier.padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    text = booking.routeSummary,
                    color = Color.White,
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier.weight(1f),
                )
                Surface(
                    shape = RoundedCornerShape(50),
                    color = if (booking.reviewSubmitted) semantic.successContainer else semantic.tripCardAmberBadgeBg,
                    border = BorderStroke(
                        1.dp,
                        if (booking.reviewSubmitted) semantic.success.copy(alpha = 0.5f) else semantic.tripCardAmberBadgeBorder,
                    ),
                ) {
                    Text(
                        text = if (booking.reviewSubmitted) {
                            if (isArabic) "تم التقييم" else "Reviewed"
                        } else {
                            if (isArabic) "جاهز للتقييم" else "Ready to Rate"
                        },
                        color = if (booking.reviewSubmitted) semantic.success else semantic.tripCardAmberBadgeText,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                    )
                }
            }

            Text(
                text = "${booking.carrierName} • ${TripCardFormatters.formatTripDate(booking.travelDate, isArabic)} • #${booking.bookingNumber}",
                color = semantic.tripCardTextMuted,
                style = MaterialTheme.typography.bodySmall,
            )

            if (!booking.reviewSubmitted) {
                Button(
                    onClick = onRateClick,
                    shape = RoundedCornerShape(50),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = semantic.tripCardElectricBlue,
                        contentColor = Color.White,
                    ),
                    modifier = Modifier
                        .fillMaxWidth()
                        .minimumInteractiveComponentSize()
                        .testTag("rate_booking_button_${booking.id}"),
                ) {
                    Icon(Icons.Filled.Star, contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(Modifier.width(8.dp))
                    Text(
                        text = if (isArabic) "قيّم تجربتك الآن" else "Rate Your Trip Now",
                        fontWeight = FontWeight.Bold,
                    )
                }
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun CompanyRatingCard(
    company: CompanyRatingSummary,
    isArabic: Boolean,
) {
    val semantic = LocalRihlaSemanticColors.current
    val ratingText = TripCardFormatters.ratingLabel(company.rating, company.ratingCount, isArabic)
    val starValue = (company.rating ?: 0.0).coerceIn(0.0, 5.0)

    Card(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("company_rating_card_${company.id}"),
        shape = RoundedCornerShape(20.dp),
        colors = CardDefaults.cardColors(containerColor = semantic.tripCardSurface),
        border = BorderStroke(1.dp, semantic.tripCardBorder),
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Surface(
                    modifier = Modifier.size(48.dp),
                    shape = RoundedCornerShape(14.dp),
                    color = semantic.tripCardInnerSurface,
                    border = BorderStroke(1.dp, semantic.tripCardBorder),
                ) {
                    if (!company.logoUrl.isNullOrBlank()) {
                        SubcomposeAsyncImage(
                            model = company.logoUrl,
                            contentDescription = company.name,
                            contentScale = ContentScale.Crop,
                            modifier = Modifier.fillMaxSize(),
                            error = {
                                Box(contentAlignment = Alignment.Center, modifier = Modifier.fillMaxSize()) {
                                    Icon(
                                        imageVector = Icons.Filled.DirectionsBus,
                                        contentDescription = null,
                                        tint = semantic.tripCardCyanAccent,
                                    )
                                }
                            },
                            success = { SubcomposeAsyncImageContent() },
                        )
                    } else {
                        Box(contentAlignment = Alignment.Center, modifier = Modifier.fillMaxSize()) {
                            Icon(
                                imageVector = Icons.Filled.DirectionsBus,
                                contentDescription = null,
                                tint = semantic.tripCardCyanAccent,
                            )
                        }
                    }
                }

                Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(
                        text = company.name.ifBlank { if (isArabic) "شركة نقل" else "Carrier" },
                        color = Color.White,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        repeat(5) { idx ->
                            val filled = starValue >= idx + 0.5
                            Icon(
                                imageVector = if (filled) Icons.Filled.Star else Icons.Filled.StarBorder,
                                contentDescription = null,
                                tint = if (filled) semantic.tripCardAmberBadgeText else semantic.tripCardTextMuted,
                                modifier = Modifier.size(16.dp),
                            )
                        }
                        Spacer(Modifier.width(4.dp))
                        Text(
                            text = ratingText,
                            color = semantic.tripCardAmberBadgeText,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold,
                        )
                    }
                }
            }

            val localizedBusTypes = remember(company.busTypes, isArabic) {
                company.busTypes.mapNotNull { TripCardFormatters.busTypeLabel(it, isArabic) }.distinct()
            }
            if (localizedBusTypes.isNotEmpty() || company.completedTripsCount > 0) {
                HorizontalDivider(color = semantic.tripCardBorder)
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    localizedBusTypes.forEach { busLabel ->
                        Surface(
                            shape = RoundedCornerShape(50),
                            color = semantic.tripCardAmberBadgeBg,
                            border = BorderStroke(1.dp, semantic.tripCardAmberBadgeBorder),
                        ) {
                            Text(
                                text = busLabel,
                                color = semantic.tripCardAmberBadgeText,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.SemiBold,
                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                            )
                        }
                    }
                    if (company.completedTripsCount > 0) {
                        Surface(
                            shape = RoundedCornerShape(50),
                            color = semantic.tripCardHeaderPillBg,
                            border = BorderStroke(1.dp, semantic.tripCardBorder),
                        ) {
                            Text(
                                text = if (isArabic) {
                                    "${company.completedTripsCount} رحلة منجزة"
                                } else {
                                    "${company.completedTripsCount} completed trips"
                                },
                                color = semantic.tripCardCyanAccent,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.SemiBold,
                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun RatedTripCompactCard(
    trip: TripSummary,
    isArabic: Boolean,
    onOpenTrip: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val busTypeText = TripCardFormatters.busTypeLabel(trip.busClassLabel, isArabic)
    val ratingText = TripCardFormatters.ratingLabel(trip.rating, trip.ratingCount, isArabic)

    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onOpenTrip)
            .testTag("rated_trip_card_${trip.id}"),
        shape = RoundedCornerShape(18.dp),
        colors = CardDefaults.cardColors(containerColor = semantic.tripCardSurface),
        border = BorderStroke(1.dp, semantic.tripCardBorder),
    ) {
        Column(
            modifier = Modifier.padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = "${trip.originCityName} ← ${trip.destinationCityName}",
                        color = Color.White,
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.Bold,
                    )
                    Text(
                        text = listOfNotNull(trip.carrierName, busTypeText).joinToString(" • "),
                        color = semantic.tripCardTextMuted,
                        style = MaterialTheme.typography.bodySmall,
                    )
                }
                Surface(
                    shape = RoundedCornerShape(50),
                    color = semantic.tripCardAmberBadgeBg,
                    border = BorderStroke(1.dp, semantic.tripCardAmberBadgeBorder),
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Star,
                            contentDescription = null,
                            tint = semantic.tripCardAmberBadgeText,
                            modifier = Modifier.size(14.dp),
                        )
                        Text(
                            text = ratingText,
                            color = semantic.tripCardAmberBadgeText,
                            fontSize = 11.5.sp,
                            fontWeight = FontWeight.Bold,
                        )
                    }
                }
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                trip.recommendationPercent?.takeIf { it > 0 }?.let { rec ->
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.ThumbUp,
                            contentDescription = null,
                            tint = semantic.tripCardSeatsGreen,
                            modifier = Modifier.size(14.dp),
                        )
                        Text(
                            text = if (isArabic) "$rec% يوصون بهذه الرحلة" else "$rec% recommend",
                            color = semantic.tripCardSeatsGreen,
                            fontSize = 11.5.sp,
                            fontWeight = FontWeight.SemiBold,
                        )
                    }
                } ?: Spacer(Modifier.width(1.dp))

                Text(
                    text = TripCardFormatters.formatPrice(trip.priceAmount, trip.currencyCode),
                    color = semantic.tripCardCyanAccent,
                    fontWeight = FontWeight.ExtraBold,
                    fontSize = 14.sp,
                )
            }
        }
    }
}

@Composable
private fun SubmitTripReviewDialog(
    booking: BookingRecord,
    isSubmitting: Boolean,
    errorMessage: String?,
    isArabic: Boolean,
    onDismiss: () -> Unit,
    onSubmit: (
        rating: Int,
        companyRating: Int?,
        agentRating: Int?,
        recommendation: Boolean,
        comment: String?,
    ) -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    var tripRating by remember(booking.id) { mutableIntStateOf(5) }
    var companyRating by remember(booking.id) { mutableIntStateOf(5) }
    var agentRating by remember(booking.id) { mutableIntStateOf(5) }
    var recommendation by remember(booking.id) { mutableStateOf(true) }
    var comment by remember(booking.id) { mutableStateOf("") }

    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = semantic.tripCardSurface,
        titleContentColor = Color.White,
        textContentColor = Color.White,
        title = {
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(
                    text = if (isArabic) "تقييم الرحلة #${booking.bookingNumber}" else "Rate Trip #${booking.bookingNumber}",
                    fontWeight = FontWeight.Bold,
                )
                Text(
                    text = "${booking.routeSummary} • ${booking.carrierName}",
                    color = semantic.tripCardTextMuted,
                    style = MaterialTheme.typography.bodySmall,
                )
            }
        },
        text = {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                InlineErrorBanner(message = errorMessage)

                StarRatingPickerRow(
                    title = if (isArabic) "تقييم الرحلة والحافلة" else "Trip & Coach Rating",
                    selectedStars = tripRating,
                    onSelect = { tripRating = it },
                    tagPrefix = "trip_star",
                    isArabic = isArabic,
                )

                StarRatingPickerRow(
                    title = if (isArabic) "تقييم شركة النقل" else "Carrier Rating",
                    selectedStars = companyRating,
                    onSelect = { companyRating = it },
                    tagPrefix = "company_star",
                    isArabic = isArabic,
                )

                if (!booking.agentId.isNullOrBlank()) {
                    StarRatingPickerRow(
                        title = if (isArabic) "تقييم الوكيل" else "Agent Rating",
                        selectedStars = agentRating,
                        onSelect = { agentRating = it },
                        tagPrefix = "agent_star",
                        isArabic = isArabic,
                    )
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        text = if (isArabic) "هل تنصح بهذه الرحلة؟" else "Recommend this trip?",
                        style = MaterialTheme.typography.bodyMedium,
                        color = Color.White,
                        modifier = Modifier.weight(1f),
                    )
                    Switch(
                        checked = recommendation,
                        onCheckedChange = { recommendation = it },
                        colors = SwitchDefaults.colors(
                            checkedThumbColor = Color.White,
                            checkedTrackColor = semantic.tripCardElectricBlue,
                        ),
                        modifier = Modifier.testTag("review_recommend_switch"),
                    )
                }

                OutlinedTextField(
                    value = comment,
                    onValueChange = { comment = it },
                    label = { Text(if (isArabic) "ملاحظاتك (اختياري)" else "Your comment (optional)") },
                    minLines = 2,
                    maxLines = 4,
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = semantic.tripCardElectricBlue,
                        unfocusedBorderColor = semantic.formFieldBorder,
                        focusedTextColor = Color.White,
                        unfocusedTextColor = Color.White,
                        focusedContainerColor = semantic.formFieldBg,
                        unfocusedContainerColor = semantic.formFieldBg,
                    ),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("review_comment_input"),
                )
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    onSubmit(
                        tripRating,
                        companyRating,
                        if (!booking.agentId.isNullOrBlank()) agentRating else null,
                        recommendation,
                        comment,
                    )
                },
                enabled = !isSubmitting,
                colors = ButtonDefaults.buttonColors(
                    containerColor = semantic.tripCardElectricBlue,
                    contentColor = Color.White,
                ),
                modifier = Modifier
                    .minimumInteractiveComponentSize()
                    .testTag("submit_review_button"),
            ) {
                if (isSubmitting) {
                    CircularProgressIndicator(
                        color = Color.White,
                        strokeWidth = 2.dp,
                        modifier = Modifier.size(18.dp),
                    )
                } else {
                    Text(stringResource(R.string.ratings_submit), fontWeight = FontWeight.Bold)
                }
            }
        },
        dismissButton = {
            TextButton(
                onClick = onDismiss,
                enabled = !isSubmitting,
                modifier = Modifier.minimumInteractiveComponentSize(),
            ) {
                Text(stringResource(R.string.cancel), color = semantic.tripCardTextMuted)
            }
        },
    )
}

@Composable
private fun StarRatingPickerRow(
    title: String,
    selectedStars: Int,
    onSelect: (Int) -> Unit,
    tagPrefix: String,
    isArabic: Boolean,
) {
    val semantic = LocalRihlaSemanticColors.current
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(
            text = title,
            color = semantic.tripCardTextMuted,
            style = MaterialTheme.typography.labelLarge,
            fontWeight = FontWeight.SemiBold,
        )
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.Start,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            for (star in 1..5) {
                IconButton(
                    onClick = { onSelect(star) },
                    modifier = Modifier
                        .minimumInteractiveComponentSize()
                        .testTag("${tagPrefix}_$star"),
                ) {
                    Icon(
                        imageVector = if (star <= selectedStars) Icons.Filled.Star else Icons.Filled.StarBorder,
                        contentDescription = if (isArabic) "$star من 5 نجوم" else "$star of 5 stars",
                        tint = if (star <= selectedStars) semantic.tripCardAmberBadgeText else semantic.tripCardTextMuted,
                        modifier = Modifier.size(28.dp),
                    )
                }
            }
        }
    }
}
