package com.example.ui.screens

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
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.Login
import androidx.compose.material.icons.filled.Cancel
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.DoneAll
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.NotificationsNone
import androidx.compose.material.icons.filled.Payments
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.HorizontalDivider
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
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.R
import com.example.domain.model.AppNotification
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.theme.RihlaSemanticColors
import com.example.ui.viewmodel.NotificationsUiState
import com.example.ui.viewmodel.SessionState
import java.text.SimpleDateFormat
import java.util.Locale

private enum class NotificationFilter {
    ALL,
    UNREAD,
}

private data class NotificationVisualStyle(
    val icon: ImageVector,
    val tint: Color,
    val badgeBg: Color,
    val categoryLabelAr: String,
    val categoryLabelEn: String,
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NotificationsScreen(
    state: NotificationsUiState,
    isArabic: Boolean,
    onLoad: () -> Unit,
    onMarkRead: (String) -> Unit,
    onBack: () -> Unit,
    sessionState: SessionState = SessionState.Guest,
    onMarkAllRead: () -> Unit = {},
    onOpenLogin: () -> Unit = {},
    onOpenBookingDetail: (String) -> Unit = {},
) {
    var openedNotification by remember { mutableStateOf<AppNotification?>(null) }
    var activeFilter by remember { mutableStateOf(NotificationFilter.ALL) }
    val semantic = LocalRihlaSemanticColors.current

    LaunchedEffect(sessionState) {
        if (sessionState is SessionState.Authenticated) {
            onLoad()
        }
    }

    val unreadCount = remember(state.items) { state.items.count { !it.isRead } }
    val displayedItems = remember(state.items, activeFilter) {
        if (activeFilter == NotificationFilter.UNREAD) {
            state.items.filter { !it.isRead }
        } else {
            state.items
        }
    }

    Scaffold(
        containerColor = semantic.seatCanvasBg,
        topBar = {
            TopAppBar(
                title = {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Text(
                            text = stringResource(R.string.notifications_title),
                            color = semantic.tripCardTextPrimary,
                            fontWeight = FontWeight.Bold,
                        )
                        if (unreadCount > 0) {
                            Surface(
                                shape = RoundedCornerShape(50),
                                color = semantic.tripCardGoldStart,
                            ) {
                                Text(
                                    text = "$unreadCount",
                                    color = Color(0xFF0E1526),
                                    fontSize = 11.5.sp,
                                    fontWeight = FontWeight.ExtraBold,
                                    modifier = Modifier.padding(horizontal = 8.dp, vertical = 2.dp),
                                )
                            }
                        }
                    }
                },
                navigationIcon = {
                    IconButton(
                        onClick = onBack,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("notifications_back_button"),
                    ) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                            contentDescription = stringResource(R.string.cd_back),
                            tint = semantic.tripCardTextPrimary,
                        )
                    }
                },
                actions = {
                    if (sessionState is SessionState.Authenticated && unreadCount > 0) {
                        IconButton(
                            onClick = onMarkAllRead,
                            modifier = Modifier
                                .minimumInteractiveComponentSize()
                                .testTag("notifications_mark_all_button"),
                        ) {
                            Icon(
                                imageVector = Icons.Filled.DoneAll,
                                contentDescription = stringResource(R.string.notifications_mark_all_read),
                                tint = semantic.tripCardCyanAccent,
                            )
                        }
                    }
                    if (sessionState is SessionState.Authenticated) {
                        IconButton(
                            onClick = onLoad,
                            modifier = Modifier
                                .minimumInteractiveComponentSize()
                                .testTag("notifications_refresh_button"),
                        ) {
                            Icon(
                                imageVector = Icons.Filled.Refresh,
                                contentDescription = stringResource(R.string.cd_refresh),
                                tint = semantic.tripCardTextPrimary,
                            )
                        }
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
                    .padding(horizontal = 16.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                when {
                    sessionState is SessionState.Guest -> {
                        GuestNotificationsCard(
                            isArabic = isArabic,
                            onOpenLogin = onOpenLogin,
                        )
                    }
                    state.isLoading -> {
                        LoadingSkeletonList(count = 4)
                    }
                    state.error != null && state.items.isEmpty() -> {
                        NetworkErrorState(
                            message = state.error,
                            onRetry = onLoad,
                        )
                    }
                    state.items.isEmpty() -> {
                        NotificationsEmptyCard(
                            title = stringResource(R.string.notifications_empty_title),
                            subtitle = stringResource(R.string.notifications_empty_subtitle),
                            actionLabel = stringResource(R.string.cd_refresh),
                            onAction = onLoad,
                        )
                    }
                    else -> {
                        // Summary Header Card
                        Surface(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(20.dp),
                            color = semantic.tripCardSurface,
                            border = BorderStroke(1.dp, semantic.tripCardBorder),
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 16.dp, vertical = 14.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween,
                            ) {
                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                                    modifier = Modifier.weight(1f),
                                ) {
                                    Box(
                                        modifier = Modifier
                                            .size(42.dp)
                                            .clip(CircleShape)
                                            .background(
                                                if (unreadCount > 0) {
                                                    semantic.tripCardElectricBlue.copy(alpha = 0.2f)
                                                } else {
                                                    semantic.tripCardSeatsGreen.copy(alpha = 0.16f)
                                                },
                                            ),
                                        contentAlignment = Alignment.Center,
                                    ) {
                                        Icon(
                                            imageVector = if (unreadCount > 0) Icons.Filled.Notifications else Icons.Filled.DoneAll,
                                            contentDescription = null,
                                            tint = if (unreadCount > 0) semantic.tripCardCyanAccent else semantic.tripCardSeatsGreen,
                                            modifier = Modifier.size(21.dp),
                                        )
                                    }
                                    Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                                        Text(
                                            text = when {
                                                unreadCount > 0 && isArabic -> "لديك $unreadCount إشعارات غير مقروءة"
                                                unreadCount > 0 -> "You have $unreadCount unread alerts"
                                                isArabic -> "جميع إشعاراتك مقروءة"
                                                else -> "All notifications read"
                                            },
                                            color = semantic.tripCardTextPrimary,
                                            fontSize = 14.5.sp,
                                            fontWeight = FontWeight.Bold,
                                        )
                                        Text(
                                            text = if (isArabic) {
                                                "إجمالي الإشعارات: ${state.items.size}"
                                            } else {
                                                "Total notifications: ${state.items.size}"
                                            },
                                            color = semantic.tripCardTextMuted,
                                            fontSize = 12.sp,
                                        )
                                    }
                                }
                                if (unreadCount > 0) {
                                    Surface(
                                        modifier = Modifier
                                            .minimumInteractiveComponentSize()
                                            .clip(RoundedCornerShape(50))
                                            .clickable(onClick = onMarkAllRead)
                                            .testTag("notifications_mark_all_pill"),
                                        shape = RoundedCornerShape(50),
                                        color = semantic.tripCardInnerSurface,
                                        border = BorderStroke(1.dp, semantic.tripCardCyanAccent.copy(alpha = 0.45f)),
                                    ) {
                                        Row(
                                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.spacedBy(5.dp),
                                        ) {
                                            Icon(
                                                imageVector = Icons.Filled.DoneAll,
                                                contentDescription = null,
                                                tint = semantic.tripCardCyanAccent,
                                                modifier = Modifier.size(15.dp),
                                            )
                                            Text(
                                                text = stringResource(R.string.notifications_mark_all_read),
                                                color = semantic.tripCardTextPrimary,
                                                fontSize = 11.5.sp,
                                                fontWeight = FontWeight.SemiBold,
                                            )
                                        }
                                    }
                                }
                            }
                        }

                        // Filter Chips
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            NotificationFilterChip(
                                label = "${stringResource(R.string.notifications_filter_all)} (${state.items.size})",
                                selected = activeFilter == NotificationFilter.ALL,
                                onClick = { activeFilter = NotificationFilter.ALL },
                                testTag = "notifications_filter_all",
                            )
                            NotificationFilterChip(
                                label = "${stringResource(R.string.notifications_filter_unread)} ($unreadCount)",
                                selected = activeFilter == NotificationFilter.UNREAD,
                                onClick = { activeFilter = NotificationFilter.UNREAD },
                                testTag = "notifications_filter_unread",
                            )
                        }

                        if (displayedItems.isEmpty()) {
                            NotificationsEmptyCard(
                                title = stringResource(R.string.notifications_unread_empty_title),
                                subtitle = stringResource(R.string.notifications_unread_empty_subtitle),
                                actionLabel = stringResource(R.string.notifications_filter_all),
                                onAction = { activeFilter = NotificationFilter.ALL },
                            )
                        } else {
                            LazyColumn(
                                verticalArrangement = Arrangement.spacedBy(10.dp),
                                contentPadding = PaddingValues(bottom = 24.dp),
                            ) {
                                items(displayedItems, key = { it.id.ifBlank { "${it.title}_${it.createdAt}" } }) { item ->
                                    NotificationCardItem(
                                        item = item,
                                        isArabic = isArabic,
                                        onClick = {
                                            if (!item.isRead) {
                                                onMarkRead(item.id)
                                            }
                                            openedNotification = item.copy(isRead = true)
                                        },
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    openedNotification?.let { item ->
        val style = remember(item, semantic) { resolveNotificationStyle(item, semantic) }
        val bookingIdTarget = item.referenceId?.takeIf {
            it.isNotBlank() && (
                item.referenceType.equals("booking", ignoreCase = true) ||
                    item.referenceType.equals("payment", ignoreCase = true) ||
                    item.referenceType.equals("ticket", ignoreCase = true)
                )
        }

        ModalBottomSheet(
            onDismissRequest = { openedNotification = null },
            containerColor = semantic.tripCardSurface,
            contentColor = semantic.tripCardTextPrimary,
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .navigationBarsPadding()
                    .padding(horizontal = 20.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    Box(
                        modifier = Modifier
                            .size(48.dp)
                            .clip(CircleShape)
                            .background(style.badgeBg),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = style.icon,
                            contentDescription = null,
                            tint = style.tint,
                            modifier = Modifier.size(24.dp),
                        )
                    }
                    Column(
                        modifier = Modifier.weight(1f),
                        verticalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        Surface(
                            shape = RoundedCornerShape(50),
                            color = style.badgeBg,
                        ) {
                            Text(
                                text = if (isArabic) style.categoryLabelAr else style.categoryLabelEn,
                                color = style.tint,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 3.dp),
                            )
                        }
                        Text(
                            text = item.title.ifBlank { if (isArabic) "إشعار" else "Notification" },
                            color = semantic.tripCardTextPrimary,
                            fontSize = 17.sp,
                            fontWeight = FontWeight.Bold,
                        )
                    }
                }

                HorizontalDivider(color = semantic.tripCardBorder)

                if (item.body.isNotBlank()) {
                    Surface(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(16.dp),
                        color = semantic.tripCardInnerSurface,
                        border = BorderStroke(1.dp, semantic.tripCardBorder),
                    ) {
                        Text(
                            text = item.body,
                            color = semantic.tripCardTextPrimary.copy(alpha = 0.88f),
                            fontSize = 14.5.sp,
                            lineHeight = 22.sp,
                            modifier = Modifier.padding(14.dp),
                        )
                    }
                }

                if (item.createdAt.isNotBlank()) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Schedule,
                            contentDescription = null,
                            tint = semantic.tripCardTextMuted,
                            modifier = Modifier.size(16.dp),
                        )
                        Text(
                            text = formatNotificationTimestamp(item.createdAt, isArabic),
                            color = semantic.tripCardTextMuted,
                            fontSize = 12.5.sp,
                        )
                    }
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    if (bookingIdTarget != null) {
                        Button(
                            onClick = {
                                openedNotification = null
                                onOpenBookingDetail(bookingIdTarget)
                            },
                            modifier = Modifier
                                .weight(1f)
                                .minimumInteractiveComponentSize()
                                .testTag("notification_open_booking_button"),
                            shape = RoundedCornerShape(14.dp),
                            colors = ButtonDefaults.buttonColors(
                                containerColor = semantic.tripCardElectricBlue,
                                contentColor = Color.White,
                            ),
                        ) {
                            Text(
                                text = if (isArabic) "عرض تفاصيل الحجز" else "View Booking",
                                fontWeight = FontWeight.Bold,
                            )
                        }
                    }
                    OutlinedButton(
                        onClick = { openedNotification = null },
                        modifier = Modifier
                            .weight(if (bookingIdTarget != null) 0.55f else 1f)
                            .minimumInteractiveComponentSize()
                            .testTag("notification_close_sheet_button"),
                        shape = RoundedCornerShape(14.dp),
                        border = BorderStroke(1.dp, semantic.tripCardBorder),
                        colors = ButtonDefaults.outlinedButtonColors(contentColor = semantic.tripCardTextPrimary),
                    ) {
                        Text(stringResource(R.string.close))
                    }
                }

                Spacer(Modifier.height(6.dp))
            }
        }
    }
}

