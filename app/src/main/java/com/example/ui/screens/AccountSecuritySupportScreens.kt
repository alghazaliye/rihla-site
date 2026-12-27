package com.example.ui.screens

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Badge
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.DeleteForever
import androidx.compose.material.icons.filled.Devices
import androidx.compose.material.icons.filled.History
import androidx.compose.material.icons.filled.Policy
import androidx.compose.material.icons.filled.SupportAgent
import androidx.compose.material.icons.filled.VerifiedUser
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
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.core.validation.Validators
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.CustomerSavedProfile
import com.example.domain.model.PassengerGender
import com.example.domain.model.UserProfile
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.RihlaDatePickerDialog
import com.example.ui.components.RihlaDatePickerMode
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.LtrOutlinedTextField
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.RihlaTopAppBar
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.AccountSecurityUiState
import com.example.ui.viewmodel.SupportCmsUiState

@Composable
fun CustomerSecurityScreen(
    securityState: AccountSecurityUiState,
    currentUser: UserProfile?,
    isArabic: Boolean,
    onLoadAll: () -> Unit,
    onUpdateCustomerProfile: ((CustomerSavedProfile) -> CustomerSavedProfile) -> Unit,
    onSaveCustomerProfile: () -> Unit,
    onRevokeSession: (String) -> Unit,
    onRevokeOtherSessions: () -> Unit,
    onRequestFieldVerification: (field: String, value: String) -> Unit,
    onBack: () -> Unit,
    onTrustCurrentDevice: () -> Unit = {},
    onUntrustDevice: (String) -> Unit = {},
) {
    val semantic = LocalRihlaSemanticColors.current
    val profile = securityState.customerProfile

    LaunchedEffect(Unit) {
        onLoadAll()
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.security_profile_title),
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
                    .widthIn(max = 640.dp)
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                // Email & Phone Verification status
                if (currentUser != null) {
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = MaterialTheme.shapes.large,
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    ) {
                        Column(
                            modifier = Modifier.padding(16.dp),
                            verticalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Icon(Icons.Filled.VerifiedUser, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                                Text(
                                    text = if (isArabic) "توثيق بيانات الاتصال" else "Contact Verification",
                                    style = MaterialTheme.typography.titleMedium,
                                    fontWeight = FontWeight.Bold,
                                )
                            }
                            VerificationStatusRow(
                                label = currentUser.email,
                                verified = currentUser.emailVerified,
                                isArabic = isArabic,
                                onVerify = { onRequestFieldVerification("email", currentUser.email) },
                                testTag = "verify_email_button",
                            )
                            if (currentUser.phone.isNotBlank()) {
                                VerificationStatusRow(
                                    label = "${currentUser.phoneCountryCode} ${currentUser.phone}".trim(),
                                    verified = currentUser.phoneVerified,
                                    isArabic = isArabic,
                                    onVerify = {
                                        onRequestFieldVerification(
                                            "phone",
                                            "${currentUser.phoneCountryCode}${currentUser.phone}",
                                        )
                                    },
                                    testTag = "verify_phone_button",
                                )
                            }
                        }
                    }
                }

                // Saved Traveler Profile (`auth/me/customer-profile`)
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.large,
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    Column(
                        modifier = Modifier.padding(16.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(Icons.Filled.Badge, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                            Text(
                                text = if (isArabic) "بيانات المسافر المحفوظة" else "Saved Traveler Profile",
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                            )
                        }
                        if (securityState.isLoadingCustomerProfile) {
                            LoadingSkeletonList(count = 1)
                        } else {
                            InlineErrorBanner(message = securityState.customerProfileError)
                            securityState.customerProfileMessage?.let { msg ->
                                Surface(
                                    shape = MaterialTheme.shapes.small,
                                    color = semantic.successContainer,
                                ) {
                                    Text(
                                        text = msg,
                                        color = semantic.success,
                                        style = MaterialTheme.typography.bodySmall,
                                        modifier = Modifier.padding(10.dp),
                                    )
                                }
                            }
                            OutlinedTextField(
                                value = profile.fullNameAr,
                                onValueChange = { v -> onUpdateCustomerProfile { it.copy(fullNameAr = v) } },
                                label = { Text(if (isArabic) "الاسم الكامل (عربي)" else "Full Name (Arabic)") },
                                singleLine = true,
                                modifier = Modifier.fillMaxWidth().testTag("saved_profile_name_ar"),
                            )
                            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                FilterChip(
                                    selected = profile.gender == PassengerGender.MALE,
                                    onClick = { onUpdateCustomerProfile { it.copy(gender = PassengerGender.MALE) } },
                                    label = { Text(if (isArabic) "ذكر" else "Male") },
                                )
                                FilterChip(
                                    selected = profile.gender == PassengerGender.FEMALE,
                                    onClick = { onUpdateCustomerProfile { it.copy(gender = PassengerGender.FEMALE) } },
                                    label = { Text(if (isArabic) "أنثى" else "Female") },
                                )
                            }
                            LtrOutlinedTextField(
                                value = profile.passportNumber,
                                onValueChange = { v -> onUpdateCustomerProfile { it.copy(passportNumber = v) } },
                                label = if (isArabic) "رقم الجواز / الهوية" else "Passport / ID Number",
                                testTag = "saved_profile_passport",
                            )
                            var savedProfileDateMode by remember { mutableStateOf<RihlaDatePickerMode?>(null) }
                            LtrOutlinedTextField(
                                value = profile.birthDate,
                                onValueChange = { v ->
                                    onUpdateCustomerProfile { it.copy(birthDate = Validators.normalizeAsciiDigits(v).replace('/', '-')) }
                                },
                                label = if (isArabic) "تاريخ الميلاد (YYYY-MM-DD)" else "Birth Date (YYYY-MM-DD)",
                                placeholder = "1995-04-12",
                                keyboardType = KeyboardType.Number,
                                trailingIcon = {
                                    IconButton(onClick = { savedProfileDateMode = RihlaDatePickerMode.BIRTH_DATE }) {
                                        Icon(
                                            Icons.Filled.CalendarMonth,
                                            contentDescription = if (isArabic) "اختر التاريخ" else "Pick date",
                                        )
                                    }
                                },
                                testTag = "saved_profile_birth_date",
                            )
                            OutlinedTextField(
                                value = profile.birthPlace,
                                onValueChange = { v -> onUpdateCustomerProfile { it.copy(birthPlace = v) } },
                                label = { Text(if (isArabic) "مكان الميلاد" else "Birth Place") },
                                singleLine = true,
                                modifier = Modifier.fillMaxWidth().testTag("saved_profile_birth_place"),
                            )
                            LtrOutlinedTextField(
                                value = profile.passportIssueDate,
                                onValueChange = { v ->
                                    onUpdateCustomerProfile { it.copy(passportIssueDate = Validators.normalizeAsciiDigits(v).replace('/', '-')) }
                                },
                                label = if (isArabic) "تاريخ إصدار الجواز (YYYY-MM-DD)" else "Passport Issue Date",
                                placeholder = "2022-01-10",
                                keyboardType = KeyboardType.Number,
                                trailingIcon = {
                                    IconButton(onClick = { savedProfileDateMode = RihlaDatePickerMode.PASSPORT_ISSUE_DATE }) {
                                        Icon(
                                            Icons.Filled.CalendarMonth,
                                            contentDescription = if (isArabic) "اختر التاريخ" else "Pick date",
                                        )
                                    }
                                },
                                testTag = "saved_profile_issue_date",
                            )
                            savedProfileDateMode?.let { mode ->
                                RihlaDatePickerDialog(
                                    title = when (mode) {
                                        RihlaDatePickerMode.BIRTH_DATE ->
                                            if (isArabic) "اختر تاريخ الميلاد" else "Select Birth Date"
                                        RihlaDatePickerMode.PASSPORT_ISSUE_DATE ->
                                            if (isArabic) "اختر تاريخ إصدار الجواز" else "Select Passport Issue Date"
                                    },
                                    initialDate = when (mode) {
                                        RihlaDatePickerMode.BIRTH_DATE -> profile.birthDate
                                        RihlaDatePickerMode.PASSPORT_ISSUE_DATE -> profile.passportIssueDate
                                    },
                                    mode = mode,
                                    isArabic = isArabic,
                                    darkWebsiteStyle = false,
                                    onDismiss = { savedProfileDateMode = null },
                                    onConfirm = { formatted ->
                                        onUpdateCustomerProfile {
                                            when (mode) {
                                                RihlaDatePickerMode.BIRTH_DATE -> it.copy(birthDate = formatted)
                                                RihlaDatePickerMode.PASSPORT_ISSUE_DATE -> it.copy(passportIssueDate = formatted)
                                            }
                                        }
                                        savedProfileDateMode = null
                                    },
                                )
                            }
                            OutlinedTextField(
                                value = profile.passportIssuePlace,
                                onValueChange = { v -> onUpdateCustomerProfile { it.copy(passportIssuePlace = v) } },
                                label = { Text(if (isArabic) "مكان إصدار الجواز" else "Passport Issue Place") },
                                singleLine = true,
                                modifier = Modifier.fillMaxWidth().testTag("saved_profile_issue_place"),
                            )
                            RihlaPrimaryButton(
                                text = stringResource(R.string.save),
                                onClick = onSaveCustomerProfile,
                                isLoading = securityState.isSavingCustomerProfile,
                                testTag = "save_customer_profile_button",
                            )
                        }
                    }
                }

                // Active Sessions (`auth/me/sessions`)
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.large,
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    Column(
                        modifier = Modifier.padding(16.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(Icons.Filled.Devices, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                            Text(
                                text = if (isArabic) "الأجهزة والجلسات النشطة" else "Active Sessions & Devices",
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                            )
                        }
                        InlineErrorBanner(message = securityState.sessionsError)
                        securityState.sessionsMessage?.let { msg ->
                            Surface(
                                shape = MaterialTheme.shapes.small,
                                color = semantic.successContainer,
                            ) {
                                Text(msg, color = semantic.success, style = MaterialTheme.typography.bodySmall, modifier = Modifier.padding(10.dp))
                            }
                        }
                        when {
                            securityState.isLoadingSessions -> LoadingSkeletonList(count = 1)
                            securityState.sessions.isEmpty() -> Text(
                                text = if (isArabic) "لا توجد جلسات نشطة معروضة." else "No active sessions returned.",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                            else -> {
                                securityState.sessions.forEach { session ->
                                    Surface(
                                        shape = MaterialTheme.shapes.small,
                                        color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.45f),
                                    ) {
                                        Row(
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .padding(10.dp),
                                            horizontalArrangement = Arrangement.SpaceBetween,
                                            verticalAlignment = Alignment.CenterVertically,
                                        ) {
                                            Column(modifier = Modifier.weight(1f)) {
                                                Text(
                                                    text = session.deviceName.ifBlank { if (isArabic) "جهاز غير معروف" else "Unknown Device" } +
                                                        if (session.isCurrent) (if (isArabic) " (الحالي)" else " (Current)") else "",
                                                    style = MaterialTheme.typography.bodyMedium,
                                                    fontWeight = FontWeight.SemiBold,
                                                )
                                                Text(
                                                    text = "${session.ipAddress} • ${session.lastActiveAt}",
                                                    style = MaterialTheme.typography.labelSmall,
                                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                                )
                                            }
                                            if (!session.isCurrent) {
                                                TextButton(
                                                    onClick = { onRevokeSession(session.id) },
                                                    enabled = securityState.revokingSessionId == null,
                                                    modifier = Modifier.testTag("revoke_session_${session.id}"),
                                                ) {
                                                    Icon(Icons.Filled.DeleteForever, contentDescription = null, tint = MaterialTheme.colorScheme.error, modifier = Modifier.size(18.dp))
                                                    Spacer(Modifier.width(4.dp))
                                                    Text(if (isArabic) "إنهاء" else "Revoke", color = MaterialTheme.colorScheme.error)
                                                }
                                            }
                                        }
                                    }
                                }
                                if (securityState.sessions.any { !it.isCurrent }) {
                                    OutlinedButton(
                                        onClick = onRevokeOtherSessions,
                                        enabled = !securityState.isRevokingOthers,
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .minimumInteractiveComponentSize()
                                            .testTag("revoke_other_sessions_button"),
                                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.error),
                                    ) {
                                        Text(
                                            text = if (isArabic) "تسجيل الخروج من جميع الأجهزة الأخرى" else "Sign Out Other Devices",
                                            color = MaterialTheme.colorScheme.error,
                                        )
                                    }
                                }
                            }
                        }
                    }
                }

                // Trusted Devices (`me/devices`)
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.large,
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    Column(
                        modifier = Modifier.padding(16.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Icon(Icons.Filled.VerifiedUser, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                                Text(
                                    text = stringResource(R.string.trusted_devices_title),
                                    style = MaterialTheme.typography.titleMedium,
                                    fontWeight = FontWeight.Bold,
                                )
                            }
                            OutlinedButton(
                                onClick = onTrustCurrentDevice,
                                enabled = securityState.deviceActionId == null,
                                modifier = Modifier
                                    .minimumInteractiveComponentSize()
                                    .testTag("trust_current_device_button"),
                            ) {
                                Text(if (isArabic) "توثيق هذا الجهاز" else "Trust Device")
                            }
                        }
                        InlineErrorBanner(message = securityState.devicesError)
                        securityState.devicesMessage?.let { msg ->
                            Surface(
                                shape = MaterialTheme.shapes.small,
                                color = semantic.successContainer,
                            ) {
                                Text(msg, color = semantic.success, style = MaterialTheme.typography.bodySmall, modifier = Modifier.padding(10.dp))
                            }
                        }
                        when {
                            securityState.isLoadingDevices -> LoadingSkeletonList(count = 1)
                            securityState.devices.isEmpty() -> Text(
                                text = if (isArabic) "لا توجد أجهزة مسجلة حتى الآن." else "No registered devices yet.",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                            else -> {
                                securityState.devices.forEach { device ->
                                    Surface(
                                        shape = MaterialTheme.shapes.small,
                                        color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.45f),
                                    ) {
                                        Row(
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .padding(10.dp),
                                            horizontalArrangement = Arrangement.SpaceBetween,
                                            verticalAlignment = Alignment.CenterVertically,
                                        ) {
                                            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                                                Text(
                                                    text = device.deviceName.ifBlank { device.deviceIdentifier },
                                                    style = MaterialTheme.typography.bodyMedium,
                                                    fontWeight = FontWeight.SemiBold,
                                                )
                                                Text(
                                                    text = listOfNotNull(
                                                        device.platform.takeIf { it.isNotBlank() },
                                                        device.lastSeenAt?.takeIf { it.isNotBlank() },
                                                    ).joinToString(" • ").ifBlank { device.lastIpAddress },
                                                    style = MaterialTheme.typography.labelSmall,
                                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                                )
                                                val statusText = when {
                                                    device.blocked -> if (isArabic) "محظور" else "Blocked"
                                                    device.expired -> if (isArabic) "منتهي الصلاحية" else "Expired"
                                                    device.isTrusted -> if (isArabic) "موثوق" else "Trusted"
                                                    else -> if (isArabic) "غير موثوق" else "Untrusted"
                                                }
                                                Text(
                                                    text = statusText,
                                                    style = MaterialTheme.typography.labelSmall,
                                                    color = if (device.isTrusted && !device.blocked && !device.expired) semantic.success else MaterialTheme.colorScheme.onSurfaceVariant,
                                                    fontWeight = FontWeight.Bold,
                                                )
                                            }
                                            if (device.isTrusted && !device.blocked) {
                                                TextButton(
                                                    onClick = { onUntrustDevice(device.deviceIdentifier) },
                                                    enabled = securityState.deviceActionId == null,
                                                    modifier = Modifier.testTag("untrust_device_${device.deviceIdentifier}"),
                                                ) {
                                                    Text(
                                                        if (isArabic) "إلغاء الوثوق" else "Untrust",
                                                        color = MaterialTheme.colorScheme.error,
                                                    )
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Activity Log (`auth/me/activity`)
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.large,
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    Column(
                        modifier = Modifier.padding(16.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(Icons.Filled.History, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                            Text(
                                text = if (isArabic) "سجل نشاط الحساب" else "Account Activity Log",
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                            )
                        }
                        when {
                            securityState.isLoadingActivity -> LoadingSkeletonList(count = 1)
                            securityState.activity.isEmpty() -> Text(
                                text = if (isArabic) "لا توجد أنشطة مسجلة بعد." else "No activity recorded yet.",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                            else -> {
                                securityState.activity.take(15).forEach { act ->
                                    Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                                        Text(act.description.ifBlank { act.action }, style = MaterialTheme.typography.bodySmall, fontWeight = FontWeight.SemiBold)
                                        Text("${act.createdAt} • ${act.ipAddress}", style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                    }
                                    HorizontalDivider()
                                }
                            }
                        }
                    }
                }
                Spacer(Modifier.height(16.dp))
            }
        }
    }
}

@Composable
private fun VerificationStatusRow(
    label: String,
    verified: Boolean,
    isArabic: Boolean,
    onVerify: () -> Unit,
    testTag: String,
) {
    val semantic = LocalRihlaSemanticColors.current
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            text = label,
            style = MaterialTheme.typography.bodyMedium,
            modifier = Modifier.weight(1f),
        )
        if (verified) {
            Surface(
                shape = RoundedCornerShape(50),
                color = semantic.successContainer,
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp),
                ) {
                    Icon(Icons.Filled.CheckCircle, contentDescription = null, tint = semantic.success, modifier = Modifier.size(14.dp))
                    Text(
                        text = if (isArabic) "موثّق" else "Verified",
                        style = MaterialTheme.typography.labelSmall,
                        color = semantic.success,
                        fontWeight = FontWeight.Bold,
                    )
                }
            }
        } else {
            OutlinedButton(
                onClick = onVerify,
                modifier = Modifier
                    .minimumInteractiveComponentSize()
                    .testTag(testTag),
            ) {
                Text(if (isArabic) "توثيق الآن" else "Verify")
            }
        }
    }
}

