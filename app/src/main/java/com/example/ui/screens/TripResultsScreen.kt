package com.example.ui.screens

import androidx.compose.foundation.BorderStroke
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
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.Sort
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.FilterList
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.domain.model.TripSortOption
import com.example.domain.model.TripSummary
import com.example.ui.components.EmptyStateCard
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.RihlaAvailableTripsHeader
import com.example.ui.components.RihlaTripShowcaseCard
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.BookingFlowUiState

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun TripResultsScreen(
    state: BookingFlowUiState,
    isArabic: Boolean,
    onRetry: () -> Unit,
    onEditSearch: () -> Unit,
    onUpdateSortFilter: (TripSortOption, String?) -> Unit,
    onSelectTrip: (TripSummary) -> Unit,
    onBack: () -> Unit,
) {
    var showFilterSheet by remember { mutableStateOf(false) }
    val semantic = LocalRihlaSemanticColors.current

    Scaffold(
        containerColor = semantic.seatCanvasBg,
        topBar = {
            TopAppBar(
                title = {
                    Text(
                        text = stringResource(R.string.results_title),
                        color = semantic.tripCardTextPrimary,
                        fontWeight = FontWeight.Bold,
                    )
                },
                navigationIcon = {
                    IconButton(
                        onClick = onBack,
                        modifier = Modifier.minimumInteractiveComponentSize(),
                    ) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                            contentDescription = stringResource(R.string.cd_back),
                            tint = semantic.tripCardTextPrimary,
                        )
                    }
                },
                actions = {
                    IconButton(
                        onClick = { showFilterSheet = true },
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("results_sort_filter_button"),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.FilterList,
                            contentDescription = stringResource(R.string.action_sort_filter),
                            tint = semantic.tripCardTextPrimary,
                        )
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = semantic.seatCanvasBg,
                ),
            )
        },
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding),
            contentAlignment = Alignment.TopCenter,
        ) {
            Column(
                modifier = Modifier
                    .widthIn(max = 640.dp)
                    .fillMaxSize()
                    .padding(horizontal = 16.dp),
            ) {
                // Dark search summary bar matching midnight-navy theme
                Surface(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(16.dp),
                    color = semantic.tripCardSurface,
                    border = BorderStroke(1.dp, semantic.tripCardBorder),
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            val origin = state.searchQuery.originCity?.name ?: "-"
                            val dest = state.searchQuery.destinationCity?.name ?: "-"
                            Text(
                                text = "$origin ← $dest",
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                                color = semantic.tripCardTextPrimary,
                            )
                            Text(
                                text = "${state.searchQuery.travelDate} • ${state.searchQuery.passengersCount} ${if (isArabic) "ركاب" else "passengers"}",
                                style = MaterialTheme.typography.bodySmall,
                                color = semantic.tripCardTextMuted,
                            )
                        }
                        OutlinedButton(
                            onClick = onEditSearch,
                            colors = ButtonDefaults.outlinedButtonColors(
                                containerColor = semantic.formFieldBg,
                                contentColor = semantic.tripCardCyanAccent,
                            ),
                            border = BorderStroke(1.dp, semantic.formFieldBorder),
                            modifier = Modifier
                                .minimumInteractiveComponentSize()
                                .testTag("results_edit_search_button"),
                            contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp),
                        ) {
                            Icon(Icons.Filled.Edit, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(Modifier.width(6.dp))
                            Text(stringResource(R.string.action_edit_search))
                        }
                    }
                }

                Spacer(Modifier.height(10.dp))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    OutlinedButton(
                        onClick = { showFilterSheet = true },
                        colors = ButtonDefaults.outlinedButtonColors(
                            containerColor = semantic.formFieldBg,
                            contentColor = semantic.tripCardTextPrimary,
                        ),
                        border = BorderStroke(1.dp, semantic.formFieldBorder),
                        modifier = Modifier
                            .weight(1f)
                            .minimumInteractiveComponentSize()
                            .testTag("results_sort_button"),
                    ) {
                        Icon(Icons.AutoMirrored.Filled.Sort, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(6.dp))
                        Text(if (isArabic) "فرز" else "Sort")
                    }
                    OutlinedButton(
                        onClick = { showFilterSheet = true },
                        colors = ButtonDefaults.outlinedButtonColors(
                            containerColor = semantic.formFieldBg,
                            contentColor = semantic.tripCardTextPrimary,
                        ),
                        border = BorderStroke(1.dp, semantic.formFieldBorder),
                        modifier = Modifier
                            .weight(1f)
                            .minimumInteractiveComponentSize()
                            .testTag("results_filter_button"),
                    ) {
                        Icon(Icons.Filled.FilterList, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(6.dp))
                        Text(if (isArabic) "تصفية" else "Filter")
                    }
                }

                Spacer(Modifier.height(12.dp))

                when {
                    state.isSearchingTrips -> {
                        LoadingSkeletonList(count = 4, darkWebsiteStyle = semantic.isDarkPalette)
                    }
                    state.searchResultsError != null -> {
                        NetworkErrorState(
                            message = state.searchResultsError,
                            onRetry = onRetry,
                            darkWebsiteStyle = semantic.isDarkPalette,
                        )
                    }
                    state.filteredResults.isEmpty() -> {
                        EmptyStateCard(
                            title = stringResource(R.string.no_trips_found),
                            subtitle = if (isArabic) {
                                "جرّب تغيير تاريخ السفر أو مدينة الانطلاق والوصول."
                            } else {
                                "Try changing your travel date or selected route."
                            },
                            actionLabel = stringResource(R.string.action_edit_search),
                            onAction = onEditSearch,
                            darkWebsiteStyle = semantic.isDarkPalette,
                        )
                    }
                    else -> {
                        LazyColumn(
                            verticalArrangement = Arrangement.spacedBy(16.dp),
                            contentPadding = PaddingValues(bottom = 24.dp),
                        ) {
                            item(key = "results_header") {
                                RihlaAvailableTripsHeader(
                                    count = state.filteredResults.size,
                                    isArabic = isArabic,
                                    modifier = Modifier.padding(bottom = 2.dp),
                                )
                            }
                            items(state.filteredResults, key = { it.id }) { trip ->
                                RihlaTripShowcaseCard(
                                    trip = trip,
                                    isArabic = isArabic,
                                    onBookClick = { onSelectTrip(trip) },
                                    cardTestTag = "trip_card_${trip.id}",
                                    actionTestTag = "trip_details_button_${trip.id}",
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    if (showFilterSheet) {
        var tempSort by remember(state.sortOption) { mutableStateOf(state.sortOption) }
        var tempCarrier by remember(state.selectedCarrierFilter) { mutableStateOf(state.selectedCarrierFilter) }

        ModalBottomSheet(
            onDismissRequest = { showFilterSheet = false },
            containerColor = semantic.tripCardSurface,
            contentColor = semantic.tripCardTextPrimary,
        ) {
            val chipColors = FilterChipDefaults.filterChipColors(
                containerColor = semantic.formFieldBg,
                labelColor = semantic.tripCardTextMuted,
                selectedContainerColor = semantic.tripCardElectricBlue.copy(alpha = 0.24f),
                selectedLabelColor = semantic.tripCardCyanAccent,
            )
            val chipBorder: @Composable (Boolean) -> BorderStroke = { selected ->
                BorderStroke(
                    width = 1.dp,
                    color = if (selected) semantic.tripCardCyanAccent else semantic.formFieldBorder,
                )
            }

            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp, vertical = 8.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                Text(
                    text = stringResource(R.string.action_sort_filter),
                    style = MaterialTheme.typography.titleLarge,
                    color = semantic.tripCardTextPrimary,
                    fontWeight = FontWeight.Bold,
                )

                Text(
                    text = if (isArabic) "الفرز حسب" else "Sort by",
                    style = MaterialTheme.typography.titleSmall,
                    color = semantic.tripCardGoldStart,
                    fontWeight = FontWeight.SemiBold,
                )
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    val sortLabels = mapOf(
                        TripSortOption.DEPARTURE_TIME_ASC to (if (isArabic) "وقت المغادرة" else "Departure Time"),
                        TripSortOption.PRICE_ASC to (if (isArabic) "الأقل سعرًا" else "Lowest Price"),
                        TripSortOption.PRICE_DESC to (if (isArabic) "الأعلى سعرًا" else "Highest Price"),
                        TripSortOption.AVAILABLE_SEATS_DESC to (if (isArabic) "المقاعد المتاحة" else "Available Seats"),
                    )
                    sortLabels.forEach { (option, label) ->
                        val selected = tempSort == option
                        FilterChip(
                            selected = selected,
                            onClick = { tempSort = option },
                            label = { Text(label) },
                            colors = chipColors,
                            border = chipBorder(selected),
                        )
                    }
                }

                if (state.availableCarriers.isNotEmpty()) {
                    Text(
                        text = if (isArabic) "شركة النقل" else "Carrier",
                        style = MaterialTheme.typography.titleSmall,
                        color = semantic.tripCardGoldStart,
                        fontWeight = FontWeight.SemiBold,
                    )
                    FlowRow(
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        val allSelected = tempCarrier == null
                        FilterChip(
                            selected = allSelected,
                            onClick = { tempCarrier = null },
                            label = { Text(if (isArabic) "الكل" else "All") },
                            colors = chipColors,
                            border = chipBorder(allSelected),
                        )
                        state.availableCarriers.forEach { carrier ->
                            val selected = tempCarrier == carrier
                            FilterChip(
                                selected = selected,
                                onClick = { tempCarrier = carrier },
                                label = { Text(carrier) },
                                colors = chipColors,
                                border = chipBorder(selected),
                            )
                        }
                    }
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    OutlinedButton(
                        onClick = {
                            onUpdateSortFilter(TripSortOption.DEPARTURE_TIME_ASC, null)
                            showFilterSheet = false
                        },
                        shape = RoundedCornerShape(14.dp),
                        border = BorderStroke(1.dp, semantic.formFieldBorder),
                        colors = ButtonDefaults.outlinedButtonColors(
                            containerColor = semantic.formFieldBg,
                            contentColor = semantic.tripCardTextPrimary,
                        ),
                        modifier = Modifier
                            .weight(1f)
                            .minimumInteractiveComponentSize()
                            .testTag("results_reset_filter_button"),
                    ) {
                        Text(if (isArabic) "إعادة ضبط" else "Reset")
                    }
                    Button(
                        onClick = {
                            onUpdateSortFilter(tempSort, tempCarrier)
                            showFilterSheet = false
                        },
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = semantic.tripCardElectricBlue,
                            contentColor = Color.White,
                        ),
                        modifier = Modifier
                            .weight(1f)
                            .minimumInteractiveComponentSize()
                            .testTag("results_apply_filter_button"),
                    ) {
                        Text(if (isArabic) "تطبيق" else "Apply", fontWeight = FontWeight.Bold)
                    }
                }
                Spacer(Modifier.height(16.dp))
            }
        }
    }
}
