package com.example.ui.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Campaign
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.LocalOffer
import androidx.compose.material.icons.filled.LocationCity
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.example.domain.model.CityOption
import com.example.domain.model.TripSummary
import com.example.domain.model.VisualLayoutElement
import com.example.domain.model.VisualLayoutScreen
import com.example.ui.theme.RihlaSpacing

private fun parseSafeHexColor(hex: String, fallback: Color): Color {
    val cleaned = hex.trim().removePrefix("#")
    if (cleaned.length != 6) return fallback
    return runCatching {
        Color(cleaned.toLong(16) or 0xFF000000L)
    }.getOrDefault(fallback)
}

@Composable
fun DynamicVisualLayoutSection(
    layout: VisualLayoutScreen?,
    isArabic: Boolean,
    onAction: (action: String, actionUrl: String?) -> Unit,
    modifier: Modifier = Modifier,
    liveTrips: List<TripSummary> = emptyList(),
    isLoadingTrips: Boolean = false,
    tripsError: String? = null,
    liveDestinations: List<CityOption> = emptyList(),
    isLoadingDestinations: Boolean = false,
    destinationsError: String? = null,
    onSelectTrip: (TripSummary) -> Unit = {},
    onSelectDestination: (CityOption) -> Unit = {},
) {
    val elements = layout?.visibleElements().orEmpty()
    if (elements.isEmpty()) return

    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = RihlaSpacing.lg)
            .testTag("dynamic_visual_layout_${layout?.screenKey ?: "unknown"}"),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        elements.forEach { element ->
            DynamicVisualElementCard(
                element = element,
                isArabic = isArabic,
                onAction = onAction,
                liveTrips = liveTrips,
                isLoadingTrips = isLoadingTrips,
                tripsError = tripsError,
                liveDestinations = liveDestinations,
                isLoadingDestinations = isLoadingDestinations,
                destinationsError = destinationsError,
                onSelectTrip = onSelectTrip,
                onSelectDestination = onSelectDestination,
            )
        }
    }
}

