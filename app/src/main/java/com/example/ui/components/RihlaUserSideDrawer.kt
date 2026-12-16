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
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ExitToApp
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.automirrored.filled.Login
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.PersonAdd
import androidx.compose.material.icons.outlined.ConfirmationNumber
import androidx.compose.material.icons.outlined.DirectionsBus
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material.icons.outlined.People
import androidx.compose.material.icons.outlined.Person
import androidx.compose.material.icons.outlined.QrCode2
import androidx.compose.material.icons.outlined.Security
import androidx.compose.material.icons.outlined.SupportAgent
import androidx.compose.material.icons.filled.People
import androidx.compose.material.icons.filled.QrCode2
import androidx.compose.material.icons.filled.Security
import androidx.compose.material.icons.filled.SupportAgent
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.DrawerDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ModalDrawerSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.example.R
import com.example.domain.model.AppLanguage
import com.example.domain.model.ThemeMode
import com.example.domain.model.UserProfile
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.SessionState

@Composable
fun RihlaUserSideDrawerSheet(
    sessionState: SessionState,
    currentRoute: String?,
    language: AppLanguage,
    themeMode: ThemeMode,
    unreadNotificationsCount: Int,
    onCloseDrawer: () -> Unit,
    onNavigateHome: () -> Unit,
    onNavigateBookings: () -> Unit,
    onNavigateNotifications: () -> Unit,
    onNavigateAccount: () -> Unit,
    onOpenEditProfile: () -> Unit,
    onOpenLogin: () -> Unit,
    onOpenRegister: () -> Unit,
    onSetThemeMode: (ThemeMode) -> Unit,
    onSetLanguage: (AppLanguage) -> Unit,
    onLogout: () -> Unit,
    onNavigateSecurity: () -> Unit = {},
    onNavigateSupport: () -> Unit = {},
    onNavigateSavedPassengers: () -> Unit = {},
    onNavigateTickets: () -> Unit = {},
    modifier: Modifier = Modifier,
) {
    val semantic = LocalRihlaSemanticColors.current
    val isArabic = language == AppLanguage.ARABIC
    var showLogoutDialog by remember { mutableStateOf(false) }

    ModalDrawerSheet(
        modifier = modifier.widthIn(max = 320.dp),
        drawerContainerColor = semantic.seatCanvasBg,
        drawerContentColor = semantic.tripCardTextPrimary,
        windowInsets = DrawerDefaults.windowInsets,
    ) {
        Column(
            modifier = Modifier
                .fillMaxHeight()
                .statusBarsPadding()
                .navigationBarsPadding()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 16.dp, vertical = 12.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            // Top Brand & Close Button Row
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Box(
                        modifier = Modifier
                            .size(34.dp)
                            .clip(RoundedCornerShape(10.dp))
                            .background(
                                Brush.linearGradient(
                                    listOf(semantic.tripCardElectricBlue, semantic.tripCardCyanAccent),
                                ),
                            ),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = Icons.Filled.DirectionsBus,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(18.dp),
                        )
                    }
                    Text(
                        text = stringResource(R.string.app_name),
                        color = semantic.tripCardTextPrimary,
                        fontSize = 19.sp,
                        fontWeight = FontWeight.ExtraBold,
                    )
                }

                IconButton(
                    onClick = onCloseDrawer,
                    modifier = Modifier
                        .minimumInteractiveComponentSize()
                        .testTag("drawer_close_button"),
                ) {
                    Icon(
                        imageVector = Icons.Filled.Close,
                        contentDescription = stringResource(R.string.close),
                        tint = semantic.tripCardTextMuted,
                    )
                }
            }

            // User Header Card (Authenticated vs Guest)
            UserDrawerHeaderCard(
                sessionState = sessionState,
                isArabic = isArabic,
                onOpenEditProfile = {
                    onCloseDrawer()
                    onOpenEditProfile()
                },
                onOpenLogin = {
                    onCloseDrawer()
                    onOpenLogin()
                },
                onOpenRegister = {
                    onCloseDrawer()
                    onOpenRegister()
                },
            )

            // Primary Navigation Rows
            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                DrawerNavItem(
                    label = stringResource(R.string.nav_home),
                    selected = currentRoute == "home_search",
                    icon = Icons.Outlined.DirectionsBus,
                    selectedIcon = Icons.Filled.DirectionsBus,
                    onClick = {
                        onCloseDrawer()
                        onNavigateHome()
                    },
                    testTag = "drawer_nav_home",
                )
                DrawerNavItem(
                    label = stringResource(R.string.nav_bookings),
                    selected = currentRoute == "bookings",
                    icon = Icons.Outlined.ConfirmationNumber,
                    selectedIcon = Icons.Filled.ConfirmationNumber,
                    onClick = {
                        onCloseDrawer()
                        onNavigateBookings()
                    },
                    testTag = "drawer_nav_bookings",
                )
                DrawerNavItem(
                    label = stringResource(R.string.notifications_title),
                    selected = currentRoute == "notifications",
                    icon = Icons.Outlined.Notifications,
                    selectedIcon = Icons.Filled.Notifications,
                    badgeCount = unreadNotificationsCount,
                    onClick = {
                        onCloseDrawer()
                        onNavigateNotifications()
                    },
                    testTag = "drawer_nav_notifications",
                )
                DrawerNavItem(
                    label = stringResource(R.string.nav_account),
                    selected = currentRoute == "account",
                    icon = Icons.Outlined.Person,
                    selectedIcon = Icons.Filled.Person,
                    onClick = {
                        onCloseDrawer()
                        onNavigateAccount()
                    },
                    testTag = "drawer_nav_account",
                )
                if (sessionState is SessionState.Authenticated) {
                    DrawerNavItem(
                        label = stringResource(R.string.my_tickets_title),
                        selected = currentRoute == "tickets",
                        icon = Icons.Outlined.QrCode2,
                        selectedIcon = Icons.Filled.QrCode2,
                        onClick = {
                            onCloseDrawer()
                            onNavigateTickets()
                        },
                        testTag = "drawer_nav_tickets",
                    )
                    DrawerNavItem(
                        label = stringResource(R.string.saved_passengers_title),
                        selected = currentRoute == "saved_passengers",
                        icon = Icons.Outlined.People,
                        selectedIcon = Icons.Filled.People,
                        onClick = {
                            onCloseDrawer()
                            onNavigateSavedPassengers()
                        },
                        testTag = "drawer_nav_saved_passengers",
                    )
                    DrawerNavItem(
                        label = stringResource(R.string.security_profile_title),
                        selected = currentRoute == "customer_security",
                        icon = Icons.Outlined.Security,
                        selectedIcon = Icons.Filled.Security,
                        onClick = {
                            onCloseDrawer()
                            onNavigateSecurity()
                        },
                        testTag = "drawer_nav_security",
                    )
                }
                DrawerNavItem(
                    label = stringResource(R.string.support_help_title),
                    selected = currentRoute == "support_help",
                    icon = Icons.Outlined.SupportAgent,
                    selectedIcon = Icons.Filled.SupportAgent,
                    onClick = {
                        onCloseDrawer()
                        onNavigateSupport()
                    },
                    testTag = "drawer_nav_support",
                )
            }

            HorizontalDivider(color = semantic.tripCardBorder)

            // Appearance & Language Preferences
            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(18.dp),
                color = semantic.tripCardSurface,
                border = BorderStroke(1.dp, semantic.tripCardBorder),
            ) {
                Column(
                    modifier = Modifier.padding(14.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    RihlaThemeModeControl(
                        themeMode = themeMode,
                        isArabic = isArabic,
                        onSelectThemeMode = onSetThemeMode,
                        darkStyle = true,
                        autoTestTag = "drawer_theme_system",
                        lightTestTag = "drawer_theme_light",
                        darkTestTag = "drawer_theme_dark",
                    )

                    HorizontalDivider(color = semantic.tripCardBorder)

                    RihlaLanguageControl(
                        language = language,
                        onSelectLanguage = onSetLanguage,
                        darkStyle = true,
                        arabicTestTag = "drawer_lang_ar",
                        englishTestTag = "drawer_lang_en",
                    )
                }
            }

            if (sessionState is SessionState.Authenticated) {
                OutlinedButton(
                    onClick = { showLogoutDialog = true },
                    modifier = Modifier
                        .fillMaxWidth()
                        .minimumInteractiveComponentSize()
                        .testTag("drawer_logout_button"),
                    shape = RoundedCornerShape(14.dp),
                    border = BorderStroke(1.dp, semantic.formRequiredRed.copy(alpha = 0.7f)),
                    colors = ButtonDefaults.outlinedButtonColors(
                        contentColor = semantic.formRequiredRed,
                    ),
                ) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Filled.ExitToApp,
                        contentDescription = null,
                        modifier = Modifier.size(18.dp),
                    )
                    Spacer(Modifier.width(8.dp))
                    Text(
                        text = stringResource(R.string.action_logout),
                        fontWeight = FontWeight.Bold,
                    )
                }
            }

            Spacer(Modifier.height(8.dp))
        }
    }

    if (showLogoutDialog) {
        AlertDialog(
            onDismissRequest = { showLogoutDialog = false },
            title = { Text(stringResource(R.string.action_logout)) },
            text = {
                Text(
                    if (isArabic) "هل تريد بالتأكيد تسجيل الخروج من حسابك؟" else "Are you sure you want to sign out?",
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        showLogoutDialog = false
                        onCloseDrawer()
                        onLogout()
                    },
                    modifier = Modifier.testTag("drawer_confirm_logout_button"),
                ) {
                    Text(stringResource(R.string.confirm), color = semantic.formRequiredRed)
                }
            },
            dismissButton = {
                TextButton(onClick = { showLogoutDialog = false }) {
                    Text(stringResource(R.string.cancel))
                }
            },
        )
    }
}

