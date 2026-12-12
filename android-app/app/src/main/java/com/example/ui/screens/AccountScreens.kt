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
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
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
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ExitToApp
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.BrightnessMedium
import androidx.compose.material.icons.filled.CameraAlt
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Language
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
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
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import coil.compose.AsyncImage
import com.example.R
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppNotification
import com.example.domain.model.BackendConfigStatus
import com.example.domain.model.ThemeMode
import com.example.domain.model.UserProfile
import com.example.ui.components.BackendStatusNoticeBanner
import com.example.ui.components.EmptyStateCard
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.LtrOutlinedTextField
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.PasswordOutlinedTextField
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.RihlaTopAppBar
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.EditProfileUiState
import com.example.ui.viewmodel.NotificationsUiState
import com.example.ui.viewmodel.SessionState

@OptIn(ExperimentalLayoutApi::class)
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
) {
    val isArabic = language == AppLanguage.ARABIC
    var showLogoutDialog by remember { mutableStateOf(false) }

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
            Text(
                text = stringResource(R.string.account_title),
                style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.Bold,
            )

            BackendStatusNoticeBanner(status = backendStatus)

            when (sessionState) {
                is SessionState.Authenticated -> {
                    val user = sessionState.user
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = MaterialTheme.shapes.large,
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    ) {
                        Row(
                            modifier = Modifier.padding(16.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(14.dp),
                        ) {
                            if (!user.profileImageUrl.isNullOrBlank()) {
                                AsyncImage(
                                    model = user.profileImageUrl,
                                    contentDescription = null,
                                    modifier = Modifier
                                        .size(60.dp)
                                        .clip(CircleShape),
                                    contentScale = ContentScale.Crop,
                                )
                            } else {
                                Box(
                                    modifier = Modifier
                                        .size(60.dp)
                                        .clip(CircleShape)
                                        .background(MaterialTheme.colorScheme.primaryContainer),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    Icon(
                                        Icons.Filled.Person,
                                        contentDescription = null,
                                        tint = MaterialTheme.colorScheme.primary,
                                        modifier = Modifier.size(30.dp),
                                    )
                                }
                            }
                            Column(modifier = Modifier.weight(1f)) {
                                Text(user.fullName, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                                Text(user.email, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                if (user.phone.isNotBlank()) {
                                    Text(
                                        text = "${user.phoneCountryCode} ${user.phone}".trim(),
                                        style = MaterialTheme.typography.bodySmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    )
                                }
                            }
                        }
                    }

                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = MaterialTheme.shapes.large,
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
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
                                icon = Icons.Filled.Notifications,
                                title = stringResource(R.string.notifications_title),
                                onClick = onOpenNotifications,
                                testTag = "account_notifications_row",
                            )
                        }
                    }
                }
                else -> {
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = MaterialTheme.shapes.large,
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    ) {
                        Column(
                            modifier = Modifier.padding(18.dp),
                            verticalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            Text(
                                text = if (isArabic) "أنت تتصفح كزائر" else "Browsing as Guest",
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                            )
                            Text(
                                text = if (isArabic) {
                                    "سجّل الدخول أو أنشئ حسابًا جديدًا لإدارة ملفك الشخصي وحجوزاتك."
                                } else {
                                    "Sign in or create an account to manage your profile and bookings."
                                },
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                            RihlaPrimaryButton(
                                text = stringResource(R.string.action_login),
                                onClick = onOpenLogin,
                                testTag = "account_login_button",
                            )
                        }
                    }
                }
            }

            // Theme Mode setting (Light / Dark / System — persisted in DataStore)
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = MaterialTheme.shapes.large,
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
            ) {
                Column(
                    modifier = Modifier.padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Icon(Icons.Filled.BrightnessMedium, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                        Text(
                            text = if (isArabic) "المظهر" else "Appearance",
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold,
                        )
                    }
                    FlowRow(
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        FilterChip(
                            selected = themeMode == ThemeMode.LIGHT,
                            onClick = { onSetThemeMode(ThemeMode.LIGHT) },
                            label = { Text(if (isArabic) "فاتح" else "Light") },
                            modifier = Modifier.testTag("theme_light_chip"),
                        )
                        FilterChip(
                            selected = themeMode == ThemeMode.DARK,
                            onClick = { onSetThemeMode(ThemeMode.DARK) },
                            label = { Text(if (isArabic) "داكن" else "Dark") },
                            modifier = Modifier.testTag("theme_dark_chip"),
                        )
                        FilterChip(
                            selected = themeMode == ThemeMode.SYSTEM,
                            onClick = { onSetThemeMode(ThemeMode.SYSTEM) },
                            label = { Text(if (isArabic) "حسب النظام" else "System") },
                            modifier = Modifier.testTag("theme_system_chip"),
                        )
                    }
                }
            }

            // Language setting (RTL Arabic default / LTR English)
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = MaterialTheme.shapes.large,
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
            ) {
                Column(
                    modifier = Modifier.padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Icon(Icons.Filled.Language, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                        Text(
                            text = stringResource(R.string.language_setting),
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold,
                        )
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        FilterChip(
                            selected = language == AppLanguage.ARABIC,
                            onClick = { onSetLanguage(AppLanguage.ARABIC) },
                            label = { Text(stringResource(R.string.language_ar)) },
                            modifier = Modifier.testTag("lang_arabic_chip"),
                        )
                        FilterChip(
                            selected = language == AppLanguage.ENGLISH,
                            onClick = { onSetLanguage(AppLanguage.ENGLISH) },
                            label = { Text(stringResource(R.string.language_en)) },
                            modifier = Modifier.testTag("lang_english_chip"),
                        )
                    }
                }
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
}