@Composable
private fun NotificationCardItem(
    item: AppNotification,
    isArabic: Boolean,
    onClick: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val style = remember(item, semantic) { resolveNotificationStyle(item, semantic) }

    Surface(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(18.dp))
            .clickable(onClick = onClick)
            .testTag("notification_card_${item.id}"),
        shape = RoundedCornerShape(18.dp),
        color = if (item.isRead) semantic.tripCardSurface.copy(alpha = 0.85f) else semantic.tripCardSurface,
        border = BorderStroke(
            width = if (item.isRead) 1.dp else 1.25.dp,
            color = if (item.isRead) semantic.tripCardBorder else semantic.tripCardCyanAccent.copy(alpha = 0.55f),
        ),
    ) {
        Row(
            modifier = Modifier.padding(14.dp),
            verticalAlignment = Alignment.Top,
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Box(
                modifier = Modifier
                    .size(44.dp)
                    .clip(CircleShape)
                    .background(style.badgeBg),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = style.icon,
                    contentDescription = null,
                    tint = style.tint,
                    modifier = Modifier.size(21.dp),
                )
            }

            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(5.dp),
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Surface(
                        shape = RoundedCornerShape(50),
                        color = style.badgeBg,
                    ) {
                        Text(
                            text = if (isArabic) style.categoryLabelAr else style.categoryLabelEn,
                            color = style.tint,
                            fontSize = 10.5.sp,
                            fontWeight = FontWeight.Bold,
                            modifier = Modifier.padding(horizontal = 8.dp, vertical = 2.dp),
                        )
                    }

                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        if (!item.isRead) {
                            Box(
                                modifier = Modifier
                                    .size(8.dp)
                                    .clip(CircleShape)
                                    .background(semantic.tripCardGoldStart),
                            )
                            Text(
                                text = if (isArabic) "جديد" else "New",
                                color = semantic.tripCardGoldStart,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.ExtraBold,
                            )
                        }
                    }
                }

                Text(
                    text = item.title.ifBlank { if (isArabic) "إشعار" else "Notification" },
                    color = semantic.tripCardTextPrimary,
                    fontSize = 14.5.sp,
                    fontWeight = if (item.isRead) FontWeight.SemiBold else FontWeight.Bold,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis,
                )

                if (item.body.isNotBlank()) {
                    Text(
                        text = item.body,
                        color = semantic.tripCardTextMuted,
                        fontSize = 13.sp,
                        lineHeight = 19.sp,
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis,
                    )
                }

                if (item.createdAt.isNotBlank()) {
                    Text(
                        text = formatNotificationTimestamp(item.createdAt, isArabic),
                        color = semantic.tripCardTextMuted,
                        fontSize = 11.5.sp,
                    )
                }
            }
        }
    }
}

