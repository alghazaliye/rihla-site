package com.example.core.validation

import com.example.domain.model.BusSeat
import com.example.domain.model.CanonicalPassengerField
import com.example.domain.model.PassengerFieldDef
import com.example.domain.model.PassengerFieldErrors
import com.example.domain.model.PassengerFieldSchema
import com.example.domain.model.PassengerFieldType
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassportRulesConfig
import com.example.domain.model.RegistrationSettings
import com.example.domain.model.SeatLayoutType
import com.example.domain.model.SeatMap
import com.example.domain.model.SeatNumberingMode
import com.example.domain.model.SeatStatus
import com.example.domain.model.SeatType
import com.example.domain.model.VisaTypeOption

import java.util.Calendar
import java.util.TimeZone

object Validators {
    private val EMAIL_REGEX = Regex("^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$")
    private val PHONE_REGEX = Regex("^[0-9]{7,15}$")
    private val DATE_REGEX = Regex("^(\\d{4})-(\\d{2})-(\\d{2})$")
    private val PASSPORT_REGEX = Regex("^[A-Za-z0-9-]{5,20}$")
    private val OTP_REGEX = Regex("^[0-9]{4,8}$")

    fun isValidEmail(email: String): Boolean = EMAIL_REGEX.matches(email.trim())

    fun isValidPhone(phone: String): Boolean =
        PHONE_REGEX.matches(normalizeAsciiDigits(phone).replace(" ", "").replace("-", ""))

    fun isValidPassword(password: String, minLength: Int = 8): Boolean =
        password.length >= minLength

    fun validatePasswordWithPolicy(
        password: String,
        settings: RegistrationSettings,
        isArabic: Boolean,
    ): String? {
        if (password.isEmpty()) {
            return if (isArabic) "أدخل الرمز السري" else "Enter password"
        }
        val code = settings.effectivePolicyCode()
        val minLen = settings.effectiveMinLength()
        return when (code) {
            "optional" -> null
            "numeric" -> {
                if (!password.all { it in '0'..'9' }) {
                    if (isArabic) "كلمة المرور يجب أن تتكون من أرقام فقط." else "Password must contain digits only."
                } else if (minLen > 0 && password.length < minLen) {
                    if (isArabic) "كلمة المرور يجب أن تتكون من $minLen أرقام على الأقل." else "Password must be at least $minLen digits."
                } else null
            }
            "normal" -> {
                val reqMin = if (minLen > 0) minLen else 8
                if (password.length < reqMin) {
                    if (isArabic) "الرمز السري يجب أن يكون $reqMin أحرف على الأقل." else "Password must be at least $reqMin characters."
                } else null
            }
            "medium" -> {
                val reqMin = if (minLen > 0) minLen else 10
                val hasLetter = password.any { it in 'a'..'z' || it in 'A'..'Z' }
                val hasDigit = password.any { it in '0'..'9' }
                when {
                    password.length < reqMin ->
                        if (isArabic) "الرمز السري يجب أن يكون $reqMin أحرف على الأقل." else "Password must be at least $reqMin characters."
                    !hasLetter || !hasDigit ->
                        if (isArabic) "كلمة المرور يجب أن تحتوي على حروف وأرقام." else "Password must contain letters and numbers."
                    else -> null
                }
            }
            "complex" -> {
                val reqMin = if (minLen > 0) minLen else 12
                val hasLower = password.any { it in 'a'..'z' }
                val hasUpper = password.any { it in 'A'..'Z' }
                val hasDigit = password.any { it in '0'..'9' }
                val hasSymbol = password.any { it !in 'a'..'z' && it !in 'A'..'Z' && it !in '0'..'9' }
                when {
                    password.length < reqMin ->
                        if (isArabic) "الرمز السري يجب أن يكون $reqMin حرفًا على الأقل." else "Password must be at least $reqMin characters."
                    !hasLower || !hasUpper || !hasDigit || !hasSymbol ->
                        if (isArabic) "كلمة المرور يجب أن تحتوي على حرف كبير وصغير ورقم ورمز." else "Password must include uppercase, lowercase, number, and symbol."
                    else -> null
                }
            }
            else -> {
                if (settings.isPolicyLoadedFromServer && minLen > 0 && password.length < minLen) {
                    if (isArabic) "الرمز السري يجب أن يكون $minLen أحرف على الأقل." else "Password must be at least $minLen characters."
                } else null
            }
        }
    }

    fun isValidOtp(code: String, minLen: Int = 4, maxLen: Int = 8): Boolean {
        val trimmed = normalizeAsciiDigits(code)
        return OTP_REGEX.matches(trimmed) && trimmed.length in minLen..maxLen
    }

    fun normalizeAsciiDigits(raw: String): String {
        val trimmed = raw.trim()
        if (trimmed.isEmpty()) return trimmed
        return buildString(trimmed.length) {
            for (ch in trimmed) {
                when (ch) {
                    in '٠'..'٩' -> append(('0'.code + (ch - '٠')).toChar())
                    in '۰'..'۹' -> append(('0'.code + (ch - '۰')).toChar())
                    else -> append(ch)
                }
            }
        }
    }

    fun normalizeAsciiDate(raw: String): String {
        val ascii = normalizeAsciiDigits(raw).replace('/', '-')
        val parts = ascii.split('-')
        if (parts.size == 3 && parts[0].length == 4) {
            val y = parts[0]
            val m = parts[1].padStart(2, '0')
            val d = parts[2].padStart(2, '0')
            return "$y-$m-$d"
        }
        return ascii
    }

