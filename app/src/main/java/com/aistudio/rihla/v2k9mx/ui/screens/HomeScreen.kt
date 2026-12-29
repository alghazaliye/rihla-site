package com.aistudio.rihla.v2k9mx.ui.screens

import android.app.DatePickerDialog
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Image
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
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Business
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.LocationOn
import androidx.compose.material.icons.filled.Menu
import androidx.compose.material.icons.filled.MyLocation
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.Remove
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.SwapVert
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.aistudio.rihla.v2k9mx.R
import com.aistudio.rihla.v2k9mx.data.BannerItem
import com.aistudio.rihla.v2k9mx.data.CityItem
import com.aistudio.rihla.v2k9mx.data.CompanyItem
import com.aistudio.rihla.v2k9mx.data.TripItem
import com.aistudio.rihla.v2k9mx.ui.HayyaUiState
import com.aistudio.rihla.v2k9mx.ui.theme.BrandBlue
import com.aistudio.rihla.v2k9mx.ui.theme.BrandNavy
import com.aistudio.rihla.v2k9mx.ui.theme.BrandSkyTint
import com.aistudio.rihla.v2k9mx.ui.theme.BrandTurquoise
import com.aistudio.rihla.v2k9mx.ui.theme.LightBorder
import com.aistudio.rihla.v2k9mx.ui.theme.LightSurfaceAlt
import com.aistudio.rihla.v2k9mx.ui.theme.StatusError
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccess
import com.aistudio.rihla.v2k9mx.ui.theme.StatusWarning
import java.util.Calendar
import java.util.Locale

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeScreen(
    state: HayyaUiState,
    onOriginSelected: (CityItem) -> Unit,
    onDestinationSelected: (CityItem) -> Unit,
    onSwapCities: () -> Unit,
    onBusTypeSelected: (String) -> Unit,
    onPassengerCountChanged: (Int) -> Unit,
    onDateSelected: (String) -> Unit,
    onSearchClick: () -> Unit,
    onNotificationsClick: () -> Unit,
    onMenuClick: () -> Unit,
    onRefresh: () -> Unit,
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    var pickerMode by remember { mutableStateOf<String?>(null) }

    LazyColumn(
        modifier = modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    listOf(Color(0xFFF7FAFF), Color(0xFFF1F7FF), Color(0xFFEAF3FD))
                )
            ),
        contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 112.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        item {
            HomeHeader(
                hasUnread = state.notifications.any { !it.isRead },
                onNotificationsClick = onNotificationsClick,
                onMenuClick = onMenuClick
            )
        }

        item {
            HeroBannerCarousel(banners = state.banners)
        }

        item {
            SearchCard(
                state = state,
                onOpenOriginPicker = { pickerMode = "origin" },
                onOpenDestinationPicker = { pickerMode = "destination" },
                onSwapCities = onSwapCities,
                onOpenBusTypePicker = { pickerMode = "bus_type" },
                onPassengerCountChanged = onPassengerCountChanged,
                onOpenDatePicker = {
                    val cal = Calendar.getInstance()
                    DatePickerDialog(
                        context,
                        { _, year, month, day ->
                            onDateSelected(String.format(Locale.US, "%04d-%02d-%02d", year, month + 1, day))
                        },
                        cal.get(Calendar.YEAR),
                        cal.get(Calendar.MONTH),
                        cal.get(Calendar.DAY_OF_MONTH)
                    ).show()
                },
                onSearchClick = onSearchClick
            )
        }

        if (state.homeError != null && state.companies.isEmpty() && state.upcomingTrips.isEmpty()) {
            item {
                Surface(
                    shape = RoundedCornerShape(18.dp),
                    color = MaterialTheme.colorScheme.errorContainer,
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(
                        modifier = Modifier.padding(14.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Text(
                            text = state.homeError,
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onErrorContainer,
                            modifier = Modifier.weight(1f)
                        )
                        Button(
                            onClick = onRefresh,
                            modifier = Modifier.testTag("home_retry_button")
                        ) {
                            Text(stringResource(R.string.retry))
                        }
                    }
                }
            }
        }

        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Icon(
                    imageVector = Icons.Filled.Business,
                    contentDescription = null,
                    tint = BrandNavy,
                    modifier = Modifier.size(20.dp)
                )
                Text(
                    text = stringResource(R.string.companies_title),
                    style = MaterialTheme.typography.titleMedium,
                    color = BrandNavy,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.weight(1f))
                if (state.isLoadingHome) {
                    CircularProgressIndicator(modifier = Modifier.size(18.dp), strokeWidth = 2.dp)
                }
            }
        }

        item {
            if (state.companies.isEmpty()) {
                Surface(
                    shape = RoundedCornerShape(18.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(1.dp, LightBorder),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text(
                        text = if (state.isLoadingHome) "جارٍ تحميل شركات النقل..." else "لا توجد شركات نقل متاحة حاليًا.",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.padding(16.dp),
                        textAlign = TextAlign.Center
                    )
                }
            } else {
                LazyRow(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    items(state.companies, key = { it.id }) { company ->
                        CompanyTile(company = company)
                    }
                }
            }
        }

        if (state.upcomingTrips.isNotEmpty()) {
            item {
                Text(
                    text = stringResource(R.string.upcoming_trips_title),
                    style = MaterialTheme.typography.titleMedium,
                    color = BrandNavy,
                    fontWeight = FontWeight.Bold
                )
            }
            items(state.upcomingTrips.take(5), key = { it.id }) { trip ->
                TripCardItem(trip = trip)
            }
        }
    }

    if (pickerMode != null) {
        ModalBottomSheet(
            onDismissRequest = { pickerMode = null },
            containerColor = MaterialTheme.colorScheme.surface
        ) {
            when (pickerMode) {
                "origin", "destination" -> CityPickerSheet(
                    title = if (pickerMode == "origin") stringResource(R.string.origin_city_label)
                    else stringResource(R.string.destination_city_label),
                    cities = state.cities,
                    onSelect = { city ->
                        if (pickerMode == "origin") onOriginSelected(city) else onDestinationSelected(city)
                        pickerMode = null
                    }
                )
                "bus_type" -> BusTypePickerSheet(
                    busTypes = state.availableBusTypes,
                    selected = state.selectedBusType,
                    onSelect = { type ->
                        onBusTypeSelected(type)
                        pickerMode = null
                    }
                )
            }
        }
    }
}