@Composable
private fun NotificationFilterChip(
    label: String,
    selected: Boolean,
    onClick: () -> Unit,
    testTag: String,
) {
    val semantic = LocalRihlaSemanticColors.current
    FilterChip(
        selected = selected,
        onClick = onClick,
        label = {
            Text(
                text = label,
                fontSize = 12.5.sp,
                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
            )
        },
        modifier = Modifier.testTag(testTag),
        colors = FilterChipDefaults.filterChipColors(
            containerColor = semantic.tripCardSurface,
            labelColor = semantic.tripCardTextMuted,
            selectedContainerColor = semantic.tripCardElectricBlue,
            selectedLabelColor = Color.White,
        ),
        border = FilterChipDefaults.filterChipBorder(
            enabled = true,
            selected = selected,
            borderColor = semantic.tripCardBorder,
            selectedBorderColor = semantic.tripCardCyanAccent,
        ),
    )
}

@Composable
private fun GuestNotificationsCard(
    isArabic: Boolean,
    onOpenLogin: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(22.dp),
        colors = CardDefaults.cardColors(containerColor = semantic.tripCardSurface),
        border = BorderStroke(1.dp, semantic.tripCardBorder),
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Box(
                modifier = Modifier
                    .size(64.dp)
                    .clip(CircleShape)
                    .background(semantic.tripCardInnerSurface),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = Icons.Filled.Notifications,
                    contentDescription = null,
                    tint = semantic.tripCardCyanAccent,
                    modifier = Modifier.size(30.dp),
                )
            }
            Text(
                text = if (isArabic) "سجّل دخولك لعرض الإشعارات" else "Sign in to view notifications",
                color = semantic.tripCardTextPrimary,
                fontSize = 17.sp,
                fontWeight = FontWeight.Bold,
                textAlign = TextAlign.Center,
            )
            Text(
                text = if (isArabic) {
                    "ستصلك هنا تنبيهات تأكيد الحجز، وحالة الدفع، وإصدار التذاكر ومواعيد الرحلات."
                } else {
                    "Booking confirmations, payment updates, and ticket alerts appear here."
                },
                color = semantic.tripCardTextMuted,
                fontSize = 13.sp,
                textAlign = TextAlign.Center,
            )
            Button(
                onClick = onOpenLogin,
                modifier = Modifier
                    .fillMaxWidth()
                    .minimumInteractiveComponentSize()
                    .testTag("notifications_guest_login_button"),
                shape = RoundedCornerShape(14.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = semantic.tripCardElectricBlue,
                    contentColor = Color.White,
                ),
            ) {
                Icon(Icons.AutoMirrored.Filled.Login, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(8.dp))
                Text(stringResource(R.string.action_login), fontWeight = FontWeight.Bold)
            }
        }
    }
}

