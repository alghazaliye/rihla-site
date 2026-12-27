package com.example.ui.screens

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowDropDown
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilterChip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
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
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.domain.model.BackendConfigStatus
import com.example.domain.model.OtpChallenge
import com.example.domain.model.OtpPurpose
import com.example.domain.model.UserProfile
import com.example.ui.components.BackendStatusNoticeBanner
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.LtrOutlinedTextField
import com.example.ui.components.PasswordOutlinedTextField
import com.example.ui.components.PasswordPolicyRequirementsCard
import com.example.ui.components.RihlaBrandMark
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.RihlaTopAppBar
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.AuthViewModel
import com.example.ui.viewmodel.ForgotPasswordUiState
import com.example.ui.viewmodel.LoginUiState
import com.example.ui.viewmodel.OtpUiState
import com.example.ui.viewmodel.RegisterUiState
import com.example.ui.viewmodel.ResetPasswordUiState

@Composable
fun LoginScreen(
    state: LoginUiState,
    backendStatus: BackendConfigStatus,
    sessionExpiredNotice: String?,
    isArabic: Boolean,
    onIdentifierChange: (String) -> Unit,
    onPasswordChange: (String) -> Unit,
    onTogglePassword: () -> Unit,
    onSubmitLogin: () -> Unit,
    onLoginWithOtp: () -> Unit,
    onNavigateToRegister: () -> Unit,
    onNavigateToForgotPassword: () -> Unit,
    onBrowseAsGuest: () -> Unit,
    onBack: (() -> Unit)? = null,
    allowGuestBrowsing: Boolean = true,
) {
    Scaffold(
        topBar = {
            if (onBack != null) {
                RihlaTopAppBar(title = stringResource(R.string.action_login), onBack = onBack)
            }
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
                    .padding(horizontal = 20.dp, vertical = 20.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                RihlaBrandMark(compact = false)

                BackendStatusNoticeBanner(status = backendStatus)

                if (!sessionExpiredNotice.isNullOrBlank()) {
                    InlineErrorBanner(message = sessionExpiredNotice)
                }

                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.large,
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    elevation = CardDefaults.cardElevation(defaultElevation = 1.dp),
                ) {
                    Column(
                        modifier = Modifier.padding(20.dp),
                        verticalArrangement = Arrangement.spacedBy(14.dp),
                    ) {
                        Text(
                            text = stringResource(R.string.login_welcome),
                            style = MaterialTheme.typography.headlineSmall,
                            color = MaterialTheme.colorScheme.onSurface,
                        )
                        Text(
                            text = stringResource(R.string.login_subtitle),
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )

                        InlineErrorBanner(message = state.bannerError)

                        LtrOutlinedTextField(
                            value = state.identifier,
                            onValueChange = onIdentifierChange,
                            label = stringResource(R.string.field_email_or_username),
                            isError = state.identifierError != null,
                            supportingText = state.identifierError,
                            keyboardType = KeyboardType.Email,
                            imeAction = ImeAction.Next,
                            testTag = "login_identifier_input",
                        )

                        PasswordOutlinedTextField(
                            value = state.password,
                            onValueChange = onPasswordChange,
                            label = stringResource(R.string.field_password),
                            isVisible = state.isPasswordVisible,
                            onToggleVisibility = onTogglePassword,
                            isError = state.passwordError != null,
                            supportingText = state.passwordError,
                            onDone = onSubmitLogin,
                            testTag = "login_password_input",
                        )

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.End,
                        ) {
                            TextButton(
                                onClick = onNavigateToForgotPassword,
                                modifier = Modifier
                                    .minimumInteractiveComponentSize()
                                    .testTag("forgot_password_link"),
                            ) {
                                Text(stringResource(R.string.action_forgot_password))
                            }
                        }

                        RihlaPrimaryButton(
                            text = stringResource(R.string.action_login),
                            onClick = onSubmitLogin,
                            isLoading = state.isLoading,
                            testTag = "login_submit_button",
                        )

                        OutlinedButton(
                            onClick = onLoginWithOtp,
                            enabled = !state.isLoading,
                            modifier = Modifier
                                .fillMaxWidth()
                                .minimumInteractiveComponentSize()
                                .testTag("login_otp_button"),
                            shape = MaterialTheme.shapes.medium,
                        ) {
                            Text(stringResource(R.string.action_login_otp))
                        }
                    }
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.Center,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        text = if (isArabic) "ليس لديك حساب؟" else "New to Rihla?",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                    TextButton(
                        onClick = onNavigateToRegister,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("create_account_link"),
                    ) {
                        Text(stringResource(R.string.action_create_account), fontWeight = FontWeight.Bold)
                    }
                }

                if (allowGuestBrowsing) {
                    HorizontalDivider()

                    TextButton(
                        onClick = onBrowseAsGuest,
                        modifier = Modifier
                            .align(Alignment.CenterHorizontally)
                            .minimumInteractiveComponentSize()
                            .testTag("browse_guest_button"),
                    ) {
                        Text(stringResource(R.string.action_browse_as_guest))
                    }
                }
            }
        }
    }
}