    fun parseUtcDateParts(date: String): Triple<Int, Int, Int>? {
        val normalized = normalizeAsciiDate(date)
        val match = DATE_REGEX.matchEntire(normalized) ?: return null
        val year = match.groupValues[1].toIntOrNull() ?: return null
        val month = match.groupValues[2].toIntOrNull() ?: return null
        val day = match.groupValues[3].toIntOrNull() ?: return null
        if (year !in 1900..2100 || month !in 1..12) return null
        return try {
            val cal = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
                isLenient = false
                clear()
                set(Calendar.YEAR, year)
                set(Calendar.MONTH, month - 1)
                set(Calendar.DAY_OF_MONTH, day)
            }
            cal.timeInMillis // triggers lenient validation
            Triple(year, month, day)
        } catch (_: Exception) {
            null
        }
    }

    fun isValidDate(date: String): Boolean = parseUtcDateParts(date) != null

    fun isValidPastOrTodayDate(date: String): Boolean {
        val (year, month, day) = parseUtcDateParts(date) ?: return false
        val now = Calendar.getInstance()
        val curYear = now.get(Calendar.YEAR)
        val curMonth = now.get(Calendar.MONTH) + 1
        val curDay = now.get(Calendar.DAY_OF_MONTH)
        return when {
            year < curYear -> true
            year > curYear -> false
            month < curMonth -> true
            month > curMonth -> false
            else -> day <= curDay
        }
    }

    fun isExpiredTimestamp(raw: String): Boolean {
        val clean = raw.trim()
        if (clean.isEmpty()) return false
        val formats = listOf(
            "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd",
        )
        val utc = TimeZone.getTimeZone("UTC")
        for (pattern in formats) {
            val parsed = runCatching {
                java.text.SimpleDateFormat(pattern, java.util.Locale.US).apply {
                    timeZone = utc
                    isLenient = false
                }.parse(clean)
            }.getOrNull()
            if (parsed != null) {
                return parsed.time <= System.currentTimeMillis()
            }
        }
        return false
    }

    fun validateSearchRoute(originCityId: String?, destinationCityId: String?, date: String, isArabic: Boolean): String? {
        return when {
            originCityId.isNullOrBlank() ->
                if (isArabic) "يرجى اختيار مدينة الانطلاق" else "Please select an origin city"
            destinationCityId.isNullOrBlank() ->
                if (isArabic) "يرجى اختيار مدينة الوصول" else "Please select a destination city"
            originCityId == destinationCityId ->
                if (isArabic) "لا يمكن أن تتطابق مدينة الانطلاق مع مدينة الوصول" else "Origin and destination cities cannot match"
            !isValidDate(date) ->
                if (isArabic) "يرجى اختيار تاريخ سفر صحيح" else "Please select a valid travel date"
            else -> null
        }
    }

    fun validatePassengerForm(form: PassengerForm, isArabic: Boolean): PassengerFieldErrors {
        val nameErr = if (form.fullNameAr.trim().length < 3) {
            if (isArabic) "أدخل الاسم الكامل للراكب (3 أحرف على الأقل)" else "Enter passenger full name (min 3 chars)"
        } else null

        val genderErr = if (form.gender == null) {
            if (isArabic) "يرجى اختيار الجنس" else "Please select gender"
        } else null

        val codeErr = if (form.phoneCountryCode.trim().isEmpty()) {
            if (isArabic) "أدخل رمز الدولة" else "Enter country code"
        } else null

        val phoneErr = if (!isValidPhone(form.phone)) {
            if (isArabic) "رقم الهاتف غير صالح (7 إلى 15 رقمًا)" else "Invalid phone number (7-15 digits)"
        } else null

        val passportErr = if (!PASSPORT_REGEX.matches(form.passportNumber.trim())) {
            if (isArabic) "رقم الجواز غير صالح (5 إلى 20 حرفًا/رقمًا)" else "Invalid passport number (5-20 chars)"
        } else null

        val normalizedBirth = normalizeAsciiDate(form.birthDate)
        val birthDateErr = when {
            !isValidDate(normalizedBirth) ->
                if (isArabic) "أدخل تاريخ الميلاد بصيغة YYYY-MM-DD" else "Enter birth date as YYYY-MM-DD"
            !isValidPastOrTodayDate(normalizedBirth) ->
                if (isArabic) "تاريخ الميلاد لا يمكن أن يكون في المستقبل" else "Birth date cannot be in the future"
            else -> null
        }

        val birthPlaceErr = if (form.birthPlace.trim().length < 2) {
            if (isArabic) "أدخل مكان الميلاد" else "Enter birth place"
        } else null

        val normalizedIssue = normalizeAsciiDate(form.passportIssueDate)
        val issueDateErr = when {
            !isValidDate(normalizedIssue) ->
                if (isArabic) "أدخل تاريخ إصدار الجواز بصيغة YYYY-MM-DD" else "Enter passport issue date as YYYY-MM-DD"
            !isValidPastOrTodayDate(normalizedIssue) ->
                if (isArabic) "تاريخ إصدار الجواز لا يمكن أن يكون في المستقبل" else "Passport issue date cannot be in the future"
            else -> null
        }

        val issuePlaceErr = if (form.passportIssuePlace.trim().length < 2) {
            if (isArabic) "أدخل مكان إصدار الجواز" else "Enter passport issue place"
        } else null

        return PassengerFieldErrors(
            fullNameAr = nameErr,
            gender = genderErr,
            phoneCountryCode = codeErr,
            phone = phoneErr,
            passportNumber = passportErr,
            birthDate = birthDateErr,
            birthPlace = birthPlaceErr,
            passportIssueDate = issueDateErr,
            passportIssuePlace = issuePlaceErr,
        )
    }

    fun validateReceiptAttachment(
        mimeType: String?,
        sizeBytes: Long,
        allowedMimeTypes: List<String>,
        maxBytes: Long,
        isArabic: Boolean,
    ): String? {
        if (mimeType == null || allowedMimeTypes.none { it.equals(mimeType, ignoreCase = true) }) {
            return if (isArabic) "نوع الملف غير مدعوم. الأنواع المقبولة: JPG, PNG, WEBP"
            else "Unsupported file type. Allowed: JPG, PNG, WEBP"
        }
        if (sizeBytes <= 0L || sizeBytes > maxBytes) {
            val maxMb = maxBytes / (1024L * 1024L)
            return if (isArabic) "حجم الإيصال يتجاوز الحد المسموح ($maxMb ميجابايت)"
            else "Receipt file exceeds maximum size ($maxMb MB)"
        }
        return null
    }

    fun validatePassportDocumentAttachment(
        mimeType: String?,
        sizeBytes: Long,
        isArabic: Boolean,
    ): String? {
        val allowed = listOf("image/jpeg", "image/jpg", "image/png", "image/webp", "application/pdf")
        if (mimeType == null || allowed.none { it.equals(mimeType, ignoreCase = true) }) {
            return if (isArabic) "صيغة غير مدعومة. الصيغ المسموحة: JPG, PNG, WebP, PDF"
            else "Unsupported format. Allowed: JPG, PNG, WebP, PDF"
        }
        val maxBytes = 5L * 1024L * 1024L
        if (sizeBytes < 1L || sizeBytes > maxBytes) {
            return if (isArabic) "حجم ملف الجواز يجب أن يكون بين 1 بايت و 5 ميجابايت"
            else "Passport document size must be between 1 byte and 5 MB"
        }
        return null
    }

    fun validatePassportWithRules(
        passportNumber: String,
        nationalityCode: String?,
        rules: PassportRulesConfig?,
        isArabic: Boolean,
        allowEmptyIfMasked: Boolean = false,
    ): String? {
        val clean = normalizeAsciiDigits(passportNumber).trim()
        if (clean.isEmpty()) {
            if (allowEmptyIfMasked) return null
            return if (isArabic) "رقم الجواز مطلوب" else "Passport number is required"
        }
        if (rules == null) {
            return if (!PASSPORT_REGEX.matches(clean)) {
                if (isArabic) "رقم الجواز غير صالح (5 إلى 20 حرفًا/رقمًا)" else "Invalid passport number (5-20 chars)"
            } else null
        }
        val rule = rules.ruleForNationality(nationalityCode)
        val serverMsg = if (isArabic) {
            rule.errorMessageAr.takeIf { it.isNotBlank() } ?: rule.errorMessageEn.takeIf { it.isNotBlank() }
        } else {
            rule.errorMessageEn.takeIf { it.isNotBlank() } ?: rule.errorMessageAr.takeIf { it.isNotBlank() }
        }
        if (clean.length < rule.minLength || clean.length > rule.maxLength) {
            return serverMsg ?: if (isArabic) {
                "طول رقم الجواز يجب أن يكون بين ${rule.minLength} و ${rule.maxLength} خانة"
            } else {
                "Passport length must be between ${rule.minLength} and ${rule.maxLength}"
            }
        }
        val regexPattern = rule.regex?.trim()?.takeIf { it.isNotEmpty() }
        if (regexPattern != null) {
            val compiled = runCatching { Regex(regexPattern) }.getOrNull()
            if (compiled != null && !compiled.matches(clean)) {
                return serverMsg ?: if (isArabic) "صيغة رقم الجواز غير مطابقة لقواعد الجنسية"
                else "Passport number does not match country rule"
            }
        } else if (!PASSPORT_REGEX.matches(clean)) {
            return serverMsg ?: if (isArabic) "رقم الجواز غير صالح" else "Invalid passport number"
        }
        return null
    }

    fun validateDynamicPassengerField(
        field: PassengerFieldDef,
        rawValue: String,
        isArabic: Boolean,
    ): String? {
        val value = rawValue.trim()
        if (value.isEmpty()) {
            return if (field.isRequired) {
                field.localizedError(isArabic)
                    ?: if (isArabic) "الحقل ${field.localizedName(true)} مطلوب"
                    else "${field.localizedName(false)} is required"
            } else null
        }
        val minLen = field.minLength
        if (minLen != null && value.length < minLen) {
            return field.localizedError(isArabic)
                ?: if (isArabic) "الحد الأدنى لطول ${field.localizedName(true)} هو $minLen"
                else "Minimum length for ${field.localizedName(false)} is $minLen"
        }
        val maxLen = field.maxLength
        if (maxLen != null && value.length > maxLen) {
            return field.localizedError(isArabic)
                ?: if (isArabic) "الحد الأقصى لطول ${field.localizedName(true)} هو $maxLen"
                else "Maximum length for ${field.localizedName(false)} is $maxLen"
        }
        when (field.fieldType) {
            PassengerFieldType.NUMBER -> {
                val num = normalizeAsciiDigits(value).toDoubleOrNull()
                    ?: return if (isArabic) "أدخل رقمًا صحيحًا" else "Enter a valid number"
                if (field.minValue != null && num < field.minValue) {
                    return field.localizedError(isArabic)
                        ?: if (isArabic) "القيمة أقل من المسموح (${field.minValue})" else "Value below minimum (${field.minValue})"
                }
                if (field.maxValue != null && num > field.maxValue) {
                    return field.localizedError(isArabic)
                        ?: if (isArabic) "القيمة تتجاوز الحد (${field.maxValue})" else "Value exceeds maximum (${field.maxValue})"
                }
            }
            PassengerFieldType.DATE -> {
                if (!isValidDate(value)) {
                    return field.localizedError(isArabic)
                        ?: if (isArabic) "أدخل تاريخًا بصيغة YYYY-MM-DD" else "Enter date as YYYY-MM-DD"
                }
            }
            PassengerFieldType.EMAIL -> {
                if (!isValidEmail(value)) {
                    return field.localizedError(isArabic)
                        ?: if (isArabic) "البريد الإلكتروني غير صالح" else "Invalid email address"
                }
            }
            PassengerFieldType.PHONE -> {
                if (!isValidPhone(value)) {
                    return field.localizedError(isArabic)
                        ?: if (isArabic) "رقم الهاتف غير صالح" else "Invalid phone number"
                }
            }
            else -> Unit
        }
        val pattern = field.inputPattern?.trim()?.takeIf { it.isNotEmpty() }
        if (pattern != null) {
            val regex = runCatching { Regex(pattern) }.getOrNull()
            if (regex != null && !regex.matches(value)) {
                return field.localizedError(isArabic)
                    ?: if (isArabic) "القيمة غير مطابقة للتنسيق المطلوب" else "Invalid format"
            }
        }
        return null
    }

    fun validatePassengerWithServerFields(
        form: PassengerForm,
        activeFields: List<PassengerFieldDef>,
        allConfiguredFields: List<PassengerFieldDef>,
        passportRules: PassportRulesConfig?,
        visaTypes: List<VisaTypeOption>,
        isArabic: Boolean,
        allowEmptyMaskedPassport: Boolean = !form.savedPassengerId.isNullOrBlank() && !form.maskedPassportHint.isNullOrBlank(),
        hasExistingPassportImage: Boolean = false,
    ): PassengerFieldErrors {
        if (activeFields.isEmpty()) return PassengerFieldErrors()

        var fullNameErr: String? = null
        var genderErr: String? = null
        var phoneCodeErr: String? = null
        var phoneErr: String? = null
        var passportErr: String? = null
        var birthDateErr: String? = null
        var birthPlaceErr: String? = null
        var issueDateErr: String? = null
        var issuePlaceErr: String? = null
        val dynamicErrs = mutableMapOf<String, String>()

        var hasVisaTypeActive = false
        var hasVisaNumberActive = false
        val selectedVisa = visaTypes.firstOrNull { it.id == form.visaTypeId }

        for (def in activeFields) {
            when (PassengerFieldSchema.resolveCanonical(def)) {
                CanonicalPassengerField.FULL_NAME_AR -> {
                    val v = form.fullNameAr.trim()
                    val minLen = def.minLength ?: if (def.isRequired) 3 else null
                    val maxLen = def.maxLength
                    fullNameErr = when {
                        v.isEmpty() -> if (def.isRequired) {
                            def.localizedError(isArabic)
                                ?: if (isArabic) "أدخل الاسم الكامل للراكب" else "Enter passenger full name"
                        } else null
                        minLen != null && v.length < minLen ->
                            def.localizedError(isArabic)
                                ?: if (isArabic) "أدخل الاسم الكامل للراكب ($minLen أحرف على الأقل)" else "Enter passenger full name (min $minLen chars)"
                        maxLen != null && v.length > maxLen ->
                            def.localizedError(isArabic)
                                ?: if (isArabic) "الحد الأقصى للاسم هو $maxLen حرفًا" else "Maximum name length is $maxLen"
                        else -> null
                    }
                }
                CanonicalPassengerField.GENDER -> {
                    if (form.gender == null && def.isRequired) {
                        genderErr = def.localizedError(isArabic)
                            ?: if (isArabic) "يرجى اختيار الجنس" else "Please select gender"
                    }
                }
                CanonicalPassengerField.PHONE_COUNTRY_CODE -> {
                    if (form.phoneCountryCode.trim().isEmpty() && def.isRequired) {
                        phoneCodeErr = def.localizedError(isArabic)
                            ?: if (isArabic) "أدخل رمز الدولة" else "Enter country code"
                    }
                }
                CanonicalPassengerField.PHONE -> {
                    val v = form.phone.trim()
                    phoneErr = when {
                        v.isEmpty() -> if (def.isRequired) {
                            def.localizedError(isArabic)
                                ?: if (isArabic) "رقم الهاتف مطلوب" else "Phone number is required"
                        } else null
                        !isValidPhone(v) ->
                            def.localizedError(isArabic)
                                ?: if (isArabic) "رقم الهاتف غير صالح (7 إلى 15 رقمًا)" else "Invalid phone number (7-15 digits)"
                        else -> null
                    }
                }
                CanonicalPassengerField.PASSPORT_NUMBER -> {
                    val v = form.passportNumber.trim()
                    passportErr = when {
                        v.isEmpty() -> {
                            if (def.isRequired && !allowEmptyMaskedPassport) {
                                def.localizedError(isArabic)
                                    ?: if (isArabic) "رقم الجواز مطلوب" else "Passport number is required"
                            } else null
                        }
                        passportRules != null -> {
                            validatePassportWithRules(
                                passportNumber = v,
                                nationalityCode = form.nationalityCode.ifBlank { form.nationalityName },
                                rules = passportRules,
                                isArabic = isArabic,
                                allowEmptyIfMasked = allowEmptyMaskedPassport,
                            )
                        }
                        def.minLength != null || def.maxLength != null || !def.inputPattern.isNullOrBlank() -> {
                            validateDynamicPassengerField(def, v, isArabic)
                        }
                        else -> {
                            validatePassportWithRules(
                                passportNumber = v,
                                nationalityCode = form.nationalityCode.ifBlank { form.nationalityName },
                                rules = null,
                                isArabic = isArabic,
                                allowEmptyIfMasked = allowEmptyMaskedPassport,
                            )
                        }
                    }
                }
                CanonicalPassengerField.BIRTH_DATE -> {
                    val v = form.birthDate.trim()
                    if (v.isEmpty()) {
                        if (def.isRequired) {
                            birthDateErr = def.localizedError(isArabic)
                                ?: if (isArabic) "تاريخ الميلاد مطلوب" else "Birth date is required"
                        }
                    } else {
                        val norm = normalizeAsciiDate(v)
                        birthDateErr = when {
                            !isValidDate(norm) ->
                                def.localizedError(isArabic)
                                    ?: if (isArabic) "أدخل تاريخ الميلاد بصيغة YYYY-MM-DD" else "Enter birth date as YYYY-MM-DD"
                            !isValidPastOrTodayDate(norm) ->
                                def.localizedError(isArabic)
                                    ?: if (isArabic) "تاريخ الميلاد لا يمكن أن يكون في المستقبل" else "Birth date cannot be in the future"
                            else -> null
                        }
                    }
                }
                CanonicalPassengerField.BIRTH_PLACE -> {
                    val v = form.birthPlace.trim()
                    val minLen = def.minLength ?: 2
                    birthPlaceErr = when {
                        v.isEmpty() -> if (def.isRequired) {
                            def.localizedError(isArabic)
                                ?: if (isArabic) "أدخل مكان الميلاد" else "Enter birth place"
                        } else null
                        v.length < minLen ->
                            def.localizedError(isArabic)
                                ?: if (isArabic) "أدخل مكان الميلاد ($minLen أحرف على الأقل)" else "Enter birth place (min $minLen chars)"
                        else -> null
                    }
                }
                CanonicalPassengerField.PASSPORT_ISSUE_DATE -> {
                    val v = form.passportIssueDate.trim()
                    if (v.isEmpty()) {
                        if (def.isRequired) {
                            issueDateErr = def.localizedError(isArabic)
                                ?: if (isArabic) "تاريخ إصدار الجواز مطلوب" else "Passport issue date is required"
                        }
                    } else {
                        val norm = normalizeAsciiDate(v)
                        issueDateErr = when {
                            !isValidDate(norm) ->
                                def.localizedError(isArabic)
                                    ?: if (isArabic) "أدخل تاريخ إصدار الجواز بصيغة YYYY-MM-DD" else "Enter passport issue date as YYYY-MM-DD"
                            !isValidPastOrTodayDate(norm) ->
                                def.localizedError(isArabic)
                                    ?: if (isArabic) "تاريخ إصدار الجواز لا يمكن أن يكون في المستقبل" else "Passport issue date cannot be in the future"
                            else -> null
                        }
                    }
                }
                CanonicalPassengerField.PASSPORT_ISSUE_PLACE -> {
                    val v = form.passportIssuePlace.trim()
                    val minLen = def.minLength ?: 2
                    issuePlaceErr = when {
                        v.isEmpty() -> if (def.isRequired) {
                            def.localizedError(isArabic)
                                ?: if (isArabic) "أدخل مكان إصدار الجواز" else "Enter passport issue place"
                        } else null
                        v.length < minLen ->
                            def.localizedError(isArabic)
                                ?: if (isArabic) "أدخل مكان إصدار الجواز ($minLen أحرف على الأقل)" else "Enter passport issue place (min $minLen chars)"
                        else -> null
                    }
                }
                CanonicalPassengerField.NATIONALITY -> {
                    val v = form.nationalityCode.ifBlank { form.nationalityName }.trim()
                    if (v.isEmpty() && def.isRequired) {
                        dynamicErrs["nationality"] = def.localizedError(isArabic)
                            ?: if (isArabic) "يرجى اختيار الجنسية" else "Please select nationality"
                    }
                }
                CanonicalPassengerField.VISA_TYPE -> {
                    hasVisaTypeActive = true
                    if (form.visaTypeId.trim().isEmpty() && def.isRequired) {
                        dynamicErrs["visa_type"] = def.localizedError(isArabic)
                            ?: if (isArabic) "يرجى اختيار نوع التأشيرة" else "Please select visa type"
                    }
                }
                CanonicalPassengerField.VISA_NUMBER -> {
                    hasVisaNumberActive = true
                    val v = form.visaNumber.trim()
                    if (v.isEmpty()) {
                        if (def.isRequired || selectedVisa?.requiresVisaNumber == true) {
                            dynamicErrs["visa_number"] = def.localizedError(isArabic)
                                ?: if (isArabic) "رقم التأشيرة مطلوب لنوع التأشيرة المحدد" else "Visa number is required"
                        }
                    } else {
                        validateDynamicPassengerField(def, v, isArabic)?.let { msg ->
                            dynamicErrs["visa_number"] = msg
                        }
                    }
                }
                CanonicalPassengerField.PASSPORT_IMAGE -> {
                    if (def.isRequired && form.passportImagePath.isNullOrBlank() && !hasExistingPassportImage) {
                        dynamicErrs["passport_image"] = def.localizedError(isArabic)
                            ?: if (isArabic) "صورة الجواز مطلوبة" else "Passport image is required"
                    }
                }
                CanonicalPassengerField.CONSENT_SAVE -> {
                    if (def.isRequired && !form.consentSave) {
                        dynamicErrs["consent_save"] = def.localizedError(isArabic)
                            ?: if (isArabic) "الموافقة على حفظ بيانات المسافر مطلوبة" else "Consent to save passenger is required"
                    }
                }
                CanonicalPassengerField.CUSTOM -> {
                    val rawVal = form.dynamicFields[def.fieldKey].orEmpty()
                    validateDynamicPassengerField(def, rawVal, isArabic)?.let { msg ->
                        dynamicErrs[def.fieldKey] = msg
                    }
                }
            }
        }

        if (hasVisaTypeActive &&
            !hasVisaNumberActive &&
            !PassengerFieldSchema.isExplicitlyDisabled(allConfiguredFields, CanonicalPassengerField.VISA_NUMBER) &&
            selectedVisa?.requiresVisaNumber == true &&
            form.visaNumber.trim().isEmpty()
        ) {
            dynamicErrs["visa_number"] = if (isArabic) "رقم التأشيرة مطلوب لنوع التأشيرة المحدد" else "Visa number is required"
        }

        return PassengerFieldErrors(
            fullNameAr = fullNameErr,
            gender = genderErr,
            phoneCountryCode = phoneCodeErr,
            phone = phoneErr,
            passportNumber = passportErr,
            birthDate = birthDateErr,
            birthPlace = birthPlaceErr,
            passportIssueDate = issueDateErr,
            passportIssuePlace = issuePlaceErr,
            dynamicErrors = dynamicErrs,
        )
    }
}

