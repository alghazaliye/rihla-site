package com.example.ui.screens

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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Public
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.domain.model.AppLanguage
import com.example.domain.model.ThemeMode
import com.example.domain.model.TimezoneFormatter
import com.example.domain.model.TimezoneOption
import com.example.ui.components.RihlaLanguageControl
import com.example.ui.components.RihlaThemeModeControl
import com.example.ui.components.RihlaTopAppBar
import com.example.ui.components.UserAvatarCircle
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.SessionState

@Composable
fun SettingsScreen(
    sessionState: SessionState,
    language: AppLanguage,
    themeMode: ThemeMode,
    currentTimezone: String,
    availableTimezones: List<TimezoneOption>,
    isSavingTimezone: Boolean,
    timezoneMessage: String?,
    onSetThemeMode: (ThemeMode) -> Unit,
    onSetLanguage: (AppLanguage) -> Unit,
    onLoadTimezones: () -> Unit,
    onUpdateTimezone: (String) -> Unit,
    onOpenEditProfile: () -> Unit,
    onOpenLogin: () -> Unit,
    onBack: () -> Unit,
) {
    val isArabic = language == AppLanguage.ARABIC
    val semantic = LocalRihlaSemanticColors.current
    var showTimezoneDialog by remember { mutableStateOf(false) }

    val timezoneDisplay = remember(currentTimezone, availableTimezones, isArabic) {
        TimezoneFormatter.localizedDisplayById(currentTimezone, availableTimezones, isArabic)
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.settings_title),
                onBack = onBack,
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
                    .widthIn(max = 600.dp)
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 16.dp, vertical = 16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                // 1. Account Profile Editing
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(20.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    val user = (sessionState as? SessionState.Authenticated)?.user
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .minimumInteractiveComponentSize()
                            .clickable(
                                onClick = {
                                    if (user != null) onOpenEditProfile() else onOpenLogin()
                                },
                            )
                            .padding(16.dp)
                            .testTag("settings_edit_profile_row"),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(12.dp),
                    ) {
                        UserAvatarCircle(user = user, size = 54)
                        Column(
                            modifier = Modifier.weight(1f),
                            verticalArrangement = Arrangement.spacedBy(3.dp),
                        ) {
                            Text(
                                text = stringResource(R.string.edit_profile_title),
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                            )
                            Text(
                                text = if (user != null) {
                                    user.fullName.ifBlank { user.email }.ifBlank {
                                        if (isArabic) "تحديث الاسم والبريد والصورة الشخصية" else "Update name, email, and profile photo"
                                    }
                                } else {
                                    if (isArabic) "سجّل الدخول لتعديل بيانات حسابك" else "Sign in to edit your account details"
                                },
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                            )
                        }
                        Surface(
                            shape = RoundedCornerShape(50),
                            color = MaterialTheme.colorScheme.primaryContainer,
                        ) {
                            Icon(
                                imageVector = if (user != null) Icons.Filled.Edit else Icons.Filled.Person,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.onPrimaryContainer,
                                modifier = Modifier
                                    .padding(8.dp)
                                    .size(18.dp),
                            )
                        }
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                }

                // 2. App Appearance (Theme Mode)
                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("settings_theme_section"),
                    shape = RoundedCornerShape(20.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    RihlaThemeModeControl(
                        themeMode = themeMode,
                        isArabic = isArabic,
                        onSelectThemeMode = onSetThemeMode,
                        modifier = Modifier.padding(16.dp),
                        autoTestTag = "settings_theme_system",
                        lightTestTag = "settings_theme_light",
                        darkTestTag = "settings_theme_dark",
                    )
                }

                // 3. User Language
                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("settings_language_section"),
                    shape = RoundedCornerShape(20.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    RihlaLanguageControl(
                        language = language,
                        onSelectLanguage = onSetLanguage,
                        modifier = Modifier.padding(16.dp),
                        arabicTestTag = "settings_lang_ar",
                        englishTestTag = "settings_lang_en",
                    )
                }

                // 4. Timezone (Displayed in Arabic)
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(20.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    Column(modifier = Modifier.fillMaxWidth()) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .minimumInteractiveComponentSize()
                                .clickable {
                                    onLoadTimezones()
                                    showTimezoneDialog = true
                                }
                                .padding(16.dp)
                                .testTag("settings_timezone_row"),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(12.dp),
                        ) {
                            Surface(
                                shape = RoundedCornerShape(12.dp),
                                color = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.7f),
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.Public,
                                    contentDescription = null,
                                    tint = MaterialTheme.colorScheme.primary,
                                    modifier = Modifier
                                        .padding(10.dp)
                                        .size(22.dp),
                                )
                            }
                            Column(
                                modifier = Modifier.weight(1f),
                                verticalArrangement = Arrangement.spacedBy(2.dp),
                            ) {
                                Text(
                                    text = stringResource(R.string.timezone_setting),
                                    style = MaterialTheme.typography.titleSmall,
                                    fontWeight = FontWeight.Bold,
                                )
                                Text(
                                    text = timezoneDisplay,
                                    style = MaterialTheme.typography.bodyMedium,
                                    color = MaterialTheme.colorScheme.primary,
                                    fontWeight = FontWeight.Medium,
                                )
                            }
                            Icon(
                                imageVector = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }

                        timezoneMessage?.takeIf { it.isNotBlank() }?.let { msg ->
                            Surface(
                                shape = RoundedCornerShape(10.dp),
                                color = semantic.successContainer,
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(start = 16.dp, end = 16.dp, bottom = 14.dp),
                            ) {
                                Text(
                                    text = msg,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = semantic.success,
                                    fontWeight = FontWeight.Medium,
                                    modifier = Modifier.padding(10.dp),
                                )
                            }
                        }
                    }
                }

                Spacer(Modifier.height(12.dp))
            }
        }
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
internal fun TimezonePickerDialog(
    currentTimezone: String,
    availableTimezones: List<TimezoneOption>,
    isArabic: Boolean,
    isSaving: Boolean,
    onSelectTimezone: (String) -> Unit,
    onDismiss: () -> Unit,
) {
    val allOptions = remember(availableTimezones) {
        availableTimezones.ifEmpty { TimezoneFormatter.defaultTimezones() }
    }
    var searchQuery by remember { mutableStateOf("") }
    val filtered = remember(allOptions, searchQuery, isArabic) {
        val q = searchQuery.trim().lowercase()
        if (q.isBlank()) {
            allOptions
        } else {
            allOptions.filter { tz ->
                val displayAr = TimezoneFormatter.localizedDisplay(tz, isArabic = true).lowercase()
                val displayEn = TimezoneFormatter.localizedDisplay(tz, isArabic = false).lowercase()
                displayAr.contains(q) || displayEn.contains(q) || tz.ianaCode().lowercase().contains(q)
            }
        }
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = {
            Text(
                text = stringResource(R.string.timezone_setting),
                fontWeight = FontWeight.Bold,
            )
        },
        text = {
            Column(
                modifier = Modifier.fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                OutlinedTextField(
                    value = searchQuery,
                    onValueChange = { searchQuery = it },
                    placeholder = {
                        Text(if (isArabic) "ابحث عن المدينة أو المنطقة..." else "Search city or timezone...")
                    },
                    singleLine = true,
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("timezone_search_input"),
                )

                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(300.dp)
                        .verticalScroll(rememberScrollState()),
                ) {
                    if (filtered.isEmpty()) {
                        Text(
                            text = if (isArabic) "لا توجد مناطق زمنية مطابقة" else "No matching timezones",
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(vertical = 20.dp),
                        )
                    } else {
                        filtered.forEach { tz ->
                            val code = tz.ianaCode()
                            val isSelected = code.equals(currentTimezone, ignoreCase = true) ||
                                tz.id.equals(currentTimezone, ignoreCase = true)
                            val label = TimezoneFormatter.localizedName(code, isArabic)
                            val offsetText = tz.offsetNow.trim().let { if (it.isNotBlank()) "UTC$it" else "" }

                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .minimumInteractiveComponentSize()
                                    .clickable(enabled = !isSaving) {
                                        onSelectTimezone(code)
                                    }
                                    .padding(horizontal = 8.dp, vertical = 10.dp)
                                    .testTag("timezone_option_$code"),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Column(
                                    modifier = Modifier.weight(1f),
                                    verticalArrangement = Arrangement.spacedBy(2.dp),
                                ) {
                                    Text(
                                        text = label,
                                        style = MaterialTheme.typography.bodyMedium,
                                        fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Normal,
                                        color = if (isSelected) {
                                            MaterialTheme.colorScheme.primary
                                        } else {
                                            MaterialTheme.colorScheme.onSurface
                                        },
                                    )
                                    if (offsetText.isNotBlank()) {
                                        Text(
                                            text = offsetText,
                                            style = MaterialTheme.typography.labelSmall,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                                        )
                                    }
                                }
                                if (isSelected) {
                                    Spacer(Modifier.width(8.dp))
                                    Icon(
                                        imageVector = Icons.Filled.Check,
                                        contentDescription = null,
                                        tint = MaterialTheme.colorScheme.primary,
                                        modifier = Modifier.size(20.dp),
                                    )
                                }
                            }
                            HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.6f))
                        }
                    }
                }
            }
        },
        confirmButton = {
            TextButton(onClick = onDismiss) {
                Text(stringResource(R.string.close))
            }
        },
    )
}