@Composable
fun RegisterScreen(
    state: RegisterUiState,
    backendStatus: BackendConfigStatus,
    isArabic: Boolean,
    authViewModel: AuthViewModel,
    onAuthenticated: (UserProfile?) -> Unit,
    onOtpRequired: (OtpChallenge) -> Unit,
    onNavigateToLogin: () -> Unit,
    onBack: () -> Unit,
) {
    var countryMenuExpanded by remember { mutableStateOf(false) }
    var cityMenuExpanded by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        authViewModel.loadRegistrationSettings()
        if (state.countries.isEmpty()) {
            authViewModel.loadRegistrationLocations()
        }
    }
    val regSettings = state.registrationSettings

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.register_title),
                onBack = {
                    authViewModel.clearRegisterDraft()
                    onBack()
                },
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
                    .padding(horizontal = 20.dp, vertical = 16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                BackendStatusNoticeBanner(status = backendStatus)

                Text(
                    text = stringResource(R.string.register_subtitle),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )

                InlineErrorBanner(message = state.bannerError)

                OutlinedTextField(
                    value = state.draft.fullName,
                    onValueChange = { v -> authViewModel.updateRegisterDraft { it.copy(fullName = v) } },
                    label = { Text(stringResource(R.string.field_full_name)) },
                    isError = state.fieldErrors["full_name"] != null,
                    supportingText = state.fieldErrors["full_name"]?.let { err -> { Text(err) } },
                    singleLine = true,
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Next),
                    shape = MaterialTheme.shapes.small,
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("register_fullname_input"),
                )

                if (regSettings.usernameEnabled) {
                    LtrOutlinedTextField(
                        value = state.draft.username,
                        onValueChange = { v -> authViewModel.updateRegisterDraft { it.copy(username = v) } },
                        label = if (isArabic) "اسم المستخدم (اختياري)" else "Username (Optional)",
                        isError = state.fieldErrors["username"] != null,
                        supportingText = state.fieldErrors["username"],
                        imeAction = ImeAction.Next,
                        testTag = "register_username_input",
                    )
                }

                if (regSettings.phoneVisible) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        LtrOutlinedTextField(
                            value = state.draft.phoneCountryCode,
                            onValueChange = { v -> authViewModel.updateRegisterDraft { it.copy(phoneCountryCode = v) } },
                            label = if (isArabic) "الرمز" else "Code",
                            keyboardType = KeyboardType.Phone,
                            imeAction = ImeAction.Next,
                            modifier = Modifier.weight(0.32f),
                            testTag = "register_phone_code_input",
                        )
                        LtrOutlinedTextField(
                            value = state.draft.phone,
                            onValueChange = { v -> authViewModel.updateRegisterDraft { it.copy(phone = v) } },
                            label = stringResource(R.string.field_phone),
                            isError = state.fieldErrors["phone"] != null,
                            supportingText = state.fieldErrors["phone"],
                            keyboardType = KeyboardType.Phone,
                            imeAction = ImeAction.Next,
                            modifier = Modifier.weight(0.68f),
                            testTag = "register_phone_input",
                        )
                    }
                }

                if (regSettings.emailVisible) {
                    LtrOutlinedTextField(
                        value = state.draft.email,
                        onValueChange = { v -> authViewModel.updateRegisterDraft { it.copy(email = v) } },
                        label = stringResource(R.string.field_email),
                        isError = state.fieldErrors["email"] != null,
                        supportingText = state.fieldErrors["email"],
                        keyboardType = KeyboardType.Email,
                        imeAction = ImeAction.Next,
                        testTag = "register_email_input",
                    )
                }

                if (state.countries.isNotEmpty() || state.cities.isNotEmpty()) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Box(modifier = Modifier.weight(1f)) {
                            OutlinedTextField(
                                value = state.draft.countryName.ifBlank {
                                    state.countries.firstOrNull { it.id == state.draft.countryId }?.name.orEmpty()
                                },
                                onValueChange = {},
                                readOnly = true,
                                label = { Text(stringResource(R.string.field_country)) },
                                trailingIcon = { Icon(Icons.Filled.ArrowDropDown, contentDescription = null) },
                                isError = state.fieldErrors["country"] != null,
                                shape = MaterialTheme.shapes.small,
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable(enabled = state.countries.isNotEmpty()) { countryMenuExpanded = true }
                                    .testTag("register_country_selector"),
                            )
                            Box(
                                modifier = Modifier
                                    .matchParentSize()
                                    .clickable(enabled = state.countries.isNotEmpty()) { countryMenuExpanded = true },
                            )
                            DropdownMenu(
                                expanded = countryMenuExpanded,
                                onDismissRequest = { countryMenuExpanded = false },
                            ) {
                                state.countries.forEach { country ->
                                    DropdownMenuItem(
                                        text = { Text("${country.name} (${country.phoneCode})") },
                                        onClick = {
                                            authViewModel.selectCountry(country)
                                            countryMenuExpanded = false
                                        },
                                    )
                                }
                            }
                        }

                        Box(modifier = Modifier.weight(1f)) {
                            OutlinedTextField(
                                value = state.draft.cityName.ifBlank {
                                    state.cities.firstOrNull { it.id == state.draft.cityId }?.name.orEmpty()
                                },
                                onValueChange = {},
                                readOnly = true,
                                label = { Text(stringResource(R.string.field_city)) },
                                trailingIcon = { Icon(Icons.Filled.ArrowDropDown, contentDescription = null) },
                                isError = state.fieldErrors["city"] != null,
                                shape = MaterialTheme.shapes.small,
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable(enabled = state.cities.isNotEmpty()) { cityMenuExpanded = true }
                                    .testTag("register_city_selector"),
                            )
                            Box(
                                modifier = Modifier
                                    .matchParentSize()
                                    .clickable(enabled = state.cities.isNotEmpty()) { cityMenuExpanded = true },
                            )
                            DropdownMenu(
                                expanded = cityMenuExpanded,
                                onDismissRequest = { cityMenuExpanded = false },
                            ) {
                                state.cities.forEach { city ->
                                    DropdownMenuItem(
                                        text = { Text(city.name) },
                                        onClick = {
                                            authViewModel.selectCity(city)
                                            cityMenuExpanded = false
                                        },
                                    )
                                }
                            }
                        }
                    }
                }

                val passwordKeyboardType = if (regSettings.effectivePolicyCode() == "numeric") {
                    KeyboardType.NumberPassword
                } else {
                    KeyboardType.Password
                }

                PasswordOutlinedTextField(
                    value = state.draft.password,
                    onValueChange = { v -> authViewModel.updateRegisterDraft { it.copy(password = v) } },
                    label = stringResource(R.string.field_password_secret),
                    isVisible = state.isPasswordVisible,
                    onToggleVisibility = { authViewModel.toggleRegisterPasswordVisibility() },
                    isError = state.fieldErrors["password"] != null,
                    supportingText = state.fieldErrors["password"],
                    keyboardType = passwordKeyboardType,
                    imeAction = ImeAction.Next,
                    testTag = "register_password_input",
                )

                PasswordPolicyRequirementsCard(
                    settings = regSettings,
                    password = state.draft.password,
                    isArabic = isArabic,
                    testTag = "register_password_policy_card",
                )

                PasswordOutlinedTextField(
                    value = state.draft.confirmPassword,
                    onValueChange = { v -> authViewModel.updateRegisterDraft { it.copy(confirmPassword = v) } },
                    label = stringResource(R.string.field_confirm_password),
                    isVisible = state.isConfirmPasswordVisible,
                    onToggleVisibility = { authViewModel.toggleRegisterConfirmPasswordVisibility() },
                    isError = state.fieldErrors["confirm_password"] != null,
                    supportingText = state.fieldErrors["confirm_password"],
                    keyboardType = passwordKeyboardType,
                    imeAction = ImeAction.Done,
                    onDone = {
                        authViewModel.submitRegister(isArabic, onAuthenticated, onOtpRequired)
                    },
                    testTag = "register_confirm_password_input",
                )

                Spacer(Modifier.height(4.dp))

                RihlaPrimaryButton(
                    text = stringResource(R.string.action_register),
                    onClick = {
                        authViewModel.submitRegister(isArabic, onAuthenticated, onOtpRequired)
                    },
                    isLoading = state.isSubmitting,
                    testTag = "register_submit_button",
                )

                OutlinedButton(
                    onClick = {
                        authViewModel.submitRegisterWithOtp(
                            isArabic = isArabic,
                            channel = null,
                            onOtpRequired = onOtpRequired,
                        )
                    },
                    enabled = !state.isSubmitting,
                    modifier = Modifier
                        .fillMaxWidth()
                        .minimumInteractiveComponentSize()
                        .testTag("register_with_otp_button"),
                    shape = MaterialTheme.shapes.medium,
                ) {
                    Text(if (isArabic) "التسجيل مع تأكيد رمز التحقق (OTP)" else "Register with OTP Verification")
                }

                TextButton(
                    onClick = {
                        authViewModel.clearRegisterDraft()
                        onNavigateToLogin()
                    },
                    modifier = Modifier
                        .align(Alignment.CenterHorizontally)
                        .minimumInteractiveComponentSize()
                        .testTag("register_have_account_button"),
                ) {
                    Text(if (isArabic) "لدي حساب" else "I already have an account")
                }
            }
        }
    }
}

