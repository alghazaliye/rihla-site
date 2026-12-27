package com.example.ui.screens

import android.graphics.BitmapFactory
import android.provider.OpenableColumns
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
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
import androidx.compose.foundation.layout.imePadding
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
import androidx.compose.material.icons.filled.CameraAlt
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Menu
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.People
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.PersonAdd
import androidx.compose.material.icons.filled.Public
import androidx.compose.material.icons.filled.QrCode2
import androidx.compose.material.icons.filled.Security
import androidx.compose.material.icons.filled.SupportAgent
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.example.R
import com.example.domain.model.AppLanguage
import com.example.domain.model.BackendConfigStatus
import com.example.domain.model.ThemeMode
import com.example.domain.model.TimezoneFormatter
import com.example.domain.model.UserProfile
import com.example.ui.components.BackendStatusNoticeBanner
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.LtrOutlinedTextField
import com.example.ui.components.PasswordOutlinedTextField
import com.example.ui.components.PasswordPolicyRequirementsCard
import com.example.ui.components.RihlaLanguageControl
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.RihlaThemeModeControl
import com.example.ui.components.RihlaTopAppBar
import com.example.ui.components.UserAvatarCircle
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.EditProfileUiState
import com.example.ui.viewmodel.SessionState

@Composable
fun AccountScreen(
    sessionState: SessionState,
    language: AppLanguage,
    themeMode: ThemeMode,
    backendStatus: BackendConfigStatus,
    contentPadding: PaddingValues,
    onSetLanguage: (AppLanguage) -> Unit,
    onSetThemeMode: (ThemeMode) -> Unit,
    onOpenLogin: () -> Unit,
    onOpenEditProfile: () -> Unit,
    onOpenNotifications: () -> Unit,
    onLogout: () -> Unit,
    onOpenDrawer: () -> Unit = {},
    onOpenRegister: () -> Unit = {},
    onOpenBookings: () -> Unit = {},
    onOpenSecurity: () -> Unit = {},
    onOpenSupport: () -> Unit = {},
    unreadNotificationsCount: Int = 0,
    onOpenSavedPassengers: () -> Unit = {},
    onOpenTickets: () -> Unit = {},
    currentTimezone: String = "Asia/Riyadh",
    availableTimezones: List<com.example.domain.model.TimezoneOption> = emptyList(),
    isSavingTimezone: Boolean = false,
    timezoneMessage: String? = null,
    onLoadTimezones: () -> Unit = {},
    onUpdateTimezone: (String) -> Unit = {},
) {
    val isArabic = language == AppLanguage.ARABIC
    val semantic = LocalRihlaSemanticColors.current
    var showLogoutDialog by remember { mutableStateOf(false) }
    var showTimezoneDialog by remember { mutableStateOf(false) }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .padding(contentPadding)
            .statusBarsPadding(),
        contentAlignment = Alignment.TopCenter,
    ) {
        Column(
            modifier = Modifier
                .widthIn(max = 640.dp)
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 16.dp, vertical = 14.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                IconButton(
                    onClick = onOpenDrawer,
                    modifier = Modifier
                        .minimumInteractiveComponentSize()
                        .testTag("account_drawer_button"),
                ) {
                    Icon(
                        imageVector = Icons.Filled.Menu,
                        contentDescription = stringResource(R.string.cd_menu),
                    )
                }
                Text(
                    text = stringResource(R.string.account_title),
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.Bold,
                )
            }

            BackendStatusNoticeBanner(status = backendStatus)

            when (sessionState) {
                is SessionState.Authenticated -> {
                    val user = sessionState.user
                    Surface(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(22.dp),
                        color = semantic.tripCardSurface,
                        border = BorderStroke(1.dp, semantic.tripCardBorder),
                    ) {
                        Column(
                            modifier = Modifier.padding(18.dp),
                            verticalArrangement = Arrangement.spacedBy(14.dp),
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(14.dp),
                            ) {
                                UserAvatarCircle(user = user, size = 64)
                                Column(
                                    modifier = Modifier.weight(1f),
                                    verticalArrangement = Arrangement.spacedBy(4.dp),
                                ) {
                                    Text(
                                        text = user.fullName.ifBlank { if (isArabic) "عميل رحلة" else "Rihla User" },
                                        color = semantic.tripCardTextPrimary,
                                        style = MaterialTheme.typography.titleLarge,
                                        fontWeight = FontWeight.Bold,
                                    )
                                    if (user.email.isNotBlank()) {
                                        Text(
                                            text = user.email,
                                            color = semantic.tripCardTextMuted,
                                            style = MaterialTheme.typography.bodySmall,
                                        )
                                    }
                                    if (user.phone.isNotBlank()) {
                                        CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                                            Text(
                                                text = "${user.phoneCountryCode} ${user.phone}".trim(),
                                                color = semantic.tripCardCyanAccent,
                                                style = MaterialTheme.typography.bodySmall,
                                                fontWeight = FontWeight.SemiBold,
                                            )
                                        }
                                    }
                                }
                                Surface(
                                    modifier = Modifier
                                        .minimumInteractiveComponentSize()
                                        .clip(RoundedCornerShape(50))
                                        .clickable(onClick = onOpenEditProfile)
                                        .testTag("account_quick_edit_button"),
                                    shape = RoundedCornerShape(50),
                                    color = semantic.tripCardInnerSurface,
                                    border = BorderStroke(1.dp, semantic.tripCardBorder),
                                ) {
                                    Row(
                                        modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                                    ) {
                                        Icon(
                                            imageVector = Icons.Filled.Edit,
                                            contentDescription = null,
                                            tint = semantic.tripCardGoldStart,
                                            modifier = Modifier.size(15.dp),
                                        )
                                        Text(
                                            text = if (isArabic) "تعديل" else "Edit",
                                            color = semantic.tripCardTextPrimary,
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Bold,
                                        )
                                    }
                                }
                            }
                        }
                    }

                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(18.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    ) {
                        Column {
                            AccountMenuRow(
                                icon = Icons.Filled.Edit,
                                title = stringResource(R.string.edit_profile_title),
                                onClick = onOpenEditProfile,
                                testTag = "account_edit_profile_row",
                            )
                            HorizontalDivider()
                            AccountMenuRow(
                                icon = Icons.Filled.ConfirmationNumber,
                                title = stringResource(R.string.nav_bookings),
                                onClick = onOpenBookings,
                                testTag = "account_bookings_row",
                            )
                            HorizontalDivider()
                            AccountMenuRow(
                                icon = Icons.Filled.Notifications,
                                title = stringResource(R.string.notifications_title),
                                badgeCount = unreadNotificationsCount,
                                onClick = onOpenNotifications,
                                testTag = "account_notifications_row",
                            )
                            HorizontalDivider()
                            AccountMenuRow(
                                icon = Icons.Filled.QrCode2,
                                title = stringResource(R.string.my_tickets_title),
                                onClick = onOpenTickets,
                                testTag = "account_tickets_row",
                            )
                            HorizontalDivider()
                            AccountMenuRow(
                                icon = Icons.Filled.People,
                                title = stringResource(R.string.saved_passengers_title),
                                onClick = onOpenSavedPassengers,
                                testTag = "account_passengers_row",
                            )
                            HorizontalDivider()
                            AccountMenuRow(
                                icon = Icons.Filled.Security,
                                title = stringResource(R.string.security_profile_title),
                                onClick = onOpenSecurity,
                                testTag = "account_security_row",
                            )
                        }
                    }
                }
                else -> {
                    Surface(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(22.dp),
                        color = semantic.tripCardSurface,
                        border = BorderStroke(1.dp, semantic.tripCardBorder),
                    ) {
                        Column(
                            modifier = Modifier.padding(18.dp),
                            verticalArrangement = Arrangement.spacedBy(12.dp),
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(12.dp),
                            ) {
                                UserAvatarCircle(user = null, size = 56)
                                Column(verticalArrangement = Arrangement.spacedBy(3.dp)) {
                                    Text(
                                        text = if (isArabic) "أنت تتصفح كزائر" else "Browsing as Guest",
                                        color = semantic.tripCardTextPrimary,
                                        style = MaterialTheme.typography.titleMedium,
                                        fontWeight = FontWeight.Bold,
                                    )
                                    Text(
                                        text = if (isArabic) {
                                            "سجّل الدخول أو أنشئ حسابًا جديدًا لإدارة ملفك الشخصي وحجوزاتك."
                                        } else {
                                            "Sign in or create an account to manage your profile and bookings."
                                        },
                                        style = MaterialTheme.typography.bodySmall,
                                        color = semantic.tripCardTextMuted,
                                    )
                                }
                            }
                            RihlaPrimaryButton(
                                text = stringResource(R.string.action_login),
                                onClick = onOpenLogin,
                                testTag = "account_login_button",
                            )
                            OutlinedButton(
                                onClick = onOpenRegister,
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .minimumInteractiveComponentSize()
                                    .testTag("account_register_button"),
                                shape = RoundedCornerShape(14.dp),
                                border = BorderStroke(1.dp, semantic.tripCardBorder),
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.PersonAdd,
                                    contentDescription = null,
                                    tint = semantic.tripCardTextPrimary,
                                    modifier = Modifier.size(18.dp),
                                )
                                Spacer(Modifier.width(8.dp))
                                Text(
                                    text = stringResource(R.string.action_register),
                                    color = semantic.tripCardTextPrimary,
                                    fontWeight = FontWeight.SemiBold,
                                )
                            }
                        }
                    }
                }
            }

            // Theme Mode setting (Auto / Light / Dark — persisted in DataStore)
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(20.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
            ) {
                RihlaThemeModeControl(
                    themeMode = themeMode,
                    isArabic = isArabic,
                    onSelectThemeMode = onSetThemeMode,
                    modifier = Modifier.padding(16.dp),
                )
            }

            // Language setting (RTL Arabic / LTR English)
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(20.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
            ) {
                RihlaLanguageControl(
                    language = language,
                    onSelectLanguage = onSetLanguage,
                    modifier = Modifier.padding(16.dp),
                )
            }

            // Timezone preference
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(18.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
            ) {
                Column {
                    val localizedTz = remember(currentTimezone, availableTimezones, isArabic) {
                        TimezoneFormatter.localizedDisplayById(currentTimezone, availableTimezones, isArabic)
                    }
                    AccountMenuRow(
                        icon = Icons.Filled.Public,
                        title = "${stringResource(R.string.timezone_setting)}: $localizedTz",
                        onClick = {
                            onLoadTimezones()
                            showTimezoneDialog = true
                        },
                        testTag = "account_timezone_row",
                    )
                    timezoneMessage?.let { msg ->
                        Text(
                            text = msg,
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.primary,
                            modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp),
                        )
                    }
                }
            }

            // Help, CMS Policies & Support
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(18.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
            ) {
                AccountMenuRow(
                    icon = Icons.Filled.SupportAgent,
                    title = stringResource(R.string.support_help_title),
                    onClick = onOpenSupport,
                    testTag = "account_support_row",
                )
            }

            if (sessionState is SessionState.Authenticated) {
                OutlinedButton(
                    onClick = { showLogoutDialog = true },
                    modifier = Modifier
                        .fillMaxWidth()
                        .minimumInteractiveComponentSize()
                        .testTag("logout_button"),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.error),
                ) {
                    Icon(
                        Icons.AutoMirrored.Filled.ExitToApp,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.error,
                    )
                    Spacer(Modifier.width(8.dp))
                    Text(
                        text = stringResource(R.string.action_logout),
                        color = MaterialTheme.colorScheme.error,
                    )
                }
            }

            Spacer(Modifier.height(16.dp))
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
                        onLogout()
                    },
                    modifier = Modifier.testTag("confirm_logout_button"),
                ) {
                    Text(stringResource(R.string.confirm), color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { showLogoutDialog = false }) {
                    Text(stringResource(R.string.cancel))
                }
            },
        )
    }

    if (showTimezoneDialog) {
        TimezonePickerDialog(
            currentTimezone = currentTimezone,
            availableTimezones = availableTimezones,
            isArabic = isArabic,
            isSaving = isSavingTimezone,
            onSelectTimezone = { code ->
                onUpdateTimezone(code)
                showTimezoneDialog = false
            },
            onDismiss = { showTimezoneDialog = false },
        )
    }
}

