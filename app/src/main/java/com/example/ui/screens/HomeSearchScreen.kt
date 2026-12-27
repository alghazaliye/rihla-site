package com.example.ui.screens

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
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
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.Link
import androidx.compose.material.icons.filled.LocationOn
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Menu
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.People
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.QrCode2
import androidx.compose.material.icons.filled.Remove
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.SearchOff
import androidx.compose.material.icons.filled.SupportAgent
import androidx.compose.material.icons.filled.SwapVert
import androidx.compose.material.icons.filled.TripOrigin
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DatePicker
import androidx.compose.material3.DatePickerDialog
import androidx.compose.material3.ElevatedAssistChip
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.material3.rememberDatePickerState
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
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import coil.compose.AsyncImage
import coil.compose.SubcomposeAsyncImage
import com.example.R
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppSectionItem
import com.example.domain.model.AppSectionVisibilityHelper
import com.example.domain.model.BackendConfigStatus
import com.example.domain.model.BookingRecord
import com.example.domain.model.CityOption
import com.example.domain.model.HomeBannerElement
import com.example.domain.model.HomeElementType
import com.example.domain.model.TripSummary
import com.example.domain.model.VisualLayoutScreen
import com.example.ui.components.DynamicVisualLayoutSection
import com.example.ui.components.BackendStatusNoticeBanner
import com.example.ui.components.BookingStatusChip
import com.example.ui.components.EmptyStateCard
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.RihlaAvailableTripsHeader
import com.example.ui.components.RihlaBrandMark
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.RihlaTripShowcaseCard
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.theme.RihlaElevation
import com.example.ui.theme.RihlaSpacing
import com.example.ui.viewmodel.BookingFlowUiState
import com.example.ui.viewmodel.SessionState
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeSearchScreen(
    bookingState: BookingFlowUiState,
    sessionState: SessionState,
    backendStatus: BackendConfigStatus,
    isArabic: Boolean,
    contentPadding: PaddingValues,
    upcomingBookings: List<BookingRecord> = emptyList(),
    onLoadUpcomingBookings: () -> Unit = {},
    onOpenBookingDetail: (String) -> Unit = {},
    onSelectUpcomingTrip: (TripSummary) -> Unit = {},
    onSelectOrigin: (CityOption) -> Unit,
    onSelectDestination: (CityOption) -> Unit,
    onSwapCities: () -> Unit,
    onSelectDate: (String) -> Unit,
    onSetPassengersCount: (Int) -> Unit,
    onReloadCities: () -> Unit,
    onReloadUpcomingTrips: () -> Unit = {},
    onSearchTrips: () -> Unit,
    onOpenNotifications: () -> Unit,
    onOpenLogin: () -> Unit,
    onOpenDrawer: () -> Unit = {},
    unreadNotificationsCount: Int = 0,
    appSettings: AndroidAppSettings = AndroidAppSettings(),
    appSections: List<AppSectionItem> = emptyList(),
    homeElements: List<HomeBannerElement> = emptyList(),
    visualLayout: VisualLayoutScreen? = null,
    onOpenSection: (String) -> Unit = {},
    onOpenExternalUrl: (String) -> Unit = {},
) {
    var pickingOrigin by remember { mutableStateOf<Boolean?>(null) }
    var showDatePicker by remember { mutableStateOf(false) }
    var swapTurns by remember { mutableIntStateOf(0) }
    val swapRotation by animateFloatAsState(
        targetValue = swapTurns * 180f,
        animationSpec = spring(stiffness = 500f),
        label = "swap_cities_rotation",
    )
    val semantic = LocalRihlaSemanticColors.current

    LaunchedEffect(sessionState) {
        if (sessionState is SessionState.Authenticated) {
            onLoadUpcomingBookings()
        }
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .padding(contentPadding)
            .statusBarsPadding(),
        contentAlignment = Alignment.TopCenter,
    ) {
        Column(
            modifier = Modifier
                .widthIn(max = 620.dp)
                .fillMaxWidth()
                .verticalScroll(rememberScrollState()),
        ) {
            // Top bar with Drawer button + Rihla brand + user chip / login chip + notifications
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = RihlaSpacing.md, vertical = 12.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp),
                ) {
                    IconButton(
                        onClick = onOpenDrawer,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("home_drawer_button"),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Menu,
                            contentDescription = stringResource(R.string.cd_menu),
                            tint = MaterialTheme.colorScheme.onBackground,
                        )
                    }
                    RihlaBrandMark(
                        compact = true,
                        appNameOverride = appSettings.appName.takeIf { it.isNotBlank() },
                        logoUrl = appSettings.logoUrl,
                    )
                }
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(RihlaSpacing.sm),
                ) {
                    if (sessionState is SessionState.Authenticated) {
                        Surface(
                            modifier = Modifier
                                .minimumInteractiveComponentSize()
                                .clip(RoundedCornerShape(50))
                                .clickable(onClick = onOpenDrawer)
                                .testTag("home_user_drawer_chip"),
                            shape = RoundedCornerShape(50),
                            color = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.72f),
                            border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.25f)),
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(6.dp),
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.Person,
                                    contentDescription = null,
                                    tint = MaterialTheme.colorScheme.onPrimaryContainer,
                                    modifier = Modifier.size(16.dp),
                                )
                                Text(
                                    text = sessionState.user.fullName.substringBefore(" "),
                                    style = MaterialTheme.typography.labelMedium,
                                    color = MaterialTheme.colorScheme.onPrimaryContainer,
                                    fontWeight = FontWeight.SemiBold,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                )
                            }
                        }
                    } else if (sessionState is SessionState.Guest) {
                        OutlinedButton(
                            onClick = onOpenLogin,
                            modifier = Modifier
                                .minimumInteractiveComponentSize()
                                .testTag("home_login_chip"),
                            contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp),
                        ) {
                            Icon(Icons.Filled.Person, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(Modifier.width(6.dp))
                            Text(
                                text = stringResource(R.string.action_login),
                                style = MaterialTheme.typography.labelMedium,
                            )
                        }
                    }
                    IconButton(
                        onClick = onOpenNotifications,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("home_notifications_button"),
                    ) {
                        BadgedBox(
                            badge = {
                                if (unreadNotificationsCount > 0) {
                                    Badge(
                                        containerColor = semantic.tripCardGoldStart,
                                        contentColor = androidx.compose.ui.graphics.Color(0xFF0E1526),
                                    ) {
                                        Text(
                                            text = if (unreadNotificationsCount > 99) "99+" else "$unreadNotificationsCount",
                                        )
                                    }
                                }
                            },
                        ) {
                            Icon(
                                imageVector = Icons.Filled.Notifications,
                                contentDescription = stringResource(R.string.cd_notifications),
                                tint = MaterialTheme.colorScheme.secondary,
                            )
                        }
                    }
                }
            }

            // Hero travel banner controlled by server (`settings/android-app/home` banner -> `splash_image_path` -> local fallback)
            val visibleElements = remember(homeElements) {
                homeElements.filter { it.isVisible }.sortedBy { it.sortOrder }
            }
            val heroBannerElement = remember(visibleElements) {
                visibleElements.firstOrNull {
                    it.elementType == HomeElementType.BANNER && !it.imageUrl.isNullOrBlank()
                }
            }
            val heroImageUrl = heroBannerElement?.imageUrl?.takeIf { it.isNotBlank() }
                ?: appSettings.splashImageUrl?.takeIf { it.isNotBlank() }
            val heroBannerClickable = heroBannerElement != null &&
                (!heroBannerElement.linkTarget.isNullOrBlank() || !heroBannerElement.linkUrl.isNullOrBlank())
            val heroTitle = heroBannerElement?.localizedTitle(isArabic)?.takeIf { it.isNotBlank() }
                ?: appSettings.introText.ifBlank { stringResource(R.string.home_greeting) }
            val heroSubtitle = heroBannerElement?.localizedBody(isArabic)?.takeIf { it.isNotBlank() }

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = RihlaSpacing.lg)
                    .height(176.dp)
                    .clip(MaterialTheme.shapes.large)
                    .then(
                        if (heroBannerClickable) {
                            Modifier.clickable {
                                val el = heroBannerElement ?: return@clickable
                                when {
                                    !el.linkTarget.isNullOrBlank() -> onOpenSection(el.linkTarget)
                                    !el.linkUrl.isNullOrBlank() -> onOpenExternalUrl(el.linkUrl)
                                }
                            }
                        } else {
                            Modifier
                        },
                    )
                    .testTag("home_hero_banner"),
            ) {
                if (!heroImageUrl.isNullOrBlank()) {
                    SubcomposeAsyncImage(
                        model = heroImageUrl,
                        contentDescription = heroTitle,
                        modifier = Modifier.fillMaxSize(),
                        contentScale = ContentScale.Crop,
                        loading = {
                            Image(
                                painter = painterResource(id = R.drawable.img_home_hero),
                                contentDescription = null,
                                modifier = Modifier.fillMaxSize(),
                                contentScale = ContentScale.Crop,
                            )
                        },
                        error = {
                            Image(
                                painter = painterResource(id = R.drawable.img_home_hero),
                                contentDescription = null,
                                modifier = Modifier.fillMaxSize(),
                                contentScale = ContentScale.Crop,
                            )
                        },
                    )
                } else {
                    Image(
                        painter = painterResource(id = R.drawable.img_home_hero),
                        contentDescription = null,
                        modifier = Modifier.fillMaxSize(),
                        contentScale = ContentScale.Crop,
                    )
                }
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(
                            Brush.verticalGradient(
                                colors = listOf(
                                    semantic.heroScrimTop,
                                    semantic.heroScrimBottom,
                                ),
                            ),
                        ),
                )
                Column(
                    modifier = Modifier
                        .align(Alignment.BottomStart)
                        .padding(start = 18.dp, end = 18.dp, bottom = 28.dp),
                    verticalArrangement = Arrangement.spacedBy(4.dp),
                ) {
                    if (sessionState is SessionState.Authenticated) {
                        Text(
                            text = if (isArabic) "مرحبًا، ${sessionState.user.fullName}" else "Welcome, ${sessionState.user.fullName}",
                            style = MaterialTheme.typography.labelLarge,
                            color = semantic.heroText.copy(alpha = 0.92f),
                        )
                    }
                    Text(
                        text = heroTitle,
                        style = MaterialTheme.typography.headlineSmall,
                        color = semantic.heroText,
                        fontWeight = FontWeight.Bold,
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis,
                    )
                    if (!heroSubtitle.isNullOrBlank()) {
                        Text(
                            text = heroSubtitle,
                            style = MaterialTheme.typography.bodySmall,
                            color = semantic.heroText.copy(alpha = 0.90f),
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                    Surface(
                        shape = RoundedCornerShape(50),
                        color = semantic.heroText.copy(alpha = 0.20f),
                        border = BorderStroke(1.dp, semantic.heroText.copy(alpha = 0.28f)),
                    ) {
                        Text(
                            text = if (backendStatus == BackendConfigStatus.CONFIGURED) {
                                stringResource(R.string.server_status_chip_connected)
                            } else {
                                stringResource(R.string.server_status_chip_pending)
                            },
                            style = MaterialTheme.typography.labelSmall,
                            fontWeight = FontWeight.SemiBold,
                            color = semantic.heroText,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                        )
                    }
                }
            }

            // Overlapping prominent Search Card
            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = RihlaSpacing.lg)
                    .offset(y = (-18).dp),
                shape = MaterialTheme.shapes.extraLarge,
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                elevation = CardDefaults.cardElevation(defaultElevation = RihlaElevation.raised),
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
            ) {
                Column(
                    modifier = Modifier.padding(18.dp),
                    verticalArrangement = Arrangement.spacedBy(RihlaSpacing.md),
                ) {
                    Text(
                        text = stringResource(R.string.home_search_card_title),
                        style = MaterialTheme.typography.titleLarge,
                        color = MaterialTheme.colorScheme.onSurface,
                    )

                    InlineErrorBanner(message = bookingState.searchValidationError)
                    if (bookingState.citiesError != null && bookingState.cities.isEmpty()) {
                        InlineErrorBanner(message = bookingState.citiesError)
                        OutlinedButton(
                            onClick = onReloadCities,
                            modifier = Modifier
                                .fillMaxWidth()
                                .minimumInteractiveComponentSize()
                                .testTag("home_retry_cities_button"),
                        ) {
                            Text(if (isArabic) "إعادة تحميل المدن" else "Reload Cities")
                        }
                    }

                    // Origin + Animated Swap + Destination
                    Box(modifier = Modifier.fillMaxWidth()) {
                        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            CitySelectorRow(
                                label = stringResource(R.string.field_origin_city),
                                selectedCity = bookingState.searchQuery.originCity?.name,
                                placeholder = if (bookingState.isLoadingCities && bookingState.cities.isEmpty()) {
                                    stringResource(R.string.loading)
                                } else {
                                    stringResource(R.string.select_city_placeholder)
                                },
                                icon = Icons.Filled.TripOrigin,
                                onClick = {
                                    if (bookingState.cities.isEmpty() && !bookingState.isLoadingCities) {
                                        onReloadCities()
                                    }
                                    pickingOrigin = true
                                },
                                testTag = "origin_city_button",
                            )
                            CitySelectorRow(
                                label = stringResource(R.string.field_destination_city),
                                selectedCity = bookingState.searchQuery.destinationCity?.name,
                                placeholder = if (bookingState.isLoadingCities && bookingState.cities.isEmpty()) {
                                    stringResource(R.string.loading)
                                } else {
                                    stringResource(R.string.select_city_placeholder)
                                },
                                icon = Icons.Filled.LocationOn,
                                onClick = {
                                    if (bookingState.cities.isEmpty() && !bookingState.isLoadingCities) {
                                        onReloadCities()
                                    }
                                    pickingOrigin = false
                                },
                                testTag = "destination_city_button",
                            )
                        }
                        FilledTonalIconButton(
                            onClick = {
                                swapTurns += 1
                                onSwapCities()
                            },
                            modifier = Modifier
                                .align(Alignment.CenterEnd)
                                .padding(end = 10.dp)
                                .size(48.dp)
                                .testTag("swap_cities_button"),
                        ) {
                            Icon(
                                imageVector = Icons.Filled.SwapVert,
                                contentDescription = stringResource(R.string.cd_swap_cities),
                                modifier = Modifier.rotate(swapRotation),
                            )
                        }
                    }

                    // Date & Passenger Count
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        Surface(
                            modifier = Modifier
                                .weight(1f)
                                .minimumInteractiveComponentSize()
                                .clip(RoundedCornerShape(14.dp))
                                .clickable { showDatePicker = true }
                                .testTag("travel_date_button"),
                            shape = RoundedCornerShape(14.dp),
                            color = MaterialTheme.colorScheme.surfaceVariant,
                            border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline),
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 12.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Icon(
                                    Icons.Filled.CalendarMonth,
                                    contentDescription = null,
                                    tint = MaterialTheme.colorScheme.secondary,
                                )
                                Column {
                                    Text(
                                        text = stringResource(R.string.field_travel_date),
                                        style = MaterialTheme.typography.labelSmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    )
                                    Text(
                                        text = bookingState.searchQuery.travelDate,
                                        style = MaterialTheme.typography.bodyMedium,
                                        color = MaterialTheme.colorScheme.onSurface,
                                        fontWeight = FontWeight.Bold,
                                    )
                                }
                            }
                        }

                        Surface(
                            modifier = Modifier.weight(1f),
                            shape = RoundedCornerShape(14.dp),
                            color = MaterialTheme.colorScheme.surfaceVariant,
                            border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline),
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 8.dp, vertical = 6.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween,
                            ) {
                                IconButton(
                                    onClick = { onSetPassengersCount(bookingState.searchQuery.passengersCount - 1) },
                                    modifier = Modifier
                                        .minimumInteractiveComponentSize()
                                        .testTag("passengers_minus_button"),
                                ) {
                                    Icon(Icons.Filled.Remove, contentDescription = if (isArabic) "تقليل الركاب" else "Decrease")
                                }
                                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                    Text(
                                        text = stringResource(R.string.field_passengers_count),
                                        style = MaterialTheme.typography.labelSmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    )
                                    Text(
                                        text = "${bookingState.searchQuery.passengersCount}",
                                        style = MaterialTheme.typography.titleMedium,
                                        color = MaterialTheme.colorScheme.onSurface,
                                        fontWeight = FontWeight.Bold,
                                    )
                                }
                                IconButton(
                                    onClick = { onSetPassengersCount(bookingState.searchQuery.passengersCount + 1) },
                                    modifier = Modifier
                                        .minimumInteractiveComponentSize()
                                        .testTag("passengers_plus_button"),
                                ) {
                                    Icon(Icons.Filled.Add, contentDescription = if (isArabic) "زيادة الركاب" else "Increase")
                                }
                            }
                        }
                    }

                    RihlaPrimaryButton(
                        text = stringResource(R.string.action_search_trips),
                        onClick = onSearchTrips,
                        testTag = "search_trips_button",
                    )
                }
            }

            // Dynamic elements published from the Visual App Builder (display-only; core search/booking stays native)
            DynamicVisualLayoutSection(
                layout = visualLayout,
                isArabic = isArabic,
                liveTrips = bookingState.upcomingTrips,
                isLoadingTrips = bookingState.isLoadingUpcomingTrips,
                tripsError = bookingState.upcomingTripsError,
                liveDestinations = bookingState.cities,
                isLoadingDestinations = bookingState.isLoadingCities,
                destinationsError = bookingState.citiesError,
                onSelectTrip = onSelectUpcomingTrip,
                onSelectDestination = onSelectDestination,
                onAction = { action, actionUrl ->
                    when (action) {
                        "external_url" -> actionUrl?.takeIf { it.startsWith("https://") }?.let(onOpenExternalUrl)
                        "none" -> Unit
                        else -> onOpenSection(action)
                    }
                },
            )

            // Dynamic home sections quick chips (Section 12.3 & 24.2)
            val homeVisibleSections = remember(appSections) {
                AppSectionVisibilityHelper.visibleHomeSections(appSections)
            }
            if (homeVisibleSections.isNotEmpty()) {
                LazyRow(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = RihlaSpacing.lg),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    items(homeVisibleSections, key = { it.id }) { section ->
                        val needsAuthPrompt = section.requiresLogin && sessionState !is SessionState.Authenticated
                        val sectionIcon = when (AppSectionVisibilityHelper.canonicalKey(section.sectionKey)) {
                            "home", "trips" -> Icons.Filled.DirectionsBus
                            "bookings" -> Icons.Filled.ConfirmationNumber
                            "tickets" -> Icons.Filled.QrCode2
                            "saved_passengers" -> Icons.Filled.People
                            "profile" -> Icons.Filled.Person
                            "support" -> Icons.Filled.SupportAgent
                            "about" -> Icons.Filled.Info
                            else -> Icons.Filled.Link
                        }
                        ElevatedAssistChip(
                            onClick = { onOpenSection(section.sectionKey) },
                            leadingIcon = {
                                when {
                                    needsAuthPrompt -> Icon(
                                        imageVector = Icons.Filled.Lock,
                                        contentDescription = if (isArabic) "يتطلب تسجيل الدخول" else "Requires sign-in",
                                        modifier = Modifier.size(16.dp),
                                    )
                                    !section.imageUrl.isNullOrBlank() -> AsyncImage(
                                        model = section.imageUrl,
                                        contentDescription = null,
                                        contentScale = ContentScale.Crop,
                                        modifier = Modifier
                                            .size(18.dp)
                                            .clip(CircleShape),
                                    )
                                    else -> Icon(
                                        imageVector = sectionIcon,
                                        contentDescription = null,
                                        modifier = Modifier.size(16.dp),
                                    )
                                }
                            },
                            label = { Text(section.localizedTitle(isArabic)) },
                            modifier = Modifier
                                .minimumInteractiveComponentSize()
                                .testTag("home_section_chip_${section.sectionKey}"),
                        )
                    }
                }
                Spacer(Modifier.height(RihlaSpacing.sm))
            }

            // Dynamic CMS Banners, Notices & Quick Links (Section 12)
            val remainingElements = remember(visibleElements, heroBannerElement) {
                if (heroBannerElement == null) visibleElements
                else visibleElements.filterNot { it.id == heroBannerElement.id }
            }
            if (remainingElements.isNotEmpty()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = RihlaSpacing.lg),
                    verticalArrangement = Arrangement.spacedBy(RihlaSpacing.sm),
                ) {
                    remainingElements.forEach { el ->
                        DynamicHomeElementCard(
                            element = el,
                            isArabic = isArabic,
                            onClick = {
                                when {
                                    !el.linkTarget.isNullOrBlank() -> onOpenSection(el.linkTarget)
                                    !el.linkUrl.isNullOrBlank() -> onOpenExternalUrl(el.linkUrl)
                                }
                            },
                        )
                    }
                }
                Spacer(Modifier.height(RihlaSpacing.md))
            }

            // Upcoming Bookings quick section ONLY when signed in and real bookings exist
            if (sessionState is SessionState.Authenticated && upcomingBookings.isNotEmpty()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = RihlaSpacing.lg),
                    verticalArrangement = Arrangement.spacedBy(RihlaSpacing.sm),
                ) {
                    Text(
                        text = if (isArabic) "حجوزاتك القادمة" else "Your Upcoming Bookings",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                        color = MaterialTheme.colorScheme.onBackground,
                    )
                    LazyRow(
                        horizontalArrangement = Arrangement.spacedBy(RihlaSpacing.md),
                    ) {
                        items(upcomingBookings.take(5), key = { it.id }) { booking ->
                            UpcomingBookingHighlightCard(
                                booking = booking,
                                isArabic = isArabic,
                                onClick = { onOpenBookingDetail(booking.id) },
                            )
                        }
                    }
                    Spacer(Modifier.height(RihlaSpacing.sm))
                }
            }

            // Upcoming server trips section with loading / error / empty handling
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = RihlaSpacing.lg, vertical = 4.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                when {
                    bookingState.isLoadingUpcomingTrips && bookingState.upcomingTrips.isEmpty() -> {
                        LoadingSkeletonList(count = 2)
                    }
                    bookingState.upcomingTripsError != null && bookingState.upcomingTrips.isEmpty() -> {
                        NetworkErrorState(
                            message = bookingState.upcomingTripsError,
                            onRetry = onReloadUpcomingTrips,
                        )
                    }
                    bookingState.upcomingTrips.isNotEmpty() -> {
                        RihlaAvailableTripsHeader(
                            count = bookingState.upcomingTrips.size,
                            isArabic = isArabic,
                            titleColor = MaterialTheme.colorScheme.onBackground,
                        )
                        bookingState.upcomingTrips.take(10).forEach { trip ->
                            RihlaTripShowcaseCard(
                                trip = trip,
                                isArabic = isArabic,
                                onBookClick = { onSelectUpcomingTrip(trip) },
                                cardTestTag = "home_upcoming_trip_${trip.id}",
                                actionTestTag = "home_upcoming_trip_book_${trip.id}",
                            )
                        }
                    }
                    else -> {
                        EmptyStateCard(
                            title = if (isArabic) "لا توجد رحلات قادمة حاليًا" else "No upcoming trips available",
                            subtitle = if (isArabic) {
                                "اضغط تحديث لإعادة جلب أحدث الرحلات من الخادم أو ابحث بالمسار والتاريخ."
                            } else {
                                "Tap refresh to reload upcoming trips or search by route and date."
                            },
                            actionLabel = if (isArabic) "تحديث الرحلات" else "Refresh Trips",
                            onAction = onReloadUpcomingTrips,
                        )
                    }
                }
            }
            Spacer(Modifier.height(RihlaSpacing.md))

            // Honest Backend Connectivity Status Banner below search card
            Box(modifier = Modifier.padding(horizontal = RihlaSpacing.lg)) {
                BackendStatusNoticeBanner(status = backendStatus)
            }

            Spacer(modifier = Modifier.height(RihlaSpacing.xxl))
        }
    }

    // City Picker Bottom Sheet with selected city highlight & empty-query state
    if (pickingOrigin != null) {
        val isOrigin = pickingOrigin == true
        val selectedCityId = if (isOrigin) {
            bookingState.searchQuery.originCity?.id
        } else {
            bookingState.searchQuery.destinationCity?.id
        }
        var filterQuery by remember { mutableStateOf("") }
        val filteredCities = remember(bookingState.cities, filterQuery) {
            if (filterQuery.isBlank()) bookingState.cities
            else bookingState.cities.filter { it.name.contains(filterQuery, ignoreCase = true) }
        }

        ModalBottomSheet(
            onDismissRequest = { pickingOrigin = null },
            containerColor = MaterialTheme.colorScheme.surface,
            contentColor = MaterialTheme.colorScheme.onSurface,
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = RihlaSpacing.xl, vertical = RihlaSpacing.sm),
                verticalArrangement = Arrangement.spacedBy(RihlaSpacing.md),
            ) {
                Text(
                    text = if (isOrigin) stringResource(R.string.field_origin_city) else stringResource(R.string.field_destination_city),
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Bold,
                )
                OutlinedTextField(
                    value = filterQuery,
                    onValueChange = { filterQuery = it },
                    leadingIcon = { Icon(Icons.Filled.Search, contentDescription = null) },
                    placeholder = { Text(if (isArabic) "ابحث باسم المدينة..." else "Search city...") },
                    singleLine = true,
                    shape = MaterialTheme.shapes.small,
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("city_search_input"),
                )
                when {
                    bookingState.isLoadingCities && bookingState.cities.isEmpty() -> {
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(vertical = 24.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.spacedBy(12.dp),
                        ) {
                            CircularProgressIndicator()
                            Text(
                                text = stringResource(R.string.loading),
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                    bookingState.cities.isEmpty() -> {
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(vertical = 20.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            Text(
                                text = bookingState.citiesError ?: stringResource(R.string.no_cities_loaded),
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                            OutlinedButton(onClick = onReloadCities) {
                                Text(stringResource(R.string.retry))
                            }
                        }
                    }
                    filteredCities.isEmpty() -> {
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(vertical = 28.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Filled.SearchOff,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.size(32.dp),
                            )
                            Text(
                                text = if (isArabic) "لا توجد مدن مطابقة لبحثك" else "No matching cities found",
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                    else -> {
                        LazyColumn(
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(300.dp),
                        ) {
                            items(filteredCities, key = { it.id }) { city ->
                                val isSelected = city.id == selectedCityId
                                Surface(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .minimumInteractiveComponentSize()
                                        .clip(MaterialTheme.shapes.small)
                                        .clickable {
                                            if (isOrigin) onSelectOrigin(city) else onSelectDestination(city)
                                            pickingOrigin = null
                                        }
                                        .testTag("city_option_${city.id}"),
                                    color = if (isSelected) {
                                        MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.55f)
                                    } else {
                                        MaterialTheme.colorScheme.surface
                                    },
                                ) {
                                    Row(
                                        modifier = Modifier.padding(vertical = 12.dp, horizontal = 10.dp),
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Icon(
                                            imageVector = Icons.Filled.LocationOn,
                                            contentDescription = null,
                                            tint = MaterialTheme.colorScheme.primary,
                                        )
                                        Spacer(Modifier.width(12.dp))
                                        Text(
                                            text = city.name,
                                            style = MaterialTheme.typography.bodyLarge,
                                            fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Normal,
                                            modifier = Modifier.weight(1f),
                                        )
                                        if (isSelected) {
                                            Icon(
                                                imageVector = Icons.Filled.CheckCircle,
                                                contentDescription = if (isArabic) "مختارة" else "Selected",
                                                tint = MaterialTheme.colorScheme.primary,
                                                modifier = Modifier.size(20.dp),
                                            )
                                        }
                                    }
                                }
                                HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
                            }
                        }
                    }
                }
                Spacer(Modifier.height(RihlaSpacing.lg))
            }
        }
    }

    // M3 Travel Date Picker
    if (showDatePicker) {
        val datePickerState = rememberDatePickerState()
        DatePickerDialog(
            onDismissRequest = { showDatePicker = false },
            confirmButton = {
                TextButton(
                    onClick = {
                        datePickerState.selectedDateMillis?.let { millis ->
                            val formatted = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date(millis))
                            onSelectDate(formatted)
                        }
                        showDatePicker = false
                    },
                ) {
                    Text(stringResource(R.string.confirm))
                }
            },
            dismissButton = {
                TextButton(onClick = { showDatePicker = false }) {
                    Text(stringResource(R.string.cancel))
                }
            },
        ) {
            DatePicker(state = datePickerState)
        }
    }
}

@Composable
private fun UpcomingBookingHighlightCard(
    booking: BookingRecord,
    isArabic: Boolean,
    onClick: () -> Unit,
) {
    Card(
        modifier = Modifier
            .width(260.dp)
            .clickable(onClick = onClick)
            .testTag("home_upcoming_booking_${booking.id}"),
        shape = MaterialTheme.shapes.large,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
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
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Icon(
                        imageVector = Icons.Filled.ConfirmationNumber,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.size(16.dp),
                    )
                    Text(
                        text = "#${booking.bookingNumber}",
                        style = MaterialTheme.typography.labelLarge,
                        fontWeight = FontWeight.Bold,
                    )
                }
                BookingStatusChip(
                    status = booking.status,
                    label = booking.statusLabel,
                    isArabic = isArabic,
                )
            }
            Text(
                text = booking.routeSummary,
                style = MaterialTheme.typography.bodyMedium,
                fontWeight = FontWeight.SemiBold,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            Text(
                text = if (isArabic) {
                    "${booking.travelDate} • ${booking.departureTime}"
                } else {
                    "${booking.travelDate} • ${booking.departureTime}"
                },
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}

@Composable
private fun CitySelectorRow(
    label: String,
    selectedCity: String?,
    placeholder: String,
    icon: ImageVector,
    onClick: () -> Unit,
    testTag: String,
) {
    Surface(
        modifier = Modifier
            .fillMaxWidth()
            .minimumInteractiveComponentSize()
            .clip(RoundedCornerShape(14.dp))
            .clickable(onClick = onClick)
            .testTag(testTag),
        shape = RoundedCornerShape(14.dp),
        color = MaterialTheme.colorScheme.surfaceVariant,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline),
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Box(
                modifier = Modifier
                    .size(34.dp)
                    .clip(CircleShape)
                    .background(MaterialTheme.colorScheme.primaryContainer),
                contentAlignment = Alignment.Center,
            ) {
                Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.secondary, modifier = Modifier.size(18.dp))
            }
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = label,
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                Text(
                    text = selectedCity ?: placeholder,
                    style = MaterialTheme.typography.bodyLarge,
                    color = if (selectedCity != null) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurfaceVariant,
                    fontWeight = if (selectedCity != null) FontWeight.Bold else FontWeight.Normal,
                )
            }
        }
    }
}

