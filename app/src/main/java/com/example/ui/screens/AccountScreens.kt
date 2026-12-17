package com.example.ui.screens

import android.provider.OpenableColumns
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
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
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ExitToApp
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.CameraAlt
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Menu
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.People
import androidx.compose.material.icons.filled.PersonAdd
import androidx.compose.material.icons.filled.Public
import androidx.compose.material.icons.filled.QrCode2
import androidx.compose.material.icons.filled.Security
import androidx.compose.material.icons.filled.SupportAgent
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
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
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.R
import com.example.domain.model.AppLanguage
import com.example.domain.model.BackendConfigStatus
import com.example.domain.model.ThemeMode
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
                    AccountMenuRow(
                        icon = Icons.Filled.Public,
                        title = "${stringResource(R.string.timezone_setting)}: $currentTimezone",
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
        val options = availableTimezones.ifEmpty {
            listOf(
                com.example.domain.model.TimezoneOption("Asia/Riyadh", "الرياض (Asia/Riyadh)", "+03:00"),
                com.example.domain.model.TimezoneOption("Asia/Aden", "عدن / صنعاء (Asia/Aden)", "+03:00"),
                com.example.domain.model.TimezoneOption("Asia/Dubai", "دبي (Asia/Dubai)", "+04:00"),
                com.example.domain.model.TimezoneOption("Africa/Cairo", "القاهرة (Africa/Cairo)", "+02:00"),
                com.example.domain.model.TimezoneOption("UTC", "UTC", "+00:00"),
            )
        }
        AlertDialog(
            onDismissRequest = { showTimezoneDialog = false },
            title = { Text(stringResource(R.string.timezone_setting)) },
            text = {
                Column(
                    modifier = Modifier.verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(4.dp),
                ) {
                    options.forEach { tz ->
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .minimumInteractiveComponentSize()
                                .clickable(enabled = !isSavingTimezone) {
                                    onUpdateTimezone(tz.id)
                                    showTimezoneDialog = false
                                }
                                .padding(horizontal = 8.dp, vertical = 10.dp)
                                .testTag("timezone_option_${tz.id}"),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Text(
                                text = tz.name.ifBlank { tz.id },
                                style = MaterialTheme.typography.bodyMedium,
                                fontWeight = if (tz.id == currentTimezone) FontWeight.Bold else FontWeight.Normal,
                                color = if (tz.id == currentTimezone) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurface,
                                modifier = Modifier.weight(1f),
                            )
                            if (tz.offsetNow.isNotBlank()) {
                                Text(
                                    text = tz.offsetNow,
                                    style = MaterialTheme.typography.labelSmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                )
                            }
                        }
                        HorizontalDivider()
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showTimezoneDialog = false }) {
                    Text(stringResource(R.string.close))
                }
            },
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
    onUploadPhoto: (ByteArray, String, String) -> Unit,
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
                onUploadPhoto(bytes, fileName, mimeType)
            }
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

                OutlinedButton(
                    onClick = {
                        photoPickerLauncher.launch(
                            PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                        )
                    },
                    enabled = !state.isUploadingImage,
                    modifier = Modifier
                        .fillMaxWidth()
                        .minimumInteractiveComponentSize()
                        .testTag("edit_profile_photo_button"),
                ) {
                    Icon(Icons.Filled.CameraAlt, contentDescription = null)
                    Spacer(Modifier.width(8.dp))
                    Text(
                        if (isArabic) "تغيير الصورة" else "Change Photo",
                    )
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