@Composable
fun ForgotPasswordScreen(
    state: ForgotPasswordUiState,
    isArabic: Boolean,
    onIdentifierChange: (String) -> Unit,
    onSubmit: () -> Unit,
    onBack: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.forgot_title),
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
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                Text(
                    text = stringResource(R.string.forgot_notice),
                    style = MaterialTheme.typography.bodyLarge,
                    color = MaterialTheme.colorScheme.onSurface,
                )

                InlineErrorBanner(message = state.bannerError)

                LtrOutlinedTextField(
                    value = state.identifier,
                    onValueChange = onIdentifierChange,
                    label = if (isArabic) "البريد الإلكتروني أو رقم الهاتف" else "Email or Phone",
                    isError = state.identifierError != null,
                    supportingText = state.identifierError,
                    keyboardType = KeyboardType.Email,
                    imeAction = ImeAction.Done,
                    onImeAction = onSubmit,
                    testTag = "forgot_identifier_input",
                )

                RihlaPrimaryButton(
                    text = if (isArabic) "إرسال الرمز" else "Send Code",
                    onClick = onSubmit,
                    isLoading = state.isSubmitting,
                    testTag = "forgot_submit_button",
                )

                TextButton(
                    onClick = onBack,
                    modifier = Modifier
                        .align(Alignment.CenterHorizontally)
                        .minimumInteractiveComponentSize()
                        .testTag("forgot_back_login_button"),
                ) {
                    Text(stringResource(R.string.back_to_login))
                }
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun OtpVerificationScreen(
    state: OtpUiState,
    isArabic: Boolean,
    onCodeChange: (String) -> Unit,
    onSelectChannel: (String) -> Unit,
    onVerify: () -> Unit,
    onResend: () -> Unit,
    onBack: () -> Unit,
) {
    val challenge = state.challenge
    val availableChannels = state.channels.ifEmpty { challenge?.availableChannels.orEmpty() }
    val purposeLabel = when (challenge?.purpose) {
        OtpPurpose.LOGIN -> if (isArabic) "تأكيد تسجيل الدخول" else "Sign-in Verification"
        OtpPurpose.REGISTRATION -> if (isArabic) "تفعيل الحساب الجديد" else "Account Activation"
        OtpPurpose.PASSWORD_RECOVERY -> if (isArabic) "تأكيد استعادة كلمة المرور" else "Recovery Verification"
        OtpPurpose.VERIFICATION -> if (isArabic) "توثيق البريد أو الهاتف" else "Contact Verification"
        null -> stringResource(R.string.otp_title)
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(title = stringResource(R.string.otp_title), onBack = onBack)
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
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                Surface(
                    shape = MaterialTheme.shapes.small,
                    color = MaterialTheme.colorScheme.primaryContainer,
                ) {
                    Text(
                        text = if (state.pendingDeviceTrust) {
                            if (isArabic) "توثيق الجهاز الجديد • $purposeLabel" else "New Device Trust • $purposeLabel"
                        } else {
                            purposeLabel
                        },
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.onPrimaryContainer,
                        modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp),
                    )
                }

                Text(
                    text = "${stringResource(R.string.otp_enter_code)} ${challenge?.maskedDestination.orEmpty()}",
                    style = MaterialTheme.typography.bodyLarge,
                    color = MaterialTheme.colorScheme.onSurface,
                )

                if (!challenge?.expiresAt.isNullOrBlank()) {
                    Text(
                        text = if (isArabic) "ينتهي الرمز في: ${challenge?.expiresAt}" else "Expires at: ${challenge?.expiresAt}",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }

                if (availableChannels.size > 1) {
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Text(
                            text = if (isArabic) "تغيير القناة" else "Change Channel",
                            style = MaterialTheme.typography.labelLarge,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                        FlowRow(
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            availableChannels.forEach { ch ->
                                FilterChip(
                                    selected = state.selectedChannel == ch.id,
                                    onClick = { onSelectChannel(ch.id) },
                                    label = { Text(ch.label) },
                                    modifier = Modifier.testTag("otp_channel_${ch.id}"),
                                )
                            }
                        }
                    }
                }

                InlineErrorBanner(message = state.bannerError)

                LtrOutlinedTextField(
                    value = state.code,
                    onValueChange = onCodeChange,
                    label = if (isArabic) "رمز التحقق (4 إلى 8 أرقام)" else "Verification Code (4-8 digits)",
                    isError = state.codeError != null,
                    supportingText = state.codeError,
                    keyboardType = KeyboardType.Number,
                    imeAction = ImeAction.Done,
                    onImeAction = onVerify,
                    testTag = "otp_code_input",
                )

                RihlaPrimaryButton(
                    text = stringResource(R.string.otp_verify),
                    onClick = onVerify,
                    isLoading = state.isVerifying,
                    enabled = challenge != null,
                    testTag = "otp_verify_button",
                )

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.Center,
                ) {
                    if (state.remainingSeconds > 0) {
                        Text(
                            text = stringResource(R.string.otp_resend_countdown, state.remainingSeconds),
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    } else {
                        TextButton(
                            onClick = onResend,
                            enabled = !state.isResending && challenge != null,
                            modifier = Modifier
                                .minimumInteractiveComponentSize()
                                .testTag("otp_resend_button"),
                        ) {
                            Text(stringResource(R.string.otp_resend))
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun ResetPasswordScreen(
    state: ResetPasswordUiState,
    isArabic: Boolean,
    onNewPasswordChange: (String) -> Unit,
    onConfirmPasswordChange: (String) -> Unit,
    onToggleNewVisibility: () -> Unit,
    onToggleConfirmVisibility: () -> Unit,
    onSubmit: () -> Unit,
    onBackToLogin: () -> Unit,
    onLoadPolicy: () -> Unit = {},
) {
    LaunchedEffect(Unit) {
        onLoadPolicy()
    }
    val semantic = LocalRihlaSemanticColors.current
    Scaffold(
        topBar = {
            RihlaTopAppBar(title = stringResource(R.string.reset_password_title), onBack = onBackToLogin)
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
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                if (state.isSuccess) {
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        colors = CardDefaults.cardColors(containerColor = semantic.successContainer),
                    ) {
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(20.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            Icon(
                                Icons.Filled.CheckCircle,
                                contentDescription = null,
                                tint = semantic.success,
                            )
                            Text(
                                text = if (isArabic) "تم تحديث كلمة المرور بنجاح" else "Password updated successfully",
                                style = MaterialTheme.typography.titleMedium,
                                textAlign = TextAlign.Center,
                            )
                            RihlaPrimaryButton(
                                text = stringResource(R.string.back_to_login),
                                onClick = onBackToLogin,
                                testTag = "reset_back_login_button",
                            )
                        }
                    }
                } else {
                    val resetKeyboardType = if (state.registrationSettings.effectivePolicyCode() == "numeric") {
                        KeyboardType.NumberPassword
                    } else {
                        KeyboardType.Password
                    }

                    InlineErrorBanner(message = state.bannerError)

                    PasswordOutlinedTextField(
                        value = state.newPassword,
                        onValueChange = onNewPasswordChange,
                        label = stringResource(R.string.field_new_password),
                        isVisible = state.showNewPassword,
                        onToggleVisibility = onToggleNewVisibility,
                        isError = state.newPasswordError != null,
                        supportingText = state.newPasswordError,
                        keyboardType = resetKeyboardType,
                        imeAction = ImeAction.Next,
                        testTag = "reset_new_password_input",
                    )

                    PasswordPolicyRequirementsCard(
                        settings = state.registrationSettings,
                        password = state.newPassword,
                        isArabic = isArabic,
                        testTag = "reset_password_policy_card",
                    )

                    PasswordOutlinedTextField(
                        value = state.confirmPassword,
                        onValueChange = onConfirmPasswordChange,
                        label = stringResource(R.string.field_confirm_new_password),
                        isVisible = state.showConfirmPassword,
                        onToggleVisibility = onToggleConfirmVisibility,
                        isError = state.confirmPasswordError != null,
                        supportingText = state.confirmPasswordError,
                        keyboardType = resetKeyboardType,
                        onDone = onSubmit,
                        testTag = "reset_confirm_password_input",
                    )

                    RihlaPrimaryButton(
                        text = stringResource(R.string.action_reset_password),
                        onClick = onSubmit,
                        isLoading = state.isSubmitting,
                        testTag = "reset_submit_button",
                    )
                }
            }
        }
    }
}