@Composable
private fun HomeHeader(
    hasUnread: Boolean,
    onNotificationsClick: () -> Unit,
    onMenuClick: () -> Unit
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Surface(
            shape = CircleShape,
            color = BrandSkyTint,
            shadowElevation = 2.dp,
            modifier = Modifier.size(48.dp)
        ) {
            IconButton(
                onClick = onMenuClick,
                modifier = Modifier.testTag("home_menu_button")
            ) {
                Icon(
                    imageVector = Icons.Filled.Menu,
                    contentDescription = stringResource(R.string.cd_menu),
                    tint = BrandNavy
                )
            }
        }

        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Image(
                painter = painterResource(R.drawable.hayya_icon),
                contentDescription = stringResource(R.string.cd_brand_logo),
                contentScale = ContentScale.Crop,
                modifier = Modifier
                    .size(42.dp)
                    .clip(RoundedCornerShape(12.dp))
            )
            Column(horizontalAlignment = Alignment.Start) {
                Text(
                    text = stringResource(R.string.app_name),
                    fontSize = 18.sp,
                    fontWeight = FontWeight.ExtraBold,
                    color = BrandNavy,
                    lineHeight = 20.sp
                )
                Text(
                    text = stringResource(R.string.brand_en),
                    fontSize = 10.sp,
                    fontWeight = FontWeight.Bold,
                    color = BrandNavy.copy(alpha = 0.78f),
                    letterSpacing = 0.8.sp
                )
            }
        }

        Box {
            Surface(
                shape = CircleShape,
                color = BrandSkyTint,
                shadowElevation = 2.dp,
                modifier = Modifier.size(48.dp)
            ) {
                IconButton(
                    onClick = onNotificationsClick,
                    modifier = Modifier.testTag("home_notifications_button")
                ) {
                    Icon(
                        imageVector = Icons.Filled.Notifications,
                        contentDescription = stringResource(R.string.cd_notifications),
                        tint = BrandBlue
                    )
                }
            }
            if (hasUnread) {
                Box(
                    modifier = Modifier
                        .size(10.dp)
                        .align(Alignment.TopEnd)
                        .offset(x = (-4).dp, y = 4.dp)
                        .clip(CircleShape)
                        .background(Color(0xFFE53935))
                )
            }
        }
    }
}

