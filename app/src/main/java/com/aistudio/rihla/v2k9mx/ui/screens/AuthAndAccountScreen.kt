package com.aistudio.rihla.v2k9mx.ui.screens

import androidx.activity.compose.BackHandler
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
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.Logout
import androidx.compose.material.icons.filled.AccountCircle
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Email
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Phone
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.aistudio.rihla.v2k9mx.R
import com.aistudio.rihla.v2k9mx.data.PhoneCountry
import com.aistudio.rihla.v2k9mx.data.toAsciiDigits
import com.aistudio.rihla.v2k9mx.ui.HayyaUiState
import com.aistudio.rihla.v2k9mx.ui.RegisterStage
import com.aistudio.rihla.v2k9mx.ui.theme.BrandBlue
import com.aistudio.rihla.v2k9mx.ui.theme.BrandNavy
import com.aistudio.rihla.v2k9mx.ui.theme.BrandSkyTint
import com.aistudio.rihla.v2k9mx.ui.theme.LightBorder
import com.aistudio.rihla.v2k9mx.ui.theme.LightSurfaceAlt
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccess

@Composable
fun AccountScreen(
    state: HayyaUiState,
    onLogin: (String, String) -> Unit,
    onVerifyLoginOtp: (String) -> Unit,
    onCancelLoginOtp: () -> Unit,
    onOpenRegister: () -> Unit,
    onRegisterBack: () -> Unit,
    onSelectRegisterMethod: (String) -> Unit,
    onSubmitRegisterIdentity: (String, String, String) -> Unit,
    onVerifyRegisterOtp: (String) -> Unit,
    onCompleteRegistration: (String, String, String, String) -> Unit,
    onRefreshAuthConfig: () -> Unit,
    onLogout: () -> Unit,
    onEditProfile: () -> Unit = {},
    onOpenSupport: () -> Unit = {},
    onOpenCmsPages: () -> Unit = {},
    modifier: Modifier = Modifier
) {
    val user = state.currentUser
    when {
        user != null -> SignedInProfileContent(
            name = user.fullName,
            email = user.email,
            phone = user.phone,
            isBusy = state.isAuthBusy,
            onEditProfile = onEditProfile,
            onOpenSupport = onOpenSupport,
            onOpenCmsPages = onOpenCmsPages,
            onLogout = onLogout,
            modifier = modifier
        )
        state.showingRegisterFlow -> RegisterFlowScreen(
            state = state,
            onBack = onRegisterBack,
            onSelectMethod = onSelectRegisterMethod,
            onSubmitIdentity = onSubmitRegisterIdentity,
            onVerifyOtp = onVerifyRegisterOtp,
            onComplete = onCompleteRegistration,
            onRefreshConfig = onRefreshAuthConfig,
            modifier = modifier
        )
        state.loginOtpChallenge != null -> OtpVerifyCardScreen(
            title = "تحقق من تسجيل الدخول",
            destinationMasked = state.loginOtpChallenge.destinationMasked,
            isBusy = state.isAuthBusy,
            onBack = onCancelLoginOtp,
            onVerify = onVerifyLoginOtp,
            modifier = modifier
        )
        else -> LoginScreen(
            isBusy = state.isAuthBusy,
            onLogin = onLogin,
            onOpenRegister = onOpenRegister,
            modifier = modifier
        )
    }
}