sealed interface CoachSlot {
    data class Seat(val seat: BusSeat) : CoachSlot
    data object Aisle : CoachSlot
    data object Empty : CoachSlot
}

data class SeatMapIntegrity(
    val isValid: Boolean,
    val passengerSeatCount: Int,
    val uniqueDisplayNumbersCount: Int,
    val duplicateDisplayNumbers: List<String>,
    val missingSequentialNumbers: List<Int>,
    val outOfRangeNumbers: List<Int>,
)

object SeatLayoutCalculator {
    fun buildGrid(seatMap: SeatMap): List<List<BusSeat?>> {
        val rowCount = seatMap.rows.coerceAtLeast(1)
        val colCount = seatMap.columns.coerceAtLeast(1)
        val byCoord = seatMap.seats.associateBy { it.row to it.column }
        return (1..rowCount).map { r ->
            (1..colCount).map { c -> byCoord[r to c] }
        }
    }

    fun toArabicNumerals(input: String): String {
        if (input.isEmpty()) return input
        val sb = StringBuilder(input.length)
        for (ch in input) {
            if (ch in '0'..'9') {
                sb.append(('٠'.code + (ch - '0')).toChar())
            } else {
                sb.append(ch)
            }
        }
        return sb.toString()
    }

    fun formatSeatDisplay(seatNumber: String, isArabic: Boolean): String =
        if (isArabic) toArabicNumerals(seatNumber) else seatNumber