@Composable
private fun HeroBannerCarousel(banners: List<BannerItem>) {
    val pageCount = banners.size.coerceAtLeast(1)
    val pagerState = rememberPagerState(pageCount = { pageCount })

    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(190.dp)
            .shadow(10.dp, RoundedCornerShape(24.dp), spotColor = BrandNavy.copy(alpha = 0.16f))
            .clip(RoundedCornerShape(24.dp))
    ) {
        HorizontalPager(state = pagerState, modifier = Modifier.fillMaxSize()) { page ->
            val banner = banners.getOrNull(page)
            Box(modifier = Modifier.fillMaxSize()) {
                if (banner?.imageUrl != null) {
                    AsyncImage(
                        model = banner.imageUrl,
                        contentDescription = banner.title.ifBlank { stringResource(R.string.app_name) },
                        contentScale = ContentScale.Crop,
                        placeholder = painterResource(R.drawable.hero_bus_banner),
                        error = painterResource(R.drawable.hero_bus_banner),
                        modifier = Modifier.fillMaxSize()
                    )
                } else {
                    Image(
                        painter = painterResource(R.drawable.hero_bus_banner),
                        contentDescription = stringResource(R.string.app_name),
                        contentScale = ContentScale.Crop,
                        modifier = Modifier.fillMaxSize()
                    )
                }

                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(
                            Brush.verticalGradient(
                                listOf(
                                    Color.White.copy(alpha = 0.15f),
                                    Color.Transparent,
                                    BrandNavy.copy(alpha = 0.45f)
                                )
                            )
                        )
                )

                Surface(
                    shape = RoundedCornerShape(999.dp),
                    color = BrandNavy.copy(alpha = 0.88f),
                    modifier = Modifier
                        .align(Alignment.BottomEnd)
                        .padding(end = 14.dp, bottom = 26.dp)
                ) {
                    Text(
                        text = banner?.ctaText?.ifBlank { stringResource(R.string.brand_tagline) }
                            ?: stringResource(R.string.brand_tagline),
                        color = Color.White,
                        style = MaterialTheme.typography.labelLarge,
                        modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp)
                    )
                }
            }
        }

        if (pageCount > 1) {
            Row(
                modifier = Modifier
                    .align(Alignment.BottomCenter)
                    .padding(bottom = 10.dp),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                repeat(pageCount) { index ->
                    val selected = pagerState.currentPage == index
                    Box(
                        modifier = Modifier
                            .height(7.dp)
                            .width(if (selected) 22.dp else 7.dp)
                            .clip(CircleShape)
                            .background(if (selected) Color.White else Color.White.copy(alpha = 0.55f))
                    )
                }
            }
        }
    }
}