@Composable
private fun AccountMenuRow(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    title: String,
    onClick: () -> Unit,
    testTag: String,
    badgeCount: Int = 0,
) {
    val semantic = LocalRihlaSemanticColors.current
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .minimumInteractiveComponentSize()
            .clickable(onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 14.dp)
            .testTag(testTag),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
            Text(title, style = MaterialTheme.typography.bodyLarge)
        }
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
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
            Icon(
                Icons.AutoMirrored.Filled.KeyboardArrowRight,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}

@Composable
fun EditProfileScreen(
    state: EditProfileUiState,
    currentUser: UserProfile?,
    isArabic: Boolean,
    onInit: (UserProfile?) -> Unit,
    onFieldChange: (fullName: String?, email: String?, phoneCode: String?, phone: String?, newPassword: String?) -> Unit,
    onTogglePasswordVisibility: () -> Unit,
    onStagePhoto: (ByteArray, String, String) -> Unit = { _, _, _ -> },
    onClearPendingPhoto: () -> Unit = {},
    onUploadPhoto: (ByteArray, String, String) -> Unit = { _, _, _ -> },
    onSave: () -> Unit,
    onBack: () -> Unit,
) {
    val context = LocalContext.current
    val semantic = LocalRihlaSemanticColors.current

    LaunchedEffect(currentUser?.id) {
        onInit(currentUser)
    }

    val photoPickerLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia(),
    ) { uri ->
        if (uri != null) {
            val mimeType = context.contentResolver.getType(uri) ?: "image/jpeg"
            var fileName = "profile.jpg"
            context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (cursor.moveToFirst() && idx >= 0) {
                    fileName = cursor.getString(idx) ?: fileName
                }
            }
            val bytes = context.contentResolver.openInputStream(uri)?.use { it.readBytes() }
            if (bytes != null) {
                onStagePhoto(bytes, fileName, mimeType)
            }
        }
    }

    val pendingBitmap = remember(state.pendingPhoto) {
        state.pendingPhoto?.bytes?.let { raw ->
            runCatching { BitmapFactory.decodeByteArray(raw, 0, raw.size)?.asImageBitmap() }.getOrNull()
        }
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.edit_profile_title),
                onBack = onBack,
            )
        },
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .imePadding(),
            contentAlignment = Alignment.TopCenter,
        ) {
            Column(
                modifier = Modifier
                    .widthIn(max = 520.dp)
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(20.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                InlineErrorBanner(message = state.bannerError)

                if (!state.successMessage.isNullOrBlank()) {
                    Surface(
                        shape = MaterialTheme.shapes.small,
                        color = semantic.successContainer,
                    ) {
                        Text(
                            text = state.successMessage,
                            style = MaterialTheme.typography.bodyMedium,
                            color = semantic.success,
                            modifier = Modifier.padding(12.dp),
                        )
                    }
                }

                // Avatar preview frame (shows selected photo before saving)
                Surface(
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("edit_profile_avatar_preview_frame"),
                    shape = RoundedCornerShape(20.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(
                        width = if (state.hasPendingPhoto) 1.5.dp else 1.dp,
                        color = if (state.hasPendingPhoto) {
                            MaterialTheme.colorScheme.primary
                        } else {
                            MaterialTheme.colorScheme.outlineVariant
                        },
                    ),
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp, vertical = 18.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(12.dp),
                    ) {
                        Box(contentAlignment = Alignment.Center) {
                            Surface(
                                modifier = Modifier.size(124.dp),
                                shape = CircleShape,
                                color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.6f),
                                border = BorderStroke(
                                    width = if (state.hasPendingPhoto) 3.dp else 2.dp,
                                    color = if (state.hasPendingPhoto) {
                                        MaterialTheme.colorScheme.primary
                                    } else {
                                        MaterialTheme.colorScheme.outline.copy(alpha = 0.55f)
                                    },
                                ),
                            ) {
                                Box(
                                    modifier = Modifier
                                        .fillMaxSize()
                                        .padding(4.dp)
                                        .clip(CircleShape),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    when {
                                        pendingBitmap != null -> Image(
                                            bitmap = pendingBitmap,
                                            contentDescription = if (isArabic) "معاينة الصورة الجديدة" else "New profile photo preview",
                                            contentScale = ContentScale.Crop,
                                            modifier = Modifier
                                                .fillMaxSize()
                                                .testTag("edit_profile_pending_avatar_image"),
                                        )
                                        !state.currentImageUrl.isNullOrBlank() -> AsyncImage(
                                            model = state.currentImageUrl,
                                            contentDescription = if (isArabic) "الصورة الشخصية الحالية" else "Current profile photo",
                                            contentScale = ContentScale.Crop,
                                            modifier = Modifier
                                                .fillMaxSize()
                                                .testTag("edit_profile_current_avatar_image"),
                                        )
                                        else -> {
                                            val initial = state.fullName.trim().firstOrNull()?.uppercaseChar()?.toString()
                                            if (!initial.isNullOrBlank()) {
                                                Text(
                                                    text = initial,
                                                    style = MaterialTheme.typography.displaySmall,
                                                    fontWeight = FontWeight.Bold,
                                                    color = MaterialTheme.colorScheme.primary,
                                                )
                                            } else {
                                                Icon(
                                                    imageVector = Icons.Filled.Person,
                                                    contentDescription = null,
                                                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                                    modifier = Modifier.size(54.dp),
                                                )
                                            }
                                        }
                                    }

                                    if (state.isUploadingImage) {
                                        Box(
                                            modifier = Modifier
                                                .fillMaxSize()
                                                .background(MaterialTheme.colorScheme.scrim.copy(alpha = 0.45f)),
                                            contentAlignment = Alignment.Center,
                                        ) {
                                            CircularProgressIndicator(
                                                modifier = Modifier.size(30.dp),
                                                color = Color.White,
                                                strokeWidth = 3.dp,
                                            )
                                        }
                                    }
                                }
                            }

                            if (state.hasPendingPhoto) {
                                Box(
                                    modifier = Modifier
                                        .align(Alignment.TopEnd)
                                        .minimumInteractiveComponentSize()
                                        .size(48.dp)
                                        .clickable(
                                            enabled = !state.isSaving && !state.isUploadingImage,
                                            onClick = onClearPendingPhoto,
                                        )
                                        .testTag("edit_profile_discard_photo_button"),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    Surface(
                                        modifier = Modifier.size(28.dp),
                                        shape = CircleShape,
                                        color = MaterialTheme.colorScheme.errorContainer,
                                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.error.copy(alpha = 0.45f)),
                                    ) {
                                        Box(contentAlignment = Alignment.Center) {
                                            Icon(
                                                imageVector = Icons.Filled.Close,
                                                contentDescription = if (isArabic) "إلغاء الصورة المختارة" else "Discard selected photo",
                                                tint = MaterialTheme.colorScheme.error,
                                                modifier = Modifier.size(16.dp),
                                            )
                                        }
                                    }
                                }
                            }
                        }

                        if (state.hasPendingPhoto) {
                            Surface(
                                shape = RoundedCornerShape(50),
                                color = semantic.warningContainer,
                            ) {
                                Text(
                                    text = if (isArabic) "معاينة الصورة قبل الحفظ" else "Preview before saving",
                                    style = MaterialTheme.typography.labelMedium,
                                    color = semantic.warning,
                                    fontWeight = FontWeight.Bold,
                                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 4.dp),
                                )
                            }
                            state.pendingPhoto?.let { photo ->
                                val sizeKb = (photo.bytes.size / 1024.0).coerceAtLeast(1.0).toInt()
                                Text(
                                    text = "${photo.fileName} • ${sizeKb} KB",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                )
                            }
                            Text(
                                text = if (isArabic) {
                                    "اضغط على زر (حفظ) بالأسفل لاعتماد الصورة الجديدة مع بيانات الحساب."
                                } else {
                                    "Tap Save below to upload this photo and save your profile."
                                },
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                textAlign = TextAlign.Center,
                            )
                        } else {
                            Text(
                                text = if (isArabic) "صورة الحساب الشخصية" else "Profile Photo",
                                style = MaterialTheme.typography.titleSmall,
                                fontWeight = FontWeight.SemiBold,
                            )
                            Text(
                                text = if (isArabic) {
                                    "اختر صورة لمعاينتها داخل الإطار قبل الحفظ (JPG أو PNG أو WebP، بحد أقصى 2MB)."
                                } else {
                                    "Pick a photo to preview it in the frame before saving (JPG, PNG, or WebP, max 2MB)."
                                },
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                textAlign = TextAlign.Center,
                            )
                        }

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            OutlinedButton(
                                onClick = {
                                    photoPickerLauncher.launch(
                                        PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                                    )
                                },
                                enabled = !state.isSaving && !state.isUploadingImage,
                                modifier = Modifier
                                    .weight(1f)
                                    .minimumInteractiveComponentSize()
                                    .testTag("edit_profile_photo_button"),
                            ) {
                                Icon(Icons.Filled.CameraAlt, contentDescription = null, modifier = Modifier.size(18.dp))
                                Spacer(Modifier.width(8.dp))
                                Text(
                                    text = if (state.hasPendingPhoto) {
                                        if (isArabic) "اختيار صورة أخرى" else "Choose Another"
                                    } else {
                                        if (isArabic) "اختيار / تغيير الصورة" else "Choose / Change Photo"
                                    },
                                )
                            }
                            if (state.hasPendingPhoto) {
                                TextButton(
                                    onClick = onClearPendingPhoto,
                                    enabled = !state.isSaving && !state.isUploadingImage,
                                    modifier = Modifier.minimumInteractiveComponentSize(),
                                ) {
                                    Text(
                                        text = if (isArabic) "إلغاء الصورة" else "Discard",
                                        color = MaterialTheme.colorScheme.error,
                                    )
                                }
                            }
                        }
                    }
                }

                OutlinedTextField(
                    value = state.fullName,
                    onValueChange = { onFieldChange(it, null, null, null, null) },
                    label = { Text(stringResource(R.string.field_full_name)) },
                    isError = state.fieldErrors["full_name"] != null,
                    supportingText = state.fieldErrors["full_name"]?.let { e -> { Text(e) } },
                    singleLine = true,
                    shape = MaterialTheme.shapes.small,
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("edit_profile_fullname_input"),
                )

                LtrOutlinedTextField(
                    value = state.email,
                    onValueChange = { onFieldChange(null, it, null, null, null) },
                    label = stringResource(R.string.field_email),
                    isError = state.fieldErrors["email"] != null,
                    supportingText = state.fieldErrors["email"],
                    keyboardType = KeyboardType.Email,
                    testTag = "edit_profile_email_input",
                )

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    LtrOutlinedTextField(
                        value = state.phoneCountryCode,
                        onValueChange = { onFieldChange(null, null, it, null, null) },
                        label = if (isArabic) "الرمز" else "Code",
                        keyboardType = KeyboardType.Phone,
                        modifier = Modifier.weight(0.32f),
                        testTag = "edit_profile_phone_code_input",
                    )
                    LtrOutlinedTextField(
                        value = state.phone,
                        onValueChange = { onFieldChange(null, null, null, it, null) },
                        label = stringResource(R.string.field_phone),
                        isError = state.fieldErrors["phone"] != null,
                        supportingText = state.fieldErrors["phone"],
                        keyboardType = KeyboardType.Phone,
                        modifier = Modifier.weight(0.68f),
                        testTag = "edit_profile_phone_input",
                    )
                }

                val editPassKeyboardType = if (state.registrationSettings.effectivePolicyCode() == "numeric") {
                    KeyboardType.NumberPassword
                } else {
                    KeyboardType.Password
                }

                PasswordOutlinedTextField(
                    value = state.newPassword,
                    onValueChange = { onFieldChange(null, null, null, null, it) },
                    label = if (isArabic) "كلمة مرور جديدة (اتركها فارغة لعدم التغيير)" else "New Password (leave blank to keep)",
                    isVisible = state.showNewPassword,
                    onToggleVisibility = onTogglePasswordVisibility,
                    isError = state.fieldErrors["password"] != null,
                    supportingText = state.fieldErrors["password"],
                    keyboardType = editPassKeyboardType,
                    onDone = onSave,
                    testTag = "edit_profile_password_input",
                )

                if (state.newPassword.isNotEmpty() || state.registrationSettings.isPolicyLoadedFromServer) {
                    PasswordPolicyRequirementsCard(
                        settings = state.registrationSettings,
                        password = state.newPassword,
                        isArabic = isArabic,
                        testTag = "edit_profile_password_policy_card",
                    )
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    OutlinedButton(
                        onClick = onBack,
                        modifier = Modifier
                            .weight(0.38f)
                            .minimumInteractiveComponentSize()
                            .testTag("edit_profile_cancel_button"),
                    ) {
                        Text(stringResource(R.string.cancel))
                    }
                    RihlaPrimaryButton(
                        text = stringResource(R.string.save),
                        onClick = onSave,
                        isLoading = state.isSaving,
                        modifier = Modifier.weight(0.62f),
                        testTag = "edit_profile_save_button",
                    )
                }
            }
        }
    }
}