    private fun cleanSeatText(raw: String): String {
        if (raw.isEmpty()) return raw
        val sb = StringBuilder(raw.length)
        for (ch in raw) {
            if (!ch.isWhitespace() &&
                ch != '\u200E' &&
                ch != '\u200F' &&
                ch != '\u200B' &&
                ch != '\uFEFF' &&
                ch != '\u061C' &&
                ch != '\u00A0'
            ) {
                sb.append(ch)
            }
        }
        return sb.toString()
    }

    fun parseSeatNumericOrder(raw: String): Int? {
        val trimmed = cleanSeatText(raw)
        if (trimmed.isEmpty()) return null
        val normalized = buildString(trimmed.length) {
            for (ch in trimmed) {
                when (ch) {
                    in '0'..'9' -> append(ch)
                    in '٠'..'٩' -> append(('0'.code + (ch - '٠')).toChar())
                    in '۰'..'۹' -> append(('0'.code + (ch - '۰')).toChar())
                    else -> return null
                }
            }
        }
        return normalized.toIntOrNull()
    }

    private fun extractTrailingDigitsIfOutOfRange(raw: String, maxAcceptableNum: Int): Boolean {
        val cleaned = cleanSeatText(raw)
        val digits = buildString {
            for (ch in cleaned) {
                when (ch) {
                    in '0'..'9' -> append(ch)
                    in '٠'..'٩' -> append(('0'.code + (ch - '٠')).toChar())
                    in '۰'..'۹' -> append(('0'.code + (ch - '۰')).toChar())
                }
            }
        }
        if (digits.length < 3) return false
        val num = digits.toIntOrNull() ?: return false
        return num > maxAcceptableNum
    }