@Composable
private fun SearchCard(
    state: HayyaUiState,
    onOpenOriginPicker: () -> Unit,
    onOpenDestinationPicker: () -> Unit,
    onSwapCities: () -> Unit,
    onOpenBusTypePicker: () -> Unit,
    onPassengerCountChanged: (Int) -> Unit,
    onOpenDatePicker: () -> Unit,
    onSearchClick: () -> Unit
) {
    Surface(
        shape = RoundedCornerShape(26.dp),
        color = MaterialTheme.colorScheme.surface,
        shadowElevation = 6.dp,
        border = BorderStroke(1.dp, Color.White),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Icon(
                    imageVector = Icons.Filled.LocationOn,
                    contentDescription = null,
                    tint = BrandBlue,
                    modifier = Modifier.size(22.dp)
                )
                Text(
                    text = stringResource(R.string.search_card_title),
                    style = MaterialTheme.typography.titleLarge,
                    color = BrandNavy,
                    fontWeight = FontWeight.ExtraBold
                )
            }

            Box(modifier = Modifier.fillMaxWidth()) {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    SelectorPillField(
                        label = stringResource(R.string.origin_city_label),
                        value = state.originCity?.displayName ?: stringResource(R.string.choose_city),
                        icon = Icons.Filled.MyLocation,
                        trailingContent = null,
                        onClick = onOpenOriginPicker,
                        testTag = "origin_city_field"
                    )
                    SelectorPillField(
                        label = stringResource(R.string.destination_city_label),
                        value = state.destinationCity?.displayName ?: stringResource(R.string.choose_city),
                        icon = Icons.Filled.LocationOn,
                        trailingContent = null,
                        onClick = onOpenDestinationPicker,
                        testTag = "destination_city_field"
                    )
                }

                Surface(
                    shape = CircleShape,
                    color = BrandSkyTint,
                    shadowElevation = 3.dp,
                    border = BorderStroke(2.dp, Color.White),
                    modifier = Modifier
                        .align(Alignment.CenterEnd)
                        .padding(end = 14.dp)
                        .size(48.dp)
                ) {
                    IconButton(
                        onClick = onSwapCities,
                        modifier = Modifier.testTag("swap_cities_button")
                    ) {
                        Icon(
                            imageVector = Icons.Filled.SwapVert,
                            contentDescription = stringResource(R.string.cd_swap_cities),
                            tint = BrandNavy
                        )
                    }
                }
            }

            SelectorPillField(
                label = stringResource(R.string.bus_type_label),
                value = state.selectedBusType.ifBlank { stringResource(R.string.all_bus_types) },
                icon = Icons.Filled.DirectionsBus,
                trailingContent = {
                    Icon(
                        imageVector = Icons.Filled.KeyboardArrowDown,
                        contentDescription = null,
                        tint = BrandNavy
                    )
                },
                onClick = onOpenBusTypePicker,
                testTag = "bus_type_field"
            )

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                // Date picker pill
                Surface(
                    shape = RoundedCornerShape(18.dp),
                    color = LightSurfaceAlt,
                    border = BorderStroke(1.dp, LightBorder),
                    modifier = Modifier
                        .weight(1f)
                        .heightIn(min = 66.dp)
                        .clip(RoundedCornerShape(18.dp))
                        .clickable(onClick = onOpenDatePicker)
                        .testTag("travel_date_field")
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .size(38.dp)
                                .clip(CircleShape)
                                .background(BrandSkyTint),
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(
                                imageVector = Icons.Filled.CalendarMonth,
                                contentDescription = null,
                                tint = BrandBlue,
                                modifier = Modifier.size(20.dp)
                            )
                        }
                        Column {
                            Text(
                                text = stringResource(R.string.travel_date_label),
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                            Text(
                                text = state.travelDate,
                                style = MaterialTheme.typography.labelLarge,
                                color = BrandNavy,
                                maxLines = 1
                            )
                        }
                    }
                }

                // Passenger stepper pill
                Surface(
                    shape = RoundedCornerShape(18.dp),
                    color = LightSurfaceAlt,
                    border = BorderStroke(1.dp, LightBorder),
                    modifier = Modifier
                        .weight(1f)
                        .heightIn(min = 66.dp)
                ) {
                    Column(
                        modifier = Modifier.padding(horizontal = 6.dp, vertical = 4.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.Center
                    ) {
                        Text(
                            text = stringResource(R.string.passengers_label),
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween,
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            IconButton(
                                onClick = { onPassengerCountChanged(state.passengerCount - 1) },
                                modifier = Modifier.testTag("passengers_decrement_button")
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.Remove,
                                    contentDescription = stringResource(R.string.cd_decrease_passengers),
                                    tint = BrandNavy,
                                    modifier = Modifier.size(18.dp)
                                )
                            }
                            Text(
                                text = state.passengerCount.toString(),
                                style = MaterialTheme.typography.titleMedium,
                                color = BrandNavy,
                                fontWeight = FontWeight.Bold
                            )
                            IconButton(
                                onClick = { onPassengerCountChanged(state.passengerCount + 1) },
                                modifier = Modifier.testTag("passengers_increment_button")
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.Add,
                                    contentDescription = stringResource(R.string.cd_increase_passengers),
                                    tint = BrandNavy,
                                    modifier = Modifier.size(18.dp)
                                )
                            }
                        }
                    }
                }
            }

            Button(
                onClick = onSearchClick,
                shape = RoundedCornerShape(18.dp),
                colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
                modifier = Modifier
                    .fillMaxWidth()
                    .height(54.dp)
                    .testTag("search_trips_button")
            ) {
                Icon(
                    imageVector = Icons.Filled.Search,
                    contentDescription = null,
                    tint = Color.White,
                    modifier = Modifier.size(20.dp)
                )
                Spacer(Modifier.width(8.dp))
                Text(
                    text = stringResource(R.string.search_trip_cta),
                    style = MaterialTheme.typography.titleMedium,
                    color = Color.White,
                    fontWeight = FontWeight.Bold
                )
            }
        }
    }
}