@Composable
private fun DynamicVisualElementCard(
    element: VisualLayoutElement,
    isArabic: Boolean,
    onAction: (action: String, actionUrl: String?) -> Unit,
    liveTrips: List<TripSummary>,
    isLoadingTrips: Boolean,
    tripsError: String?,
    liveDestinations: List<CityOption>,
    isLoadingDestinations: Boolean,
    destinationsError: String?,
    onSelectTrip: (TripSummary) -> Unit,
    onSelectDestination: (CityOption) -> Unit,
) {
    val p = element.props
    val bgColor = parseSafeHexColor(p.bgColorHex, MaterialTheme.colorScheme.surface)
    val textColor = parseSafeHexColor(p.textColorHex, MaterialTheme.colorScheme.onSurface)
    val borderColor = parseSafeHexColor(p.borderColorHex, MaterialTheme.colorScheme.outlineVariant)
    val title = p.localizedTitle(isArabic)
    val body = p.localizedBody(isArabic)
    val textAlign = when (p.align.lowercase()) {
        "center" -> TextAlign.Center
        "end" -> TextAlign.End
        else -> TextAlign.Start
    }
    val fontWeight = when (p.fontWeight.lowercase()) {
        "bold" -> FontWeight.Bold
        "semibold" -> FontWeight.SemiBold
        "medium" -> FontWeight.Medium
        else -> FontWeight.Normal
    }
    val shape = RoundedCornerShape(p.cornerRadiusDp.dp)
    val clickable = p.action != "none"

    when (element.type.lowercase()) {
        "divider" -> {
            HorizontalDivider(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 4.dp),
                color = bgColor,
            )
        }

        "button" -> {
            val btnShape = when (p.buttonShape.lowercase()) {
                "pill" -> RoundedCornerShape(999.dp)
                "square" -> RoundedCornerShape(4.dp)
                else -> shape
            }
            if (p.buttonShape.equals("outline", ignoreCase = true)) {
                OutlinedButton(
                    onClick = { onAction(p.action, p.actionUrl) },
                    shape = btnShape,
                    border = BorderStroke(1.5.dp, bgColor),
                    modifier = Modifier
                        .fillMaxWidth(p.widthPercent / 100f)
                        .heightIn(min = 48.dp)
                        .testTag("vb_button_${element.id}"),
                ) {
                    Text(
                        text = title.ifBlank { if (isArabic) "متابعة" else "Continue" },
                        color = textColor,
                        fontSize = p.fontSize.sp,
                        fontWeight = fontWeight,
                    )
                }
            } else {
                Button(
                    onClick = { onAction(p.action, p.actionUrl) },
                    shape = btnShape,
                    colors = ButtonDefaults.buttonColors(containerColor = bgColor, contentColor = textColor),
                    modifier = Modifier
                        .fillMaxWidth(p.widthPercent / 100f)
                        .heightIn(min = 48.dp)
                        .testTag("vb_button_${element.id}"),
                ) {
                    Text(
                        text = title.ifBlank { if (isArabic) "متابعة" else "Continue" },
                        fontSize = p.fontSize.sp,
                        fontWeight = fontWeight,
                    )
                }
            }
        }

        else -> {
            val cardModifier = Modifier
                .fillMaxWidth(p.widthPercent / 100f)
                .then(if (p.heightDp > 0) Modifier.heightIn(min = p.heightDp.dp) else Modifier)
                .then(
                    if (clickable) {
                        Modifier
                            .heightIn(min = 48.dp)
                            .clickable { onAction(p.action, p.actionUrl) }
                    } else Modifier,
                )
                .testTag("vb_el_${element.id}")

            Surface(
                modifier = cardModifier,
                shape = shape,
                color = bgColor,
                border = if (p.borderWidthDp > 0) BorderStroke(p.borderWidthDp.dp, borderColor) else null,
            ) {
                Column(modifier = Modifier.padding(p.paddingDp.dp)) {
                    if (!p.imageUrl.isNullOrBlank()) {
                        val contentScale = when (p.imageFit.lowercase()) {
                            "contain" -> ContentScale.Fit
                            "fill" -> ContentScale.FillBounds
                            else -> ContentScale.Crop
                        }
                        AsyncImage(
                            model = p.imageUrl,
                            contentDescription = p.altText.ifBlank { title.ifBlank { null } },
                            contentScale = contentScale,
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(148.dp)
                                .clip(RoundedCornerShape(12.dp)),
                        )
                        if (title.isNotBlank() || body.isNotBlank()) {
                            Spacer(modifier = Modifier.height(8.dp))
                        }
                    }

                    if (title.isNotBlank()) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                        ) {
                            when (element.type.lowercase()) {
                                "announcement" -> Icon(Icons.Filled.Campaign, contentDescription = null, tint = textColor)
                                "info_box" -> Icon(Icons.Filled.Info, contentDescription = null, tint = textColor)
                                "offer_card" -> Icon(Icons.Filled.LocalOffer, contentDescription = null, tint = textColor)
                                "search_field" -> Icon(Icons.Filled.Search, contentDescription = null, tint = textColor)
                                "company_card", "trip_card" -> Icon(Icons.Filled.DirectionsBus, contentDescription = null, tint = textColor)
                                "destination_card" -> Icon(Icons.Filled.LocationCity, contentDescription = null, tint = textColor)
                            }
                            Text(
                                text = title,
                                color = textColor,
                                fontSize = p.fontSize.sp,
                                fontWeight = fontWeight,
                                textAlign = textAlign,
                                modifier = Modifier.weight(1f),
                            )
                        }
                    }

                    if (body.isNotBlank()) {
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(
                            text = body,
                            color = textColor.copy(alpha = 0.88f),
                            fontSize = (p.fontSize - 2).coerceAtLeast(11).sp,
                            textAlign = textAlign,
                            modifier = Modifier.fillMaxWidth(),
                        )
                    }

                    // Live read-only data bindings backed strictly by existing backend APIs (zero fake data).
                    when (p.dataSource.lowercase()) {
                        "upcoming_trips" -> {
                            Spacer(modifier = Modifier.height(8.dp))
                            LiveUpcomingTripsBlock(
                                trips = liveTrips,
                                isLoading = isLoadingTrips,
                                errorMessage = tripsError,
                                isArabic = isArabic,
                                accentTextColor = textColor,
                                onSelectTrip = onSelectTrip,
                            )
                        }
                        "destinations" -> {
                            Spacer(modifier = Modifier.height(8.dp))
                            LiveDestinationsBlock(
                                cities = liveDestinations,
                                isLoading = isLoadingDestinations,
                                errorMessage = destinationsError,
                                isArabic = isArabic,
                                accentTextColor = textColor,
                                onSelectDestination = onSelectDestination,
                            )
                        }
                        "companies" -> {
                            Spacer(modifier = Modifier.height(8.dp))
                            LiveCompaniesFromTripsBlock(
                                trips = liveTrips,
                                isLoading = isLoadingTrips,
                                errorMessage = tripsError,
                                isArabic = isArabic,
                                accentTextColor = textColor,
                            )
                        }
                        "offers" -> {
                            // No dedicated offers endpoint exists in the backend yet; render honest empty note only.
                            Spacer(modifier = Modifier.height(6.dp))
                            Text(
                                text = if (isArabic) "لا توجد عروض متاحة حاليًا." else "No offers available right now.",
                                style = MaterialTheme.typography.bodySmall,
                                color = textColor.copy(alpha = 0.72f),
                                modifier = Modifier.testTag("vb_offers_empty_${element.id}"),
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun LiveUpcomingTripsBlock(
    trips: List<TripSummary>,
    isLoading: Boolean,
    errorMessage: String?,
    isArabic: Boolean,
    accentTextColor: Color,
    onSelectTrip: (TripSummary) -> Unit,
) {
    when {
        isLoading && trips.isEmpty() -> {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                CircularProgressIndicator(modifier = Modifier.size(18.dp), strokeWidth = 2.dp, color = accentTextColor)
                Text(
                    text = if (isArabic) "جارٍ تحميل الرحلات..." else "Loading trips...",
                    style = MaterialTheme.typography.bodySmall,
                    color = accentTextColor.copy(alpha = 0.8f),
                )
            }
        }
        errorMessage != null && trips.isEmpty() -> {
            Text(
                text = errorMessage,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.error,
            )
        }
        trips.isEmpty() -> {
            Text(
                text = if (isArabic) "لا توجد رحلات قادمة حاليًا." else "No upcoming trips available.",
                style = MaterialTheme.typography.bodySmall,
                color = accentTextColor.copy(alpha = 0.72f),
            )
        }
        else -> {
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(trips.take(5), key = { it.id }) { trip ->
                    Surface(
                        shape = RoundedCornerShape(12.dp),
                        color = MaterialTheme.colorScheme.surfaceContainerHigh,
                        modifier = Modifier
                            .heightIn(min = 48.dp)
                            .clickable { onSelectTrip(trip) }
                            .testTag("vb_live_trip_${trip.id}"),
                    ) {
                        Column(modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp)) {
                            Text(
                                text = "${trip.originCityName} ← ${trip.destinationCityName}",
                                style = MaterialTheme.typography.labelLarge,
                                fontWeight = FontWeight.SemiBold,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                            )
                            Text(
                                text = "${trip.carrierName} · ${trip.priceAmount.toInt()} ${trip.currencyCode}",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun LiveDestinationsBlock(
    cities: List<CityOption>,
    isLoading: Boolean,
    errorMessage: String?,
    isArabic: Boolean,
    accentTextColor: Color,
    onSelectDestination: (CityOption) -> Unit,
) {
    when {
        isLoading && cities.isEmpty() -> {
            CircularProgressIndicator(modifier = Modifier.size(18.dp), strokeWidth = 2.dp, color = accentTextColor)
        }
        errorMessage != null && cities.isEmpty() -> {
            Text(
                text = errorMessage,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.error,
            )
        }
        cities.isEmpty() -> {
            Text(
                text = if (isArabic) "لا توجد وجهات متاحة حاليًا." else "No destinations available.",
                style = MaterialTheme.typography.bodySmall,
                color = accentTextColor.copy(alpha = 0.72f),
            )
        }
        else -> {
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(cities.take(8), key = { it.id }) { city ->
                    Surface(
                        shape = RoundedCornerShape(999.dp),
                        color = MaterialTheme.colorScheme.surfaceContainerHigh,
                        modifier = Modifier
                            .heightIn(min = 48.dp)
                            .clickable { onSelectDestination(city) }
                            .testTag("vb_live_city_${city.id}"),
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                        ) {
                            Icon(Icons.Filled.LocationCity, contentDescription = null, modifier = Modifier.size(16.dp))
                            Text(
                                text = city.name,
                                style = MaterialTheme.typography.labelLarge,
                                maxLines = 1,
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun LiveCompaniesFromTripsBlock(
    trips: List<TripSummary>,
    isLoading: Boolean,
    errorMessage: String?,
    isArabic: Boolean,
    accentTextColor: Color,
) {
    val carriers = remember(trips) {
        trips.mapNotNull { t ->
            val name = t.carrierName.trim()
            if (name.isBlank()) null else Triple(t.companyId ?: name, name, t.carrierLogoUrl)
        }.distinctBy { it.first }.take(8)
    }
    when {
        isLoading && carriers.isEmpty() -> {
            CircularProgressIndicator(modifier = Modifier.size(18.dp), strokeWidth = 2.dp, color = accentTextColor)
        }
        errorMessage != null && carriers.isEmpty() -> {
            Text(
                text = errorMessage,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.error,
            )
        }
        carriers.isEmpty() -> {
            Text(
                text = if (isArabic) "لا توجد شركات نقل معروضة حاليًا." else "No carriers available right now.",
                style = MaterialTheme.typography.bodySmall,
                color = accentTextColor.copy(alpha = 0.72f),
            )
        }
        else -> {
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(carriers, key = { it.first }) { (_, name, logoUrl) ->
                    Surface(
                        shape = RoundedCornerShape(12.dp),
                        color = MaterialTheme.colorScheme.surfaceContainerHigh,
                        modifier = Modifier.heightIn(min = 48.dp),
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            if (!logoUrl.isNullOrBlank()) {
                                AsyncImage(
                                    model = logoUrl,
                                    contentDescription = name,
                                    modifier = Modifier.size(22.dp).clip(RoundedCornerShape(6.dp)),
                                    contentScale = ContentScale.Crop,
                                )
                            } else {
                                Icon(Icons.Filled.DirectionsBus, contentDescription = null, modifier = Modifier.size(18.dp))
                            }
                            Text(text = name, style = MaterialTheme.typography.labelLarge, maxLines = 1)
                        }
                    }
                }
            }
        }
    }
}