    private val STRUCTURAL_SEAT_TYPES = setOf(
        SeatType.EMPTY,
        SeatType.AISLE,
        SeatType.DRIVER,
        SeatType.DOOR,
    )

    fun hasDistinctGridCoordinates(seats: List<BusSeat>, seatMapRows: Int): Boolean {
        val passengerSeats = seats.filter { it.type !in STRUCTURAL_SEAT_TYPES }
        if (passengerSeats.isEmpty()) return false
        val hasNonTrivialCoords = seats.any { it.row > 1 || it.column > 1 } || seatMapRows > 1
        if (!hasNonTrivialCoords) return false
        val coords = passengerSeats.map { it.row to it.column }
        return coords.toSet().size == coords.size
    }

    private fun visualColumnRank(column: Int, usesCenterCol5: Boolean): Int =
        if (usesCenterCol5 && column == 5) 5 else column * 2

    fun assignSequentialDisplayNumbers(
        seats: List<BusSeat>,
        layoutType: SeatLayoutType = SeatLayoutType.AUTO,
        numberingMode: SeatNumberingMode = SeatNumberingMode.AUTO,
        driverOnLeft: Boolean = true,
    ): List<BusSeat> {
        if (seats.isEmpty()) return seats
        val passengerEntries = seats.mapIndexedNotNull { idx, seat ->
            if (seat.type in STRUCTURAL_SEAT_TYPES) null else idx to seat
        }
        if (passengerEntries.isEmpty()) return seats

        if (numberingMode == SeatNumberingMode.EXPLICIT) {
            val seenExplicit = HashSet<String>(passengerEntries.size)
            val allExplicitValid = passengerEntries.all { (_, seat) ->
                val cleaned = cleanSeatText(seat.seatNumber)
                cleaned.isNotEmpty() && seenExplicit.add(cleaned)
            }
            if (allExplicitValid) {
                return seats.map { seat ->
                    if (seat.displayNumber == seat.seatNumber) seat
                    else seat.copy(displayNumber = seat.seatNumber)
                }
            }
        }

        val maxRow = seats.maxOfOrNull { it.row } ?: 1
        val hasGrid = hasDistinctGridCoordinates(seats, maxRow)
        val groupedByRow = passengerEntries.groupBy { it.second.row }
        val isCanonical52 = numberingMode == SeatNumberingMode.CANONICAL_52 ||
            (numberingMode == SeatNumberingMode.AUTO && (
                layoutType == SeatLayoutType.COACH_52 ||
                    (hasGrid && passengerEntries.size == 52 && groupedByRow.size == 13)
                ))

        val maxAcceptableNum = passengerEntries.size.coerceAtLeast(1)
        val seenRaw = HashSet<String>()
        var needsSequential = passengerEntries.any { (_, seat) ->
            val raw = cleanSeatText(seat.seatNumber)
            if (raw.isEmpty() || !seenRaw.add(raw)) {
                true
            } else {
                val numeric = parseSeatNumericOrder(raw)
                if (numeric != null) {
                    numeric <= 0 || numeric > maxAcceptableNum
                } else {
                    extractTrailingDigitsIfOutOfRange(raw, maxAcceptableNum)
                }
            }
        }

        if (!needsSequential && hasGrid && numberingMode != SeatNumberingMode.SEQUENTIAL) {
            val maxCol = passengerEntries.maxOfOrNull { it.second.column } ?: 1
            if (isCanonical52) {
                val sortedRows = groupedByRow.keys.sorted()
                val wrongCanonicalOrder = sortedRows.drop(1).any { rowNum ->
                    val cols = groupedByRow.getValue(rowNum).sortedBy { it.second.column }
                    if (cols.size < 2) false
                    else {
                        val nums = cols.mapNotNull { parseSeatNumericOrder(it.second.seatNumber) }
                        nums.size == cols.size && nums.zipWithNext().any { (a, b) -> a < b }
                    }
                }
                if (wrongCanonicalOrder) {
                    needsSequential = true
                }
            } else if (groupedByRow.size >= 3 && maxCol >= 3) {
                // Detect straight row-by-row 1..N numbering (e.g. row 2 ordered 5,6,7,8 instead of serpentine 8,7,6,5)
                val sortedRows = groupedByRow.keys.sorted()
                val oddRowsAscending = sortedRows
                    .filterIndexed { rowIdx, _ -> rowIdx % 2 == 1 }
                    .mapNotNull { rowNum ->
                        val cols = groupedByRow.getValue(rowNum).sortedBy { it.second.column }
                        if (cols.size < 2) null
                        else {
                            val nums = cols.mapNotNull { parseSeatNumericOrder(it.second.seatNumber) }
                            if (nums.size == cols.size) nums.zipWithNext().all { (a, b) -> a < b } else null
                        }
                    }
                if (oddRowsAscending.isNotEmpty() && oddRowsAscending.all { it }) {
                    needsSequential = true
                }
            }
        }

        if (!needsSequential) {
            return seats.map { seat ->
                if (seat.displayNumber == seat.seatNumber) seat
                else seat.copy(displayNumber = seat.seatNumber)
            }
        }

        val assignedNumbers = HashMap<Int, String>(passengerEntries.size)

        if (hasGrid) {
            val standardGridRows = groupedByRow.values.filter { it.size <= 4 }
            val usesCol3AsAisle = standardGridRows.isNotEmpty() &&
                standardGridRows.all { row -> row.none { it.second.column == 3 } } &&
                standardGridRows.any { row -> row.any { it.second.column == 5 } }
            val usesCenterCol5 = !usesCol3AsAisle && groupedByRow.values.any { row ->
                row.size >= 5 && row.any { it.second.column == 5 } && row.any { it.second.column == 3 }
            }
            val sortedRowKeys = groupedByRow.keys.sorted()
            var seq = 1
            sortedRowKeys.forEachIndexed { rowIdx, rowNum ->
                val rowEntries = groupedByRow.getValue(rowNum)
                val isCenterBack = usesCenterCol5 && rowEntries.size >= 5
                val ltrSorted = rowEntries.sortedWith(
                    compareBy<Pair<Int, BusSeat>>(
                        { visualColumnRank(it.second.column, isCenterBack) },
                        { it.first },
                    ),
                )
                val isFinalFiveSeatBackRow = rowIdx == sortedRowKeys.lastIndex && rowEntries.size >= 5
                val shouldReverse = when {
                    numberingMode == SeatNumberingMode.SEQUENTIAL -> false
                    isCanonical52 -> rowIdx >= 1
                    else -> rowIdx % 2 == 1 || isFinalFiveSeatBackRow
                }
                val ordered = if (shouldReverse) ltrSorted.reversed() else ltrSorted
                ordered.forEach { (originalIdx, _) ->
                    assignedNumbers[originalIdx] = (seq++).toString()
                }
            }
        } else {
            val sortedPassengerIndices = passengerEntries.sortedWith(
                compareBy<Pair<Int, BusSeat>>(
                    { parseSeatNumericOrder(it.second.seatNumber) ?: parseSeatNumericOrder(it.second.id) ?: Int.MAX_VALUE },
                    { it.first },
                ),
            )
            sortedPassengerIndices.forEachIndexed { seqIdx, (originalIdx, _) ->
                assignedNumbers[originalIdx] = (seqIdx + 1).toString()
            }
        }

        return seats.mapIndexed { idx, seat ->
            val display = assignedNumbers[idx] ?: seat.displayNumber
            seat.copy(displayNumber = display)
        }
    }