@Composable
private fun NotificationsEmptyCard(
    title: String,
    subtitle: String,
    actionLabel: String? = null,
    onAction: (() -> Unit)? = null,
) {
    val semantic = LocalRihlaSemanticColors.current
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(22.dp),
        colors = CardDefaults.cardColors(containerColor = semantic.tripCardSurface),
        border = BorderStroke(1.dp, semantic.tripCardBorder),
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(26.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Box(
                modifier = Modifier
                    .size(64.dp)
                    .clip(CircleShape)
                    .background(semantic.tripCardInnerSurface),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = Icons.Filled.NotificationsNone,
                    contentDescription = null,
                    tint = semantic.tripCardTextMuted,
                    modifier = Modifier.size(30.dp),
                )
            }
            Text(
                text = title,
                color = semantic.tripCardTextPrimary,
                fontSize = 16.sp,
                fontWeight = FontWeight.Bold,
                textAlign = TextAlign.Center,
            )
            Text(
                text = subtitle,
                color = semantic.tripCardTextMuted,
                fontSize = 13.sp,
                textAlign = TextAlign.Center,
            )
            if (!actionLabel.isNullOrBlank() && onAction != null) {
                OutlinedButton(
                    onClick = onAction,
                    modifier = Modifier
                        .minimumInteractiveComponentSize()
                        .testTag("notifications_empty_action_button"),
                    shape = RoundedCornerShape(12.dp),
                    border = BorderStroke(1.dp, semantic.tripCardBorder),
                    colors = ButtonDefaults.outlinedButtonColors(contentColor = semantic.tripCardTextPrimary),
                ) {
                    Text(actionLabel)
                }
            }
        }
    }
}