@Composable
private fun SelectorPillField(
    label: String,
    value: String,
    icon: ImageVector,
    trailingContent: @Composable (() -> Unit)?,
    onClick: () -> Unit,
    testTag: String
) {
    Surface(
        shape = RoundedCornerShape(18.dp),
        color = LightSurfaceAlt,
        border = BorderStroke(1.dp, LightBorder),
        modifier = Modifier
            .fillMaxWidth()
            .heightIn(min = 64.dp)
            .clip(RoundedCornerShape(18.dp))
            .clickable(onClick = onClick)
            .testTag(testTag)
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Box(
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .background(BrandSkyTint),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = BrandBlue,
                    modifier = Modifier.size(22.dp)
                )
            }
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = label,
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Text(
                    text = value,
                    style = MaterialTheme.typography.titleMedium,
                    color = BrandNavy,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }
            trailingContent?.invoke()
        }
    }
}

@Composable
private fun CompanyTile(company: CompanyItem) {
    Surface(
        shape = RoundedCornerShape(18.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, LightBorder),
        shadowElevation = 2.dp,
        modifier = Modifier
            .width(104.dp)
            .height(92.dp)
    ) {
        Column(
            modifier = Modifier.padding(8.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            if (company.logoUrl != null) {
                AsyncImage(
                    model = company.logoUrl,
                    contentDescription = company.name,
                    contentScale = ContentScale.Fit,
                    modifier = Modifier.size(40.dp)
                )
            } else {
                Icon(
                    imageVector = Icons.Filled.DirectionsBus,
                    contentDescription = company.name,
                    tint = BrandBlue,
                    modifier = Modifier.size(34.dp)
                )
            }
            Spacer(Modifier.height(6.dp))
            Text(
                text = company.name,
                style = MaterialTheme.typography.labelSmall,
                color = BrandNavy,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
                textAlign = TextAlign.Center,
                fontWeight = FontWeight.SemiBold
            )
        }
    }
}

@Composable
private fun CityPickerSheet(
    title: String,
    cities: List<CityItem>,
    onSelect: (CityItem) -> Unit
) {
    var query by remember { mutableStateOf("") }
    val filtered = remember(cities, query) {
        if (query.isBlank()) cities
        else cities.filter {
            it.nameAr.contains(query, ignoreCase = true) ||
                it.nameEn.contains(query, ignoreCase = true)
        }
    }
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 8.dp)
    ) {
        Text(
            text = title,
            style = MaterialTheme.typography.titleLarge,
            color = BrandNavy,
            modifier = Modifier.padding(bottom = 12.dp)
        )
        OutlinedTextField(
            value = query,
            onValueChange = { query = it },
            placeholder = { Text("ابحث عن مدينة...") },
            singleLine = true,
            shape = RoundedCornerShape(16.dp),
            modifier = Modifier
                .fillMaxWidth()
                .padding(bottom = 12.dp)
                .testTag("city_search_input")
        )
        if (filtered.isEmpty()) {
            Text(
                text = if (cities.isEmpty()) "لم يتم تحميل المدن بعد." else "لا توجد مدن مطابقة.",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(vertical = 24.dp)
            )
        } else {
            LazyColumn(
                modifier = Modifier.heightIn(max = 360.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
                contentPadding = PaddingValues(bottom = 24.dp)
            ) {
                items(filtered, key = { it.id }) { city ->
                    Surface(
                        shape = RoundedCornerShape(14.dp),
                        color = LightSurfaceAlt,
                        modifier = Modifier
                            .fillMaxWidth()
                            .heightIn(min = 50.dp)
                            .clip(RoundedCornerShape(14.dp))
                            .clickable { onSelect(city) }
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Filled.LocationOn,
                                contentDescription = null,
                                tint = BrandBlue,
                                modifier = Modifier.size(20.dp)
                            )
                            Text(
                                text = city.displayName,
                                style = MaterialTheme.typography.bodyLarge,
                                color = BrandNavy,
                                fontWeight = FontWeight.Medium
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun BusTypePickerSheet(
    busTypes: List<String>,
    selected: String,
    onSelect: (String) -> Unit
) {
    val options = listOf("" to stringResource(R.string.all_bus_types)) + busTypes.map { it to it }
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Text(
            text = stringResource(R.string.bus_type_label),
            style = MaterialTheme.typography.titleLarge,
            color = BrandNavy,
            modifier = Modifier.padding(bottom = 6.dp)
        )
        options.forEach { (key, label) ->
            val isSelected = selected == key
            Surface(
                shape = RoundedCornerShape(14.dp),
                color = if (isSelected) BrandSkyTint else LightSurfaceAlt,
                border = if (isSelected) BorderStroke(1.5.dp, BrandBlue) else null,
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(min = 50.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .clickable { onSelect(key) }
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = label,
                        style = MaterialTheme.typography.bodyLarge,
                        color = BrandNavy,
                        fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Normal
                    )
                }
            }
        }
        Spacer(Modifier.height(24.dp))
    }
}

private fun formatTripPrice(amount: Double, currencyCode: String): String {
    val formatted = if (amount == kotlin.math.round(amount)) {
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

@Composable
fun TripCardItem(trip: TripItem, modifier: Modifier = Modifier) {
    val seatRatio = when {
        trip.totalSeats > 0 -> (trip.availableSeats.toFloat() / trip.totalSeats.toFloat()).coerceIn(0f, 1f)
        trip.availableSeats > 0 -> 0.65f
        else -> 0f
    }

    Surface(
        shape = RoundedCornerShape(22.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, LightBorder),
        shadowElevation = 4.dp,
        modifier = modifier
            .fillMaxWidth()
            .testTag("trip_card_${trip.id}")
    ) {
        Column(modifier = Modifier.padding(16.dp)) {
            // Top row: logo box, carrier name + bus class, optional rating pill
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Box(
                    modifier = Modifier
                        .size(46.dp)
                        .clip(RoundedCornerShape(14.dp))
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
                        Icon(
                            imageVector = Icons.Filled.DirectionsBus,
                            contentDescription = trip.companyName,
                            tint = BrandBlue,
                            modifier = Modifier.size(24.dp)
                        )
                    }
                }
                Spacer(Modifier.width(12.dp))
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = trip.companyName.ifBlank { "شركة نقل" },
                        fontSize = 15.sp,
                        fontWeight = FontWeight.ExtraBold,
                        color = MaterialTheme.colorScheme.onSurface,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                    if (trip.busType.isNotBlank()) {
                        Text(
                            text = trip.busType,
                            fontSize = 12.5.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
                val rating = trip.rating
                if (rating != null && rating > 0.0) {
                    Surface(
                        shape = RoundedCornerShape(999.dp),
                        color = BrandTurquoise.copy(alpha = 0.14f)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 9.dp, vertical = 5.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(
                                imageVector = Icons.Filled.Star,
                                contentDescription = null,
                                tint = BrandTurquoise,
                                modifier = Modifier.size(15.dp)
                            )
                            Spacer(Modifier.width(3.dp))
                            Text(
                                text = String.format(Locale.US, "%.1f", rating),
                                fontSize = 12.sp,
                                fontWeight = FontWeight.ExtraBold,
                                color = BrandTurquoise
                            )
                        }
                    }
                }
            }

            Spacer(Modifier.height(16.dp))

            // Middle row: departure time/city -> arrow + duration -> arrival time/city
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(
                    modifier = Modifier.weight(1f),
                    horizontalAlignment = Alignment.Start
                ) {
                    Text(
                        text = trip.departureTime.ifBlank { trip.travelDate },
                        fontSize = 17.sp,
                        fontWeight = FontWeight.Black,
                        color = MaterialTheme.colorScheme.onSurface
                    )
                    Text(
                        text = trip.originCity.ifBlank { "الانطلاق" },
                        fontSize = 13.sp,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }

                Column(
                    horizontalAlignment = Alignment.CenterHorizontally,
                    modifier = Modifier.padding(horizontal = 8.dp)
                ) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Filled.ArrowForward,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.secondary,
                        modifier = Modifier.size(18.dp)
                    )
                    if (trip.durationText.isNotBlank()) {
                        Text(
                            text = trip.durationText,
                            fontSize = 11.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }

                Column(
                    modifier = Modifier.weight(1f),
                    horizontalAlignment = Alignment.End
                ) {
                    Text(
                        text = trip.arrivalTime.ifBlank { "--:--" },
                        fontSize = 17.sp,
                        fontWeight = FontWeight.Black,
                        color = MaterialTheme.colorScheme.onSurface
                    )
                    Text(
                        text = trip.destinationCity.ifBlank { "الوصول" },
                        fontSize = 13.sp,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }

            Spacer(Modifier.height(14.dp))

            // Seat availability progress bar
            LinearProgressIndicator(
                progress = { seatRatio },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(5.dp)
                    .clip(RoundedCornerShape(999.dp)),
                color = if (trip.availableSeats > 5) StatusSuccess else StatusWarning,
                trackColor = MaterialTheme.colorScheme.outline.copy(alpha = 0.25f)
            )

            Spacer(Modifier.height(10.dp))

            // Bottom row: available seats + formatted price
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "${trip.availableSeats} مقعد متاح",
                    fontSize = 12.5.sp,
                    fontWeight = FontWeight.Bold,
                    color = if (trip.availableSeats > 0) StatusSuccess else StatusError
                )
                Text(
                    text = formatTripPrice(trip.priceAmount, trip.currency),
                    fontSize = 17.sp,
                    fontWeight = FontWeight.Black,
                    color = BrandNavy
                )
            }
        }
    }
}