    fun validateSeatMapIntegrity(seatMap: SeatMap): SeatMapIntegrity {
        val passengerSeats = seatMap.seats.filter { it.type !in STRUCTURAL_SEAT_TYPES }
        val passengerCount = passengerSeats.size
        if (passengerCount == 0) {
            return SeatMapIntegrity(
                isValid = false,
                passengerSeatCount = 0,
                uniqueDisplayNumbersCount = 0,
                duplicateDisplayNumbers = emptyList(),
                missingSequentialNumbers = emptyList(),
                outOfRangeNumbers = emptyList(),
            )
        }

        val cleanedLabels = passengerSeats.map { cleanSeatText(it.displayNumber) }
        val labelCounts = cleanedLabels.groupingBy { it }.eachCount()
        val duplicateLabels = labelCounts
            .filter { (label, count) -> label.isNotEmpty() && count > 1 }
            .keys
            .sorted()
        val uniqueCount = cleanedLabels.filter { it.isNotEmpty() }.toSet().size
        val hasBlankLabels = cleanedLabels.any { it.isEmpty() }

        if (seatMap.numberingMode == SeatNumberingMode.EXPLICIT) {
            return SeatMapIntegrity(
                isValid = !hasBlankLabels && duplicateLabels.isEmpty(),
                passengerSeatCount = passengerCount,
                uniqueDisplayNumbersCount = uniqueCount,
                duplicateDisplayNumbers = duplicateLabels,
                missingSequentialNumbers = emptyList(),
                outOfRangeNumbers = emptyList(),
            )
        }

        val maxAllowed = (seatMap.totalCapacity ?: passengerCount).coerceAtLeast(passengerCount)
        val parsedNums = cleanedLabels.mapNotNull { parseSeatNumericOrder(it) }
        val outOfRange = parsedNums.filter { it < 1 || it > maxAllowed }.distinct().sorted()
        val presentSet = parsedNums.toSet()
        val missing = (1..passengerCount).filter { it !in presentSet }
        val allNumeric = parsedNums.size == passengerCount

        val isValid = !hasBlankLabels &&
            duplicateLabels.isEmpty() &&
            allNumeric &&
            outOfRange.isEmpty() &&
            missing.isEmpty()

        return SeatMapIntegrity(
            isValid = isValid,
            passengerSeatCount = passengerCount,
            uniqueDisplayNumbersCount = uniqueCount,
            duplicateDisplayNumbers = duplicateLabels,
            missingSequentialNumbers = missing,
            outOfRangeNumbers = outOfRange,
        )
    }