@Composable
private fun SignedInProfileContent(
    name: String,
    email: String,
    phone: String,
    isBusy: Boolean,
    onEditProfile: () -> Unit,
    onOpenSupport: () -> Unit,
    onOpenCmsPages: () -> Unit,
    onLogout: () -> Unit,
    modifier: Modifier = Modifier
) {
    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        Text(
            text = stringResource(R.string.nav_account),
            style = MaterialTheme.typography.headlineSmall,
            color = BrandNavy,
            fontWeight = FontWeight.ExtraBold
        )
        Surface(
            shape = RoundedCornerShape(24.dp),
            color = MaterialTheme.colorScheme.surface,
            border = BorderStroke(1.dp, LightBorder),
            modifier = Modifier.fillMaxWidth()
        ) {
            Column(
                modifier = Modifier.padding(20.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Box(
                    modifier = Modifier
                        .size(72.dp)
                        .clip(CircleShape)
                        .background(BrandSkyTint),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = Icons.Filled.Person,
                        contentDescription = null,
                        tint = BrandNavy,
                        modifier = Modifier.size(40.dp)
                    )
                }
                Text(
                    text = name.ifBlank { "عميل هيا نسافر" },
                    style = MaterialTheme.typography.titleLarge,
                    color = BrandNavy,
                    fontWeight = FontWeight.Bold
                )
                if (email.isNotBlank()) {
                    Text(email, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
                if (phone.isNotBlank()) {
                    Text(phone, style = MaterialTheme.typography.bodyMedium, color = BrandBlue)
                }
                Spacer(Modifier.height(6.dp))
                Button(
                    onClick = onEditProfile,
                    shape = RoundedCornerShape(16.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                        .testTag("account_edit_profile_button")
                ) {
                    Text("تعديل الملف الشخصي", color = Color.White, fontWeight = FontWeight.Bold)
                }
                OutlinedButton(
                    onClick = onOpenSupport,
                    shape = RoundedCornerShape(16.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                        .testTag("account_support_button")
                ) {
                    Text("الدعم والتواصل", color = BrandNavy, fontWeight = FontWeight.SemiBold)
                }
                OutlinedButton(
                    onClick = onOpenCmsPages,
                    shape = RoundedCornerShape(16.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                        .testTag("account_cms_button")
                ) {
                    Text("عن المنصة والسياسات", color = BrandNavy, fontWeight = FontWeight.SemiBold)
                }
                OutlinedButton(
                    onClick = onLogout,
                    enabled = !isBusy,
                    shape = RoundedCornerShape(16.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                        .testTag("logout_button")
                ) {
                    Icon(Icons.AutoMirrored.Filled.Logout, contentDescription = null, modifier = Modifier.size(20.dp))
                    Spacer(Modifier.width(8.dp))
                    Text("تسجيل الخروج")
                }
            }
        }
        Spacer(Modifier.height(92.dp))
    }
}

@Composable
private fun LoginScreen(
    isBusy: Boolean,
    onLogin: (String, String) -> Unit,
    onOpenRegister: () -> Unit,
    modifier: Modifier = Modifier
) {
    var identifier by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var showPassword by remember { mutableStateOf(false) }

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 20.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        Text(
            text = stringResource(R.string.login_title),
            style = MaterialTheme.typography.headlineSmall,
            color = BrandNavy,
            fontWeight = FontWeight.ExtraBold
        )
        Surface(
            shape = RoundedCornerShape(24.dp),
            color = MaterialTheme.colorScheme.surface,
            border = BorderStroke(1.dp, LightBorder),
            modifier = Modifier.fillMaxWidth()
        ) {
            Column(
                modifier = Modifier.padding(18.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                OutlinedTextField(
                    value = identifier,
                    onValueChange = { identifier = it },
                    label = { Text("البريد الإلكتروني / رقم الهاتف / اسم المستخدم") },
                    singleLine = true,
                    shape = RoundedCornerShape(16.dp),
                    leadingIcon = { Icon(Icons.Filled.AccountCircle, contentDescription = null) },
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("login_identifier_input")
                )
                OutlinedTextField(
                    value = password,
                    onValueChange = { password = it },
                    label = { Text("كلمة المرور") },
                    singleLine = true,
                    shape = RoundedCornerShape(16.dp),
                    visualTransformation = if (showPassword) VisualTransformation.None else PasswordVisualTransformation(),
                    leadingIcon = { Icon(Icons.Filled.Lock, contentDescription = null) },
                    trailingIcon = {
                        IconButton(onClick = { showPassword = !showPassword }) {
                            Icon(
                                imageVector = if (showPassword) Icons.Filled.VisibilityOff else Icons.Filled.Visibility,
                                contentDescription = if (showPassword) "إخفاء كلمة المرور" else "إظهار كلمة المرور"
                            )
                        }
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("login_password_input")
                )
                Button(
                    onClick = { onLogin(identifier.trim(), password) },
                    enabled = !isBusy,
                    shape = RoundedCornerShape(16.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(52.dp)
                        .testTag("login_submit_button")
                ) {
                    if (isBusy) {
                        CircularProgressIndicator(modifier = Modifier.size(22.dp), color = Color.White, strokeWidth = 2.dp)
                    } else {
                        Text(stringResource(R.string.login_title), color = Color.White, fontWeight = FontWeight.Bold)
                    }
                }
                TextButton(
                    onClick = onOpenRegister,
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(48.dp)
                        .testTag("open_register_button")
                ) {
                    Text(
                        text = "ليس لديك حساب؟ إنشاء حساب جديد",
                        color = BrandBlue,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }
        }
        Spacer(Modifier.height(80.dp))
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun RegisterFlowScreen(
    state: HayyaUiState,
    onBack: () -> Unit,
    onSelectMethod: (String) -> Unit,
    onSubmitIdentity: (String, String, String) -> Unit,
    onVerifyOtp: (String) -> Unit,
    onComplete: (String, String, String, String) -> Unit,
    onRefreshConfig: () -> Unit,
    modifier: Modifier = Modifier
) {
    BackHandler(onBack = onBack)

    var email by remember { mutableStateOf("") }
    var localPhone by remember { mutableStateOf("") }
    var selectedCountry by remember(state.phoneCountries) {
        mutableStateOf(state.phoneCountries.firstOrNull() ?: PhoneCountry("YE", "+967", "اليمن", "Yemen", "🇾🇪"))
    }
    var showCountrySheet by remember { mutableStateOf(false) }

    when (state.registerStage) {
        RegisterStage.CHOOSE_METHOD -> Column(
            modifier = modifier
                .fillMaxSize()
                .background(MaterialTheme.colorScheme.background)
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack, modifier = Modifier.testTag("register_back_button")) {
                    Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = stringResource(R.string.cd_back), tint = BrandNavy)
                }
                Text(stringResource(R.string.register_title), style = MaterialTheme.typography.headlineSmall, color = BrandNavy)
            }
            Text(
                text = stringResource(R.string.register_subtitle),
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )

            val methods = state.loginMethods.orderedRegisterMethods
            if (methods.isEmpty()) {
                Surface(
                    shape = RoundedCornerShape(20.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(1.dp, LightBorder),
                    modifier = Modifier.fillMaxWidth().testTag("register_all_disabled_card")
                ) {
                    Column(
                        modifier = Modifier.padding(20.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        Text(
                            text = "التسجيل الجديد متوقف مؤقتًا من لوحة التحكم.",
                            style = MaterialTheme.typography.titleMedium,
                            color = BrandNavy,
                            textAlign = TextAlign.Center
                        )
                        Button(onClick = onRefreshConfig) {
                            Text(stringResource(R.string.retry))
                        }
                    }
                }
            } else {
                methods.forEach { method ->
                    val label = when (method) {
                        "google" -> "المتابعة باستخدام Google"
                        "phone" -> "التسجيل باستخدام رقم الهاتف"
                        else -> "التسجيل باستخدام البريد الإلكتروني"
                    }
                    val icon = when (method) {
                        "google" -> Icons.Filled.AccountCircle
                        "phone" -> Icons.Filled.Phone
                        else -> Icons.Filled.Email
                    }
                    Surface(
                        shape = RoundedCornerShape(18.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(1.dp, LightBorder),
                        modifier = Modifier
                            .fillMaxWidth()
                            .heightIn(min = 58.dp)
                            .clip(RoundedCornerShape(18.dp))
                            .clickable { onSelectMethod(method) }
                            .testTag("register_method_$method")
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 16.dp, vertical = 14.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            Icon(icon, contentDescription = null, tint = BrandBlue)
                            Text(label, style = MaterialTheme.typography.titleMedium, color = BrandNavy)
                        }
                    }
                }
            }
        }

        RegisterStage.ENTER_IDENTITY -> Column(
            modifier = modifier
                .fillMaxSize()
                .background(MaterialTheme.colorScheme.background)
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack) {
                    Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = stringResource(R.string.cd_back), tint = BrandNavy)
                }
                Text(
                    text = if (state.registerMethod == "phone") "التسجيل برقم الهاتف" else "التسجيل بالبريد الإلكتروني",
                    style = MaterialTheme.typography.titleLarge,
                    color = BrandNavy
                )
            }

            if (state.registerMethod == "phone") {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Surface(
                        shape = RoundedCornerShape(16.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(1.dp, LightBorder),
                        modifier = Modifier
                            .height(56.dp)
                            .clip(RoundedCornerShape(16.dp))
                            .clickable { showCountrySheet = true }
                            .testTag("country_dial_picker_button")
                    ) {
                        Box(
                            modifier = Modifier.padding(horizontal = 12.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text("${selectedCountry.flag} ${selectedCountry.dialCode}", color = BrandNavy, fontWeight = FontWeight.Bold)
                        }
                    }
                    OutlinedTextField(
                        value = localPhone,
                        onValueChange = { localPhone = it },
                        label = { Text("رقم الهاتف") },
                        singleLine = true,
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                        shape = RoundedCornerShape(16.dp),
                        modifier = Modifier
                            .weight(1f)
                            .testTag("register_phone_input")
                    )
                }
            } else {
                OutlinedTextField(
                    value = email,
                    onValueChange = { email = it },
                    label = { Text("البريد الإلكتروني") },
                    singleLine = true,
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
                    shape = RoundedCornerShape(16.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("register_email_input")
                )
            }

            Button(
                onClick = { onSubmitIdentity(email, selectedCountry.dialCode, localPhone) },
                enabled = !state.isAuthBusy,
                shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
                modifier = Modifier
                    .fillMaxWidth()
                    .height(52.dp)
                    .testTag("register_send_otp_button")
            ) {
                if (state.isAuthBusy) {
                    CircularProgressIndicator(modifier = Modifier.size(22.dp), color = Color.White, strokeWidth = 2.dp)
                } else {
                    Text("متابعة", color = Color.White, fontWeight = FontWeight.Bold)
                }
            }
        }

        RegisterStage.VERIFY_OTP -> OtpVerifyCardScreen(
            title = "تحقق من رمز OTP",
            destinationMasked = state.registerOtpChallenge?.destinationMasked ?: state.registerVerifiedIdentity,
            isBusy = state.isAuthBusy,
            onBack = onBack,
            onVerify = onVerifyOtp,
            modifier = modifier
        )

        RegisterStage.COMPLETE_PROFILE -> CompleteProfileContent(
            method = state.registerMethod,
            verifiedIdentity = state.registerVerifiedIdentity,
            policyHint = state.registrationSettings.policyDescription,
            isBusy = state.isAuthBusy,
            onBack = onBack,
            onComplete = onComplete,
            modifier = modifier
        )
    }

    if (showCountrySheet) {
        ModalBottomSheet(
            onDismissRequest = { showCountrySheet = false },
            containerColor = MaterialTheme.colorScheme.surface
        ) {
            var q by remember { mutableStateOf("") }
            val filtered = state.phoneCountries.filter {
                q.isBlank() || it.nameAr.contains(q, true) || it.nameEn.contains(q, true) || it.dialCode.contains(q)
            }
            Column(modifier = Modifier.padding(16.dp)) {
                Text("اختر مفتاح الدولة", style = MaterialTheme.typography.titleLarge, color = BrandNavy)
                Spacer(Modifier.height(10.dp))
                OutlinedTextField(
                    value = q,
                    onValueChange = { q = it },
                    placeholder = { Text("ابحث بالاسم أو الرمز...") },
                    singleLine = true,
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(Modifier.height(10.dp))
                LazyColumn(
                    modifier = Modifier.heightIn(max = 320.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                    contentPadding = PaddingValues(bottom = 24.dp)
                ) {
                    items(filtered, key = { it.code + it.dialCode }) { c ->
                        Surface(
                            shape = RoundedCornerShape(12.dp),
                            color = LightSurfaceAlt,
                            modifier = Modifier
                                .fillMaxWidth()
                                .heightIn(min = 48.dp)
                                .clip(RoundedCornerShape(12.dp))
                                .clickable {
                                    selectedCountry = c
                                    showCountrySheet = false
                                }
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(c.displayLabel, color = BrandNavy)
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun OtpVerifyCardScreen(
    title: String,
    destinationMasked: String,
    isBusy: Boolean,
    onBack: () -> Unit,
    onVerify: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    BackHandler(onBack = onBack)
    var code by remember { mutableStateOf("") }

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onBack) {
                Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = stringResource(R.string.cd_back), tint = BrandNavy)
            }
            Text(title, style = MaterialTheme.typography.titleLarge, color = BrandNavy)
        }
        Text(
            text = "أدخل الرمز المرسل إلى $destinationMasked",
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
        OutlinedTextField(
            value = code,
            onValueChange = { raw ->
                val ascii = raw.toAsciiDigits().filter { it in '0'..'9' }
                if (ascii.length <= 8) code = ascii
            },
            label = { Text("رمز التحقق OTP") },
            singleLine = true,
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword),
            shape = RoundedCornerShape(16.dp),
            modifier = Modifier
                .fillMaxWidth()
                .testTag("otp_code_input")
        )
        Button(
            onClick = { onVerify(code) },
            enabled = !isBusy,
            shape = RoundedCornerShape(16.dp),
            colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
            modifier = Modifier
                .fillMaxWidth()
                .height(52.dp)
                .testTag("otp_verify_button")
        ) {
            if (isBusy) {
                CircularProgressIndicator(modifier = Modifier.size(22.dp), color = Color.White, strokeWidth = 2.dp)
            } else {
                Text("تحقق", color = Color.White, fontWeight = FontWeight.Bold)
            }
        }
    }
}

@Composable
private fun CompleteProfileContent(
    method: String,
    verifiedIdentity: String,
    policyHint: String,
    isBusy: Boolean,
    onBack: () -> Unit,
    onComplete: (String, String, String, String) -> Unit,
    modifier: Modifier = Modifier
) {
    val isPhone = method == "phone"
    var fullName by remember { mutableStateOf("") }
    var optionalPhone by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var confirmPassword by remember { mutableStateOf("") }
    var showPw by remember { mutableStateOf(false) }

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onBack) {
                Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = stringResource(R.string.cd_back), tint = BrandNavy)
            }
            Text("أكمل بيانات حسابك", style = MaterialTheme.typography.titleLarge, color = BrandNavy)
        }

        Surface(
            shape = RoundedCornerShape(14.dp),
            color = BrandSkyTint,
            modifier = Modifier.fillMaxWidth()
        ) {
            Row(
                modifier = Modifier.padding(12.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Icon(Icons.Filled.CheckCircle, contentDescription = null, tint = StatusSuccess)
                Text(verifiedIdentity, style = MaterialTheme.typography.bodyLarge, color = BrandNavy, fontWeight = FontWeight.SemiBold)
            }
        }

        OutlinedTextField(
            value = fullName,
            onValueChange = { fullName = it },
            label = { Text("الاسم الكامل") },
            singleLine = true,
            shape = RoundedCornerShape(16.dp),
            modifier = Modifier.fillMaxWidth().testTag("complete_fullname_input")
        )

        // Strict rule: NO email field shown on phone registration path!
        if (!isPhone) {
            OutlinedTextField(
                value = optionalPhone,
                onValueChange = { optionalPhone = it },
                label = { Text("رقم الهاتف (اختياري)") },
                singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                shape = RoundedCornerShape(16.dp),
                modifier = Modifier.fillMaxWidth().testTag("complete_phone_input")
            )
        }

        OutlinedTextField(
            value = password,
            onValueChange = { password = it },
            label = { Text("كلمة المرور") },
            supportingText = { Text(policyHint) },
            singleLine = true,
            visualTransformation = if (showPw) VisualTransformation.None else PasswordVisualTransformation(),
            trailingIcon = {
                IconButton(onClick = { showPw = !showPw }) {
                    Icon(
                        imageVector = if (showPw) Icons.Filled.VisibilityOff else Icons.Filled.Visibility,
                        contentDescription = if (showPw) "إخفاء كلمة المرور" else "إظهار كلمة المرور"
                    )
                }
            },
            shape = RoundedCornerShape(16.dp),
            modifier = Modifier.fillMaxWidth().testTag("complete_password_input")
        )

        OutlinedTextField(
            value = confirmPassword,
            onValueChange = { confirmPassword = it },
            label = { Text("تأكيد كلمة المرور") },
            singleLine = true,
            visualTransformation = if (showPw) VisualTransformation.None else PasswordVisualTransformation(),
            shape = RoundedCornerShape(16.dp),
            modifier = Modifier.fillMaxWidth().testTag("complete_confirm_password_input")
        )

        Button(
            onClick = { onComplete(fullName, if (isPhone) "" else optionalPhone, password, confirmPassword) },
            enabled = !isBusy,
            shape = RoundedCornerShape(16.dp),
            colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
            modifier = Modifier
                .fillMaxWidth()
                .height(52.dp)
                .testTag("complete_register_submit_button")
        ) {
            if (isBusy) {
                CircularProgressIndicator(modifier = Modifier.size(22.dp), color = Color.White, strokeWidth = 2.dp)
            } else {
                Text("إنشاء الحساب", color = Color.White, fontWeight = FontWeight.Bold)
            }
        }
        Spacer(Modifier.height(96.dp))
    }
}