private fun resolveNotificationStyle(
    item: AppNotification,
    semantic: RihlaSemanticColors,
): NotificationVisualStyle {
    val combined = "${item.type} ${item.referenceType.orEmpty()} ${item.title} ${item.body}".lowercase()
    return when {
        listOf("cancel", "reject", "fail", "إلغاء", "ملغ", "رفض").any { combined.contains(it) } -> {
            NotificationVisualStyle(
                icon = Icons.Filled.Cancel,
                tint = semantic.formRequiredRed,
                badgeBg = semantic.formRequiredRed.copy(alpha = 0.16f),
                categoryLabelAr = "إلغاء / تنبيه",
                categoryLabelEn = "Cancelled",
            )
        }
        listOf("payment", "receipt", "transfer", "paid", "دفع", "إيصال", "حوالة", "تحويل").any { combined.contains(it) } -> {
            NotificationVisualStyle(
                icon = Icons.Filled.Payments,
                tint = semantic.tripCardGoldStart,
                badgeBg = semantic.tripCardAmberBadgeBg,
                categoryLabelAr = "المدفوعات",
                categoryLabelEn = "Payment",
            )
        }
        listOf("confirm", "ticket", "issued", "approved", "تأكيد", "مؤكد", "تذكرة").any { combined.contains(it) } -> {
            NotificationVisualStyle(
                icon = Icons.Filled.CheckCircle,
                tint = semantic.tripCardSeatsGreen,
                badgeBg = semantic.tripCardSeatsGreen.copy(alpha = 0.16f),
                categoryLabelAr = "تأكيد الحجز",
                categoryLabelEn = "Confirmed",
            )
        }
        listOf("trip", "bus", "depart", "reminder", "رحلة", "حافلة", "موعد").any { combined.contains(it) } -> {
            NotificationVisualStyle(
                icon = Icons.Filled.DirectionsBus,
                tint = semantic.tripCardCyanAccent,
                badgeBg = semantic.tripCardElectricBlue.copy(alpha = 0.18f),
                categoryLabelAr = "الرحلات",
                categoryLabelEn = "Trip",
            )
        }
        item.referenceType.equals("booking", ignoreCase = true) -> {
            NotificationVisualStyle(
                icon = Icons.Filled.ConfirmationNumber,
                tint = semantic.tripCardCyanAccent,
                badgeBg = semantic.tripCardElectricBlue.copy(alpha = 0.18f),
                categoryLabelAr = "الحجوزات",
                categoryLabelEn = "Booking",
            )
        }
        else -> {
            NotificationVisualStyle(
                icon = Icons.Filled.Notifications,
                tint = semantic.tripCardCyanAccent,
                badgeBg = semantic.tripCardInnerSurface,
                categoryLabelAr = "إشعار",
                categoryLabelEn = "Alert",
            )
        }
    }
}

private fun formatNotificationTimestamp(raw: String, isArabic: Boolean): String {
    val clean = raw.trim()
    if (clean.isEmpty()) return ""
    val patterns = listOf(
        "yyyy-MM-dd HH:mm:ss",
        "yyyy-MM-dd'T'HH:mm:ss",
        "yyyy-MM-dd HH:mm",
        "yyyy-MM-dd",
    )
    for (pattern in patterns) {
        val parsed = runCatching {
            SimpleDateFormat(pattern, Locale.US).apply { isLenient = true }.parse(clean)
        }.getOrNull()
        if (parsed != null) {
            val outPattern = if (pattern == "yyyy-MM-dd") "d MMM yyyy" else "d MMM • hh:mm a"
            val locale = if (isArabic) Locale("ar") else Locale.US
            val formatted = SimpleDateFormat(outPattern, locale).format(parsed)
            return if (isArabic) {
                formatted.replace("AM", "ص").replace("PM", "م")
            } else {
                formatted
            }
        }
    }
    return clean
}