    fun buildCoachRows(seatMap: SeatMap): List<List<CoachSlot>> {
        if (seatMap.seats.isEmpty()) return emptyList()

        val passengerSeats = seatMap.seats.filter { it.type !in STRUCTURAL_SEAT_TYPES }
        val hasDistinctCoords = hasDistinctGridCoordinates(seatMap.seats, seatMap.rows)

        // Canonical 52-seat coach layout matching standard RTL coach numbering when server does not supply explicit grid coordinates:
        // Row 1: [1, Empty, Aisle, 2, 3]
        // Rows 2..12: [4r-1, 4r-2, Aisle, 4r-3, 4r-4] (e.g. [7,6 | 5,4] ... [47,46 | 45,44])
        // Row 13 (5-seat back row): [52, 51, 50, 49, 48]
        val isCanonical52Unpositioned = !hasDistinctCoords &&
            (passengerSeats.size == 52 || seatMap.layoutType == SeatLayoutType.COACH_52) &&
            seatMap.numberingMode != SeatNumberingMode.SEQUENTIAL
        if (isCanonical52Unpositioned && passengerSeats.size == 52) {
            val bySeatNum = mutableMapOf<Int, BusSeat>()
            for (seat in passengerSeats) {
                val n = parseSeatNumericOrder(seat.displayNumber)
                    ?: parseSeatNumericOrder(seat.seatNumber)
                    ?: parseSeatNumericOrder(seat.id)
                if (n != null && n in 1..52 && !bySeatNum.containsKey(n)) {
                    bySeatNum[n] = seat
                }
            }
            if (bySeatNum.size == 52) {
                val rows = mutableListOf<List<CoachSlot>>()
                rows += listOf(
                    CoachSlot.Seat(bySeatNum.getValue(1)),
                    CoachSlot.Empty,
                    CoachSlot.Aisle,
                    CoachSlot.Seat(bySeatNum.getValue(2)),
                    CoachSlot.Seat(bySeatNum.getValue(3)),
                )
                for (r in 2..12) {
                    val base = r * 4
                    rows += listOf(
                        CoachSlot.Seat(bySeatNum.getValue(base - 1)),
                        CoachSlot.Seat(bySeatNum.getValue(base - 2)),
                        CoachSlot.Aisle,
                        CoachSlot.Seat(bySeatNum.getValue(base - 3)),
                        CoachSlot.Seat(bySeatNum.getValue(base - 4)),
                    )
                }
                rows += listOf(
                    CoachSlot.Seat(bySeatNum.getValue(52)),
                    CoachSlot.Seat(bySeatNum.getValue(51)),
                    CoachSlot.Seat(bySeatNum.getValue(50)),
                    CoachSlot.Seat(bySeatNum.getValue(49)),
                    CoachSlot.Seat(bySeatNum.getValue(48)),
                )
                return if (seatMap.driverOnLeft) rows else rows.map { it.reversed() }
            }
        }

        // Unpositioned layouts (32-seat, 2+1, 1+2, 1+1, or arbitrary seat count without distinct row/col metadata)
        if (!hasDistinctCoords) {
            val orderedSeats = (if (passengerSeats.isNotEmpty()) passengerSeats else seatMap.seats)
                .sortedWith(
                    compareBy<BusSeat>(
                        { parseSeatNumericOrder(it.displayNumber) ?: parseSeatNumericOrder(it.seatNumber) ?: Int.MAX_VALUE },
                    ),
                )
            val cols = seatMap.columns
            val (leftCount, rightCount) = when (seatMap.layoutType) {
                SeatLayoutType.ONE_PLUS_ONE -> 1 to 1
                SeatLayoutType.ONE_PLUS_TWO -> 1 to 2
                SeatLayoutType.TWO_PLUS_ONE -> 2 to 1
                SeatLayoutType.TWO_PLUS_TWO, SeatLayoutType.COACH_52 -> 2 to 2
                SeatLayoutType.AUTO, SeatLayoutType.CUSTOM -> when {
                    cols == 2 || (seatMap.aisleAfterColumn == 1 && cols <= 2) -> 1 to 1
                    cols == 3 && seatMap.aisleAfterColumn == 1 -> 1 to 2
                    cols == 3 -> 2 to 1
                    else -> 2 to 2
                }
            }
            val perRow = leftCount + rightCount
            val rawChunks = if (perRow == 4 && orderedSeats.size >= 9 && orderedSeats.size % 4 == 1) {
                val head = orderedSeats.dropLast(5).chunked(4)
                head + listOf(orderedSeats.takeLast(5))
            } else {
                orderedSeats.chunked(perRow)
            }
            val useSerpentine = seatMap.numberingMode != SeatNumberingMode.SEQUENTIAL
            return rawChunks.mapIndexed { rowIdx, chunk ->
                val rowChunk = if (useSerpentine && rowIdx % 2 == 1) chunk.reversed() else chunk
                val rowSlots = if (rowChunk.size == 5 && perRow == 4) {
                    rowChunk.map { CoachSlot.Seat(it) }
                } else {
                    val slots = mutableListOf<CoachSlot>()
                    for (i in 0 until leftCount) {
                        slots += rowChunk.getOrNull(i)?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty
                    }
                    slots += CoachSlot.Aisle
                    for (i in 0 until rightCount) {
                        slots += rowChunk.getOrNull(leftCount + i)?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty
                    }
                    slots
                }
                if (seatMap.driverOnLeft) rowSlots else rowSlots.reversed()
            }
        }

        // Explicit distinct grid coordinates (supports 52, 32, 2+2, 2+1, 1+2, 1+1, explicit AISLE, custom back row)
        val maxRow = seatMap.seats.maxOfOrNull { it.row }?.coerceAtLeast(seatMap.rows) ?: seatMap.rows
        val maxCol = seatMap.seats.maxOfOrNull { it.column }?.coerceAtLeast(seatMap.columns) ?: seatMap.columns
        val grouped = seatMap.seats.groupBy { it.row }

        val hasExplicitAisleCells = seatMap.seats.any { it.type == SeatType.AISLE }
        if (hasExplicitAisleCells) {
            val aisleCols = seatMap.seats.filter { it.type == SeatType.AISLE }.map { it.column }.toSet()
            return (1..maxRow).mapNotNull { r ->
                val rowSeats = grouped[r]?.sortedBy { it.column }.orEmpty()
                if (rowSeats.isEmpty()) return@mapNotNull null
                val byCol = rowSeats.associateBy { it.column }
                val rowSlots = (1..maxCol).map { c ->
                    val seat = byCol[c]
                    when {
                        seat?.type == SeatType.AISLE -> CoachSlot.Aisle
                        seat?.type == SeatType.EMPTY -> CoachSlot.Empty
                        seat != null -> CoachSlot.Seat(seat)
                        c in aisleCols -> CoachSlot.Aisle
                        else -> CoachSlot.Empty
                    }
                }
                if (seatMap.driverOnLeft) rowSlots else rowSlots.reversed()
            }
        }

        val standardRows = grouped.values.filter { row ->
            row.count { it.type !in setOf(SeatType.EMPTY, SeatType.AISLE) } <= 4
        }
        val usesCol3AsAisle = maxCol >= 5 &&
            standardRows.isNotEmpty() &&
            standardRows.all { row -> row.none { it.column == 3 && it.type !in setOf(SeatType.EMPTY, SeatType.AISLE) } } &&
            standardRows.any { row -> row.any { it.column == 5 } }

        val usesCol2AsAisleIn3 = maxCol == 3 &&
            standardRows.isNotEmpty() &&
            standardRows.all { row -> row.none { it.column == 2 && it.type !in setOf(SeatType.EMPTY, SeatType.AISLE) } } &&
            standardRows.any { row -> row.any { it.column == 3 } }
        val usesCol2AsAisleIn4 = maxCol == 4 &&
            standardRows.isNotEmpty() &&
            standardRows.all { row -> row.none { it.column == 2 && it.type !in setOf(SeatType.EMPTY, SeatType.AISLE) } } &&
            standardRows.any { row -> row.any { it.column == 4 } }
        val usesCol3AsAisleIn4 = maxCol == 4 &&
            !usesCol2AsAisleIn4 &&
            standardRows.isNotEmpty() &&
            standardRows.all { row -> row.none { it.column == 3 && it.type !in setOf(SeatType.EMPTY, SeatType.AISLE) } } &&
            standardRows.any { row -> row.any { it.column == 4 } }

        return (1..maxRow).mapNotNull { r ->
            val rowSeats = grouped[r]?.sortedBy { it.column }.orEmpty()
            if (rowSeats.isEmpty()) return@mapNotNull null

            val visibleSeats = rowSeats.filter { it.type !in setOf(SeatType.EMPTY, SeatType.AISLE) }
            val byCol = visibleSeats.associateBy { it.column }

            val rowSlots: List<CoachSlot> = when {
                visibleSeats.size >= 5 -> {
                    if (!usesCol3AsAisle && byCol[5] != null && byCol[3] != null && byCol[4] != null) {
                        listOfNotNull(
                            byCol[1],
                            byCol[2],
                            byCol[5],
                            byCol[3],
                            byCol[4],
                        ).map { CoachSlot.Seat(it) }
                    } else {
                        visibleSeats.map { CoachSlot.Seat(it) }
                    }
                }

                maxCol == 2 -> listOf(
                    byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    CoachSlot.Aisle,
                    byCol[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                )

                maxCol == 3 -> {
                    if (usesCol2AsAisleIn3) {
                        listOf(
                            byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                            CoachSlot.Aisle,
                            byCol[3]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                        )
                    } else if (seatMap.aisleAfterColumn == 1 || seatMap.layoutType == SeatLayoutType.ONE_PLUS_TWO) {
                        listOf(
                            byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                            CoachSlot.Aisle,
                            byCol[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                            byCol[3]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                        )
                    } else {
                        listOf(
                            byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                            byCol[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                            CoachSlot.Aisle,
                            byCol[3]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                        )
                    }
                }

                usesCol2AsAisleIn4 -> listOf(
                    byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    CoachSlot.Aisle,
                    byCol[3]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    byCol[4]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                )

                usesCol3AsAisleIn4 -> listOf(
                    byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    byCol[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    CoachSlot.Aisle,
                    byCol[4]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                )

                usesCol3AsAisle -> listOf(
                    byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    byCol[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    CoachSlot.Aisle,
                    byCol[4]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    byCol[5]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                )

                else -> {
                    val middleSeat = byCol[5]
                    if (middleSeat != null) {
                        listOf(
                            byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                            byCol[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                            CoachSlot.Seat(middleSeat),
                            byCol[3]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                            byCol[4]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                        )
                    } else {
                        val aisleAfter = (seatMap.aisleAfterColumn ?: 2).coerceIn(1, (maxCol - 1).coerceAtLeast(1))
                        val slots = mutableListOf<CoachSlot>()
                        for (c in 1..maxCol.coerceAtMost(4)) {
                            slots += byCol[c]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty
                            if (c == aisleAfter) {
                                slots += CoachSlot.Aisle
                            }
                        }
                        slots
                    }
                }
            }
            if (seatMap.driverOnLeft) rowSlots else rowSlots.reversed()
        }
    }

    fun describeLayout(seatMap: SeatMap, isArabic: Boolean): String {
        val passengerCount = seatMap.seats.count { it.type !in STRUCTURAL_SEAT_TYPES }
        val rows = buildCoachRows(seatMap)
        val typicalAisleRow = rows.firstOrNull { row ->
            CoachSlot.Aisle in row && row.count { it is CoachSlot.Seat } >= 2
        }
        val configLabel = if (typicalAisleRow != null) {
            val aisleIdx = typicalAisleRow.indexOf(CoachSlot.Aisle)
            val leftSeats = typicalAisleRow.subList(0, aisleIdx).count { it is CoachSlot.Seat || it is CoachSlot.Empty }
            val rightSeats = typicalAisleRow.subList(aisleIdx + 1, typicalAisleRow.size).count { it is CoachSlot.Seat || it is CoachSlot.Empty }
            if (isArabic) "${toArabicNumerals(leftSeats.toString())}+${toArabicNumerals(rightSeats.toString())}"
            else "$leftSeats+$rightSeats"
        } else {
            ""
        }
        val countText = if (isArabic) {
            "${toArabicNumerals(passengerCount.toString())} مقعداً"
        } else {
            "$passengerCount seats"
        }
        return if (configLabel.isNotBlank()) {
            val prefix = if (isArabic) "توزيع" else "Layout"
            "$countText • $prefix $configLabel"
        } else {
            countText
        }
    }

    fun isSelectable(seat: BusSeat): Boolean {
        val structural = seat.type in setOf(SeatType.DRIVER, SeatType.AISLE, SeatType.DOOR, SeatType.EMPTY)
        return !structural && seat.status == SeatStatus.AVAILABLE
    }

    fun toggleSelection(
        currentSelected: List<BusSeat>,
        tappedSeat: BusSeat,
        maxPassengers: Int,
    ): List<BusSeat> {
        if (!isSelectable(tappedSeat)) return currentSelected
        val alreadySelected = currentSelected.any { it.id == tappedSeat.id }
        return if (alreadySelected) {
            currentSelected.filterNot { it.id == tappedSeat.id }
        } else if (currentSelected.size < maxPassengers) {
            currentSelected + tappedSeat
        } else {
            currentSelected
        }
    }
}