@Composable
private fun AccountMenuRow(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    title: String,
    onClick: () -> Unit,
    testTag: String,
) {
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
        Icon(
            Icons.AutoMirrored.Filled.KeyboardArrowRight,
            contentDescription = null,
            tint = MaterialTheme.colorScheme.onSurfaceVariant,
        )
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

                PasswordOutlinedTextField(
                    value = state.newPassword,
                    onValueChange = { onFieldChange(null, null, null, null, it) },
                    label = if (isArabic) "كلمة مرور جديدة (اتركها فارغة لعدم التغيير)" else "New Password (leave blank to keep)",
                    isVisible = state.showNewPassword,
                    onToggleVisibility = onTogglePasswordVisibility,
                    isError = state.fieldErrors["password"] != null,
                    supportingText = state.fieldErrors["password"],
                    onDone = onSave,
                    testTag = "edit_profile_password_input",
                )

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

@Composable
fun NotificationsScreen(
    state: NotificationsUiState,
    isArabic: Boolean,
    onLoad: () -> Unit,
    onMarkRead: (String) -> Unit,
    onBack: () -> Unit,
) {
    var openedNotification by remember { mutableStateOf<AppNotification?>(null) }

    LaunchedEffect(Unit) {
        onLoad()
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.notifications_title),
                onBack = onBack,
                actions = {
                    IconButton(
                        onClick = onLoad,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("notifications_refresh_button"),
                    ) {
                        Icon(Icons.Filled.Refresh, contentDescription = stringResource(R.string.cd_refresh))
                    }
                },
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
                    .padding(16.dp),
            ) {
                when {
                    state.isLoading -> LoadingSkeletonList(count = 3)
                    state.error != null -> NetworkErrorState(
                        message = state.error,
                        onRetry = onLoad,
                    )
                    state.items.isEmpty() -> EmptyStateCard(
                        title = if (isArabic) "لا توجد إشعارات" else "No notifications",
                        subtitle = if (isArabic) "ستظهر هنا تنبيهات الحجوزات والرحلات." else "Booking and trip alerts will appear here.",
                    )
                    else -> {
                        LazyColumn(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            items(state.items, key = { it.id }) { item ->
                                Card(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clickable {
                                            openedNotification = item
                                            if (!item.isRead) onMarkRead(item.id)
                                        },
                                    colors = CardDefaults.cardColors(
                                        containerColor = if (item.isRead) {
                                            MaterialTheme.colorScheme.surface
                                        } else {
                                            MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.45f)
                                        },
                                    ),
                                ) {
                                    Row(
                                        modifier = Modifier.padding(14.dp),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Column(
                                            modifier = Modifier.weight(1f),
                                            verticalArrangement = Arrangement.spacedBy(4.dp),
                                        ) {
                                            Text(item.title, style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.Bold)
                                            Text(item.body, style = MaterialTheme.typography.bodyMedium)
                                            Text(
                                                text = item.createdAt,
                                                style = MaterialTheme.typography.labelSmall,
                                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                            )
                                        }
                                        TextButton(
                                            onClick = {
                                                openedNotification = item
                                                if (!item.isRead) onMarkRead(item.id)
                                            },
                                            modifier = Modifier.minimumInteractiveComponentSize(),
                                        ) {
                                            Text(if (isArabic) "فتح الإشعار" else "Open")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    openedNotification?.let { item ->
        AlertDialog(
            onDismissRequest = { openedNotification = null },
            title = { Text(item.title) },
            text = { Text(item.body) },
            confirmButton = {
                TextButton(onClick = { openedNotification = null }) {
                    Text(stringResource(R.string.close))
                }
            },
        )
    }
}