@Composable
private fun DynamicHomeElementCard(
    element: HomeBannerElement,
    isArabic: Boolean,
    onClick: () -> Unit,
) {
    val clickable = !element.linkTarget.isNullOrBlank() || !element.linkUrl.isNullOrBlank()
    val title = element.localizedTitle(isArabic)
    val body = element.localizedBody(isArabic)
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .then(
                if (clickable) {
                    Modifier
                        .minimumInteractiveComponentSize()
                        .clickable(onClick = onClick)
                } else Modifier,
            )
            .testTag("home_dynamic_element_${element.id}"),
        shape = MaterialTheme.shapes.large,
        colors = CardDefaults.cardColors(
            containerColor = when (element.elementType) {
                HomeElementType.TEXT -> MaterialTheme.colorScheme.secondaryContainer.copy(alpha = 0.42f)
                HomeElementType.QUICK_LINK -> MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.6f)
                HomeElementType.BANNER -> MaterialTheme.colorScheme.surface
            },
        ),
        border = BorderStroke(
            1.dp,
            if (element.elementType == HomeElementType.QUICK_LINK && clickable) {
                MaterialTheme.colorScheme.primary.copy(alpha = 0.30f)
            } else {
                MaterialTheme.colorScheme.outlineVariant
            },
        ),
    ) {
        when (element.elementType) {
            HomeElementType.QUICK_LINK -> {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 14.dp, vertical = 12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    if (!element.imageUrl.isNullOrBlank()) {
                        AsyncImage(
                            model = element.imageUrl,
                            contentDescription = title,
                            contentScale = ContentScale.Crop,
                            modifier = Modifier
                                .size(40.dp)
                                .clip(RoundedCornerShape(10.dp)),
                        )
                    } else {
                        Box(
                            modifier = Modifier
                                .size(40.dp)
                                .clip(RoundedCornerShape(10.dp))
                                .background(MaterialTheme.colorScheme.primaryContainer),
                            contentAlignment = Alignment.Center,
                        ) {
                            Icon(
                                imageVector = Icons.Filled.Link,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.primary,
                                modifier = Modifier.size(20.dp),
                            )
                        }
                    }
                    Column(
                        modifier = Modifier.weight(1f),
                        verticalArrangement = Arrangement.spacedBy(2.dp),
                    ) {
                        if (title.isNotBlank()) {
                            Text(
                                text = title,
                                style = MaterialTheme.typography.titleSmall,
                                fontWeight = FontWeight.Bold,
                                color = MaterialTheme.colorScheme.onSurface,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                            )
                        }
                        if (body.isNotBlank()) {
                            Text(
                                text = body,
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                maxLines = 2,
                                overflow = TextOverflow.Ellipsis,
                            )
                        }
                    }
                    if (clickable) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                            contentDescription = if (isArabic) "فتح الرابط" else "Open link",
                            tint = MaterialTheme.colorScheme.primary,
                        )
                    }
                }
            }
            HomeElementType.BANNER, HomeElementType.TEXT -> {
                Column(modifier = Modifier.fillMaxWidth()) {
                    if (!element.imageUrl.isNullOrBlank() && element.elementType == HomeElementType.BANNER) {
                        SubcomposeAsyncImage(
                            model = element.imageUrl,
                            contentDescription = title,
                            contentScale = ContentScale.Crop,
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(132.dp),
                            loading = {
                                Box(
                                    modifier = Modifier
                                        .fillMaxSize()
                                        .background(
                                            Brush.linearGradient(
                                                colors = listOf(
                                                    MaterialTheme.colorScheme.primaryContainer,
                                                    MaterialTheme.colorScheme.surfaceVariant,
                                                ),
                                            ),
                                        ),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    CircularProgressIndicator(
                                        modifier = Modifier.size(22.dp),
                                        strokeWidth = 2.dp,
                                    )
                                }
                            },
                            error = {
                                Box(
                                    modifier = Modifier
                                        .fillMaxSize()
                                        .background(
                                            Brush.linearGradient(
                                                colors = listOf(
                                                    MaterialTheme.colorScheme.primary.copy(alpha = 0.16f),
                                                    MaterialTheme.colorScheme.secondary.copy(alpha = 0.14f),
                                                ),
                                            ),
                                        ),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    Icon(
                                        imageVector = Icons.Filled.DirectionsBus,
                                        contentDescription = title,
                                        tint = MaterialTheme.colorScheme.primary.copy(alpha = 0.7f),
                                        modifier = Modifier.size(40.dp),
                                    )
                                }
                            },
                        )
                    }
                    if (title.isNotBlank() || body.isNotBlank()) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(14.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            Column(
                                modifier = Modifier.weight(1f),
                                verticalArrangement = Arrangement.spacedBy(4.dp),
                            ) {
                                if (title.isNotBlank()) {
                                    Text(
                                        text = title,
                                        style = MaterialTheme.typography.titleSmall,
                                        fontWeight = FontWeight.Bold,
                                        color = MaterialTheme.colorScheme.onSurface,
                                    )
                                }
                                if (body.isNotBlank()) {
                                    Text(
                                        text = body,
                                        style = MaterialTheme.typography.bodySmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    )
                                }
                            }
                            if (clickable) {
                                Icon(
                                    imageVector = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                                    contentDescription = if (isArabic) "فتح" else "Open",
                                    tint = MaterialTheme.colorScheme.primary,
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