@Composable
fun SupportHelpScreen(
    supportState: SupportCmsUiState,
    currentUser: UserProfile?,
    isArabic: Boolean,
    onLoadSupport: () -> Unit,
    onOpenCmsPage: (String) -> Unit,
    onCloseCmsPage: () -> Unit,
    onSendMessage: (name: String, email: String, phone: String?, subject: String, message: String) -> Unit,
    onBack: () -> Unit,
    appSettings: AndroidAppSettings = AndroidAppSettings(),
    onOpenUrl: (String) -> Unit = {},
) {
    val context = LocalContext.current
    val semantic = LocalRihlaSemanticColors.current
    var name by remember(currentUser?.fullName) { mutableStateOf(currentUser?.fullName.orEmpty()) }
    var email by remember(currentUser?.email) { mutableStateOf(currentUser?.email.orEmpty()) }
    var phone by remember(currentUser?.phone) { mutableStateOf(currentUser?.phone.orEmpty()) }
    var subject by remember { mutableStateOf("") }
    var message by remember { mutableStateOf("") }

    LaunchedEffect(Unit) {
        onLoadSupport()
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.support_help_title),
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
                    .widthIn(max = 640.dp)
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                // Contact channels (`contact-channels` + `settings/android-app` support contact)
                val showSupportEmail = appSettings.supportEmail.isNotBlank() &&
                    supportState.contactChannels.none { it.value.equals(appSettings.supportEmail, ignoreCase = true) }
                val showSupportPhone = appSettings.supportPhone.isNotBlank() &&
                    supportState.contactChannels.none { it.value.equals(appSettings.supportPhone, ignoreCase = true) }
                if (appSettings.showSupportContact &&
                    (supportState.contactChannels.isNotEmpty() || showSupportEmail || showSupportPhone)
                ) {
                    Card(
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("support_contact_channels_card"),
                        shape = MaterialTheme.shapes.large,
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    ) {
                        Column(
                            modifier = Modifier.padding(16.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Icon(Icons.Filled.SupportAgent, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                                Text(
                                    text = if (isArabic) "قنوات التواصل المباشر" else "Direct Contact Channels",
                                    style = MaterialTheme.typography.titleMedium,
                                    fontWeight = FontWeight.Bold,
                                )
                            }
                            if (showSupportPhone) {
                                Surface(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clickable {
                                            runCatching {
                                                context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("tel:${appSettings.supportPhone}")))
                                            }
                                        }
                                        .testTag("support_settings_phone"),
                                    shape = MaterialTheme.shapes.small,
                                    color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f),
                                ) {
                                    Row(
                                        modifier = Modifier.padding(12.dp),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Column {
                                            Text(if (isArabic) "هاتف الدعم" else "Support Phone", style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
                                            Text(appSettings.supportPhone, style = MaterialTheme.typography.bodySmall)
                                        }
                                        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, contentDescription = null)
                                    }
                                }
                            }
                            if (showSupportEmail) {
                                Surface(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clickable {
                                            runCatching {
                                                context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("mailto:${appSettings.supportEmail}")))
                                            }
                                        }
                                        .testTag("support_settings_email"),
                                    shape = MaterialTheme.shapes.small,
                                    color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f),
                                ) {
                                    Row(
                                        modifier = Modifier.padding(12.dp),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Column {
                                            Text(if (isArabic) "البريد الإلكتروني للدعم" else "Support Email", style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
                                            Text(appSettings.supportEmail, style = MaterialTheme.typography.bodySmall)
                                        }
                                        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, contentDescription = null)
                                    }
                                }
                            }
                            supportState.contactChannels.forEach { ch ->
                                Surface(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clickable {
                                            val uri = when {
                                                ch.type.equals("phone", true) -> Uri.parse("tel:${ch.value}")
                                                ch.type.equals("email", true) -> Uri.parse("mailto:${ch.value}")
                                                else -> Uri.parse(ch.value)
                                            }
                                            runCatching { context.startActivity(Intent(Intent.ACTION_VIEW, uri)) }
                                        },
                                    shape = MaterialTheme.shapes.small,
                                    color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f),
                                ) {
                                    Row(
                                        modifier = Modifier.padding(12.dp),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Column {
                                            Text(ch.label.ifBlank { ch.type }, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
                                            Text(ch.value, style = MaterialTheme.typography.bodySmall)
                                        }
                                        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, contentDescription = null)
                                    }
                                }
                            }
                        }
                    }
                }

                // CMS Contact Branches (`cms/contact-branches`)
                if (supportState.contactBranches.isNotEmpty()) {
                    Card(
                        modifier = Modifier.fillMaxWidth().testTag("support_branches_card"),
                        shape = MaterialTheme.shapes.large,
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    ) {
                        Column(
                            modifier = Modifier.padding(16.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Text(
                                text = if (isArabic) "فروعنا ومكاتب الخدمة" else "Service Branches",
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                            )
                            supportState.contactBranches.forEach { branch ->
                                Surface(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .then(
                                            when {
                                                branch.phone.isNotBlank() -> Modifier.clickable {
                                                    runCatching { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("tel:${branch.phone}"))) }
                                                }
                                                !branch.mapUrl.isNullOrBlank() -> Modifier.clickable {
                                                    runCatching { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(branch.mapUrl))) }
                                                }
                                                else -> Modifier
                                            },
                                        ),
                                    shape = MaterialTheme.shapes.small,
                                    color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.45f),
                                ) {
                                    Column(
                                        modifier = Modifier.padding(12.dp),
                                        verticalArrangement = Arrangement.spacedBy(2.dp),
                                    ) {
                                        Text(
                                            text = listOf(branch.name, branch.city).filter { it.isNotBlank() }.joinToString(" • "),
                                            style = MaterialTheme.typography.labelLarge,
                                            fontWeight = FontWeight.Bold,
                                        )
                                        if (branch.address.isNotBlank()) {
                                            Text(branch.address, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                        }
                                        if (branch.phone.isNotBlank()) {
                                            Text(branch.phone, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.primary)
                                        }
                                        if (branch.workingHours.isNotBlank()) {
                                            Text(branch.workingHours, style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Contact Support Form (`POST contact-messages`)
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.large,
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    Column(
                        modifier = Modifier.padding(16.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        Text(
                            text = if (isArabic) "إرسال رسالة للدعم الفني" else "Send Support Message",
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold,
                        )
                        InlineErrorBanner(message = supportState.contactError)
                        supportState.contactSuccessMessage?.let { msg ->
                            Surface(
                                shape = MaterialTheme.shapes.small,
                                color = semantic.successContainer,
                            ) {
                                Text(msg, color = semantic.success, style = MaterialTheme.typography.bodySmall, modifier = Modifier.padding(10.dp))
                            }
                        }
                        OutlinedTextField(
                            value = name,
                            onValueChange = { name = it },
                            label = { Text(stringResource(R.string.field_full_name)) },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth().testTag("support_name_input"),
                        )
                        LtrOutlinedTextField(
                            value = email,
                            onValueChange = { email = it },
                            label = stringResource(R.string.field_email),
                            keyboardType = KeyboardType.Email,
                            testTag = "support_email_input",
                        )
                        LtrOutlinedTextField(
                            value = phone,
                            onValueChange = { phone = it },
                            label = stringResource(R.string.field_phone),
                            keyboardType = KeyboardType.Phone,
                            testTag = "support_phone_input",
                        )
                        OutlinedTextField(
                            value = subject,
                            onValueChange = { subject = it },
                            label = { Text(if (isArabic) "الموضوع" else "Subject") },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth().testTag("support_subject_input"),
                        )
                        OutlinedTextField(
                            value = message,
                            onValueChange = { message = it },
                            label = { Text(if (isArabic) "الرسالة" else "Message") },
                            minLines = 3,
                            modifier = Modifier.fillMaxWidth().testTag("support_message_input"),
                        )
                        RihlaPrimaryButton(
                            text = if (isArabic) "إرسال الرسالة" else "Send Message",
                            onClick = { onSendMessage(name, email, phone.ifBlank { null }, subject, message) },
                            isLoading = supportState.isSendingContactMessage,
                            testTag = "support_send_button",
                        )
                    }
                }

                // CMS Information Pages (`cms/pages`, `cms/pages/{slug}`)
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.large,
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    Column(
                        modifier = Modifier.padding(16.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(Icons.Filled.Policy, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                            Text(
                                text = if (isArabic) "السياسات والمعلومات" else "Policies & Help Pages",
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                            )
                        }
                        val privacyUrl = appSettings.privacyUrl?.takeIf { it.isNotBlank() }
                        val termsUrl = appSettings.termsUrl?.takeIf { it.isNotBlank() }
                        if (privacyUrl != null) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .minimumInteractiveComponentSize()
                                    .clickable { onOpenUrl(privacyUrl) }
                                    .padding(vertical = 8.dp)
                                    .testTag("support_privacy_url_link"),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Text(
                                    text = if (isArabic) "سياسة الخصوصية" else "Privacy Policy",
                                    style = MaterialTheme.typography.bodyLarge,
                                    fontWeight = FontWeight.SemiBold,
                                )
                                Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, contentDescription = null)
                            }
                            HorizontalDivider()
                        }
                        if (termsUrl != null) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .minimumInteractiveComponentSize()
                                    .clickable { onOpenUrl(termsUrl) }
                                    .padding(vertical = 8.dp)
                                    .testTag("support_terms_url_link"),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Text(
                                    text = if (isArabic) "الشروط والأحكام" else "Terms of Service",
                                    style = MaterialTheme.typography.bodyLarge,
                                    fontWeight = FontWeight.SemiBold,
                                )
                                Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, contentDescription = null)
                            }
                            HorizontalDivider()
                        }
                        when {
                            supportState.isLoadingPages -> LoadingSkeletonList(count = 2)
                            supportState.cmsPages.isEmpty() && privacyUrl == null && termsUrl == null -> Text(
                                text = if (isArabic) "لا توجد صفحات معلومات متاحة حاليًا." else "No information pages available.",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                            else -> {
                                supportState.cmsPages.forEach { page ->
                                    Row(
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .minimumInteractiveComponentSize()
                                            .clickable { onOpenCmsPage(page.slug) }
                                            .padding(vertical = 8.dp)
                                            .testTag("cms_page_${page.slug}"),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Column(modifier = Modifier.weight(1f)) {
                                            Text(page.title, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                                            if (page.excerpt.isNotBlank()) {
                                                Text(page.excerpt, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                            }
                                        }
                                        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, contentDescription = null)
                                    }
                                    HorizontalDivider()
                                }
                            }
                        }
                    }
                }
                Spacer(Modifier.height(16.dp))
            }
        }
    }

    val selectedPage = supportState.selectedPage
    if (selectedPage != null) {
        AlertDialog(
            onDismissRequest = onCloseCmsPage,
            title = { Text(selectedPage.title) },
            text = {
                Column(modifier = Modifier.verticalScroll(rememberScrollState())) {
                    Text(
                        text = android.text.Html.fromHtml(selectedPage.content, android.text.Html.FROM_HTML_MODE_COMPACT).toString().trim(),
                        style = MaterialTheme.typography.bodyMedium,
                    )
                }
            },
            confirmButton = {
                TextButton(onClick = onCloseCmsPage) {
                    Text(stringResource(R.string.close))
                }
            },
        )
    }
}