@Composable
private fun UserDrawerHeaderCard(
    sessionState: SessionState,
    isArabic: Boolean,
    onOpenEditProfile: () -> Unit,
    onOpenLogin: () -> Unit,
    onOpenRegister: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current

    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(20.dp),
        color = semantic.tripCardSurface,
        border = BorderStroke(1.dp, semantic.tripCardBorder),
    ) {
        when (sessionState) {
            is SessionState.Authenticated -> {
                val user = sessionState.user
                Column(
                    modifier = Modifier.padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(12.dp),
                    ) {
                        UserAvatarCircle(user = user, size = 56)
                        Column(
                            modifier = Modifier.weight(1f),
                            verticalArrangement = Arrangement.spacedBy(3.dp),
                        ) {
                            Text(
                                text = user.fullName.ifBlank { if (isArabic) "عميل رحلة" else "Rihla User" },
                                color = semantic.tripCardTextPrimary,
                                fontSize = 16.sp,
                                fontWeight = FontWeight.Bold,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                            )
                            if (user.email.isNotBlank()) {
                                Text(
                                    text = user.email,
                                    color = semantic.tripCardTextMuted,
                                    fontSize = 12.sp,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                )
                            }
                            if (user.phone.isNotBlank()) {
                                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                                    Text(
                                        text = "${user.phoneCountryCode} ${user.phone}".trim(),
                                        color = semantic.tripCardCyanAccent,
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Medium,
                                        maxLines = 1,
                                    )
                                }
                            }
                        }
                    }

                    Surface(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(12.dp))
                            .clickable(onClick = onOpenEditProfile)
                            .testTag("drawer_edit_profile_button"),
                        shape = RoundedCornerShape(12.dp),
                        color = semantic.tripCardInnerSurface,
                        border = BorderStroke(1.dp, semantic.tripCardBorder),
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.Edit,
                                    contentDescription = null,
                                    tint = semantic.tripCardGoldStart,
                                    modifier = Modifier.size(16.dp),
                                )
                                Text(
                                    text = stringResource(R.string.edit_profile_title),
                                    color = semantic.tripCardTextPrimary,
                                    fontSize = 13.sp,
                                    fontWeight = FontWeight.SemiBold,
                                )
                            }
                            Icon(
                                imageVector = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                                contentDescription = null,
                                tint = semantic.tripCardTextMuted,
                                modifier = Modifier.size(18.dp),
                            )
                        }
                    }
                }
            }
            else -> {
                Column(
                    modifier = Modifier.padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(12.dp),
                    ) {
                        Box(
                            modifier = Modifier
                                .size(50.dp)
                                .clip(CircleShape)
                                .background(semantic.tripCardInnerSurface),
                            contentAlignment = Alignment.Center,
                        ) {
                            Icon(
                                imageVector = Icons.Filled.Person,
                                contentDescription = null,
                                tint = semantic.tripCardCyanAccent,
                                modifier = Modifier.size(26.dp),
                            )
                        }
                        Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                            Text(
                                text = if (isArabic) "مرحبًا بك يا ضيف" else "Welcome, Guest",
                                color = semantic.tripCardTextPrimary,
                                fontSize = 15.5.sp,
                                fontWeight = FontWeight.Bold,
                            )
                            Text(
                                text = if (isArabic) "سجّل دخولك لإدارة الحجوزات والتذاكر" else "Sign in to manage bookings & tickets",
                                color = semantic.tripCardTextMuted,
                                fontSize = 12.sp,
                            )
                        }
                    }

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Button(
                            onClick = onOpenLogin,
                            modifier = Modifier
                                .weight(1f)
                                .minimumInteractiveComponentSize()
                                .testTag("drawer_login_button"),
                            shape = RoundedCornerShape(12.dp),
                            contentPadding = PaddingValues(horizontal = 10.dp, vertical = 8.dp),
                            colors = ButtonDefaults.buttonColors(
                                containerColor = semantic.tripCardElectricBlue,
                                contentColor = Color.White,
                            ),
                        ) {
                            Icon(Icons.AutoMirrored.Filled.Login, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(Modifier.width(4.dp))
                            Text(
                                text = if (isArabic) "دخول" else "Login",
                                fontSize = 12.5.sp,
                                fontWeight = FontWeight.Bold,
                            )
                        }
                        OutlinedButton(
                            onClick = onOpenRegister,
                            modifier = Modifier
                                .weight(1f)
                                .minimumInteractiveComponentSize()
                                .testTag("drawer_register_button"),
                            shape = RoundedCornerShape(12.dp),
                            contentPadding = PaddingValues(horizontal = 10.dp, vertical = 8.dp),
                            border = BorderStroke(1.dp, semantic.tripCardBorder),
                            colors = ButtonDefaults.outlinedButtonColors(contentColor = semantic.tripCardTextPrimary),
                        ) {
                            Icon(Icons.Filled.PersonAdd, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(Modifier.width(4.dp))
                            Text(
                                text = if (isArabic) "حساب جديد" else "Sign up",
                                fontSize = 12.5.sp,
                                fontWeight = FontWeight.SemiBold,
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun UserAvatarCircle(
    user: UserProfile?,
    size: Int = 56,
    modifier: Modifier = Modifier,
) {
    val semantic = LocalRihlaSemanticColors.current
    Surface(
        modifier = modifier.size(size.dp),
        shape = CircleShape,
        color = semantic.tripCardInnerSurface,
        border = BorderStroke(2.dp, semantic.tripCardCyanAccent),
    ) {
        if (!user?.profileImageUrl.isNullOrBlank()) {
            AsyncImage(
                model = user?.profileImageUrl,
                contentDescription = user?.fullName,
                modifier = Modifier
                    .size(size.dp)
                    .clip(CircleShape),
                contentScale = ContentScale.Crop,
            )
        } else {
            val initial = user?.fullName?.trim()?.firstOrNull()?.uppercaseChar()?.toString()
            Box(contentAlignment = Alignment.Center) {
                if (!initial.isNullOrBlank()) {
                    Text(
                        text = initial,
                        color = semantic.tripCardGoldStart,
                        fontSize = (size / 2.6).sp,
                        fontWeight = FontWeight.ExtraBold,
                    )
                } else {
                    Icon(
                        imageVector = Icons.Filled.Person,
                        contentDescription = null,
                        tint = semantic.tripCardCyanAccent,
                        modifier = Modifier.size((size / 2).dp),
                    )
                }
            }
        }
    }
}

@Composable
private fun DrawerNavItem(
    label: String,
    selected: Boolean,
    icon: ImageVector,
    selectedIcon: ImageVector,
    onClick: () -> Unit,
    testTag: String,
    badgeCount: Int = 0,
) {
    val semantic = LocalRihlaSemanticColors.current
    Surface(
        modifier = Modifier
            .fillMaxWidth()
            .minimumInteractiveComponentSize()
            .clip(RoundedCornerShape(14.dp))
            .clickable(onClick = onClick)
            .testTag(testTag),
        shape = RoundedCornerShape(14.dp),
        color = if (selected) semantic.tripCardElectricBlue.copy(alpha = 0.16f) else Color.Transparent,
        border = if (selected) BorderStroke(1.dp, semantic.tripCardCyanAccent.copy(alpha = 0.55f)) else null,
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Icon(
                    imageVector = if (selected) selectedIcon else icon,
                    contentDescription = null,
                    tint = if (selected) semantic.tripCardCyanAccent else semantic.tripCardTextMuted,
                    modifier = Modifier.size(21.dp),
                )
                Text(
                    text = label,
                    color = if (selected) semantic.tripCardTextPrimary else semantic.tripCardTextPrimary.copy(alpha = 0.86f),
                    fontSize = 14.5.sp,
                    fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                )
            }
            if (badgeCount > 0) {
                Surface(
                    shape = RoundedCornerShape(50),
                    color = semantic.tripCardGoldStart,
                ) {
                    Text(
                        text = if (badgeCount > 99) "99+" else "$badgeCount",
                        color = Color(0xFF0E1526),
                        fontSize = 11.sp,
                        fontWeight = FontWeight.ExtraBold,
                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 2.dp),
                    )
                }
            }
        }
    }
}
