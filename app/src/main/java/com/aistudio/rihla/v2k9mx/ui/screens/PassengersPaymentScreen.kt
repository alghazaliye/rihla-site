package com.aistudio.rihla.v2k9mx.ui.screens

import android.app.DatePickerDialog
import androidx.activity.compose.BackHandler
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
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.AccountBalance
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.ContentCopy
import androidx.compose.material.icons.filled.CreditCard
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.Female
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Male
import androidx.compose.material.icons.filled.Payments
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.ReceiptLong
import androidx.compose.material.icons.filled.Storefront
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CheckboxDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.aistudio.rihla.v2k9mx.R
import com.aistudio.rihla.v2k9mx.data.BankAccountOption
import com.aistudio.rihla.v2k9mx.data.PassengerDraft
import com.aistudio.rihla.v2k9mx.data.PaymentChannelOption
import com.aistudio.rihla.v2k9mx.data.PhoneCountry
import com.aistudio.rihla.v2k9mx.ui.BookingExtrasState
import com.aistudio.rihla.v2k9mx.ui.theme.BrandBlue
import com.aistudio.rihla.v2k9mx.ui.theme.BrandNavy
import com.aistudio.rihla.v2k9mx.ui.theme.BrandSkyTint
import com.aistudio.rihla.v2k9mx.ui.theme.LightBorder
import com.aistudio.rihla.v2k9mx.ui.theme.LightSurfaceAlt
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccess
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccessSoft
import java.util.Calendar
import java.util.Locale
import kotlin.math.round

private fun formatCheckoutPrice(amount: Double, currencyCode: String): String {
    val formatted = if (amount == round(amount)) {
        amount.toInt().toString()
    } else {
        String.format(Locale.US, "%.2f", amount)
    }
    val label = when (currencyCode.uppercase(Locale.US)) {
        "SAR" -> "ر.س"
        "YER" -> "ر.ي"
        "USD" -> "دولار"
        else -> currencyCode
    }
    return "$formatted $label"
}

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun PassengersPaymentScreen(
    state: BookingExtrasState,
    phoneCountries: List<PhoneCountry>,
    isLoggedIn: Boolean,
    onBack: () -> Unit,
    onUpdatePassenger: (Int, PassengerDraft) -> Unit,
    onSelectPaymentChannel: (String) -> Unit,
    onSelectBank: (BankAccountOption) -> Unit,
    onTransferReferenceChanged: (String) -> Unit,
    onSubmitBooking: () -> Unit,
    onNotifyCopied: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    BackHandler(onBack = onBack)

    val trip = state.activeTrip
    val unitPrice = trip?.priceAmount ?: 0.0
    val totalPrice = state.selectedSeats.sumOf { it.priceAmount ?: unitPrice }
    val currency = state.seatMap?.currencyCode ?: trip?.currency ?: "SAR"
    val selectedChannel = state.paymentChannels.firstOrNull { it.code == state.selectedPaymentCode }
    var countryPickerForIndex by remember { mutableStateOf<Int?>(null) }

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        // Header
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .background(MaterialTheme.colorScheme.surface)
                .padding(horizontal = 8.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(
                onClick = onBack,
                modifier = Modifier.testTag("checkout_back_button")
            ) {
                Icon(
                    imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                    contentDescription = stringResource(R.string.cd_back),
                    tint = BrandNavy
                )
            }
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = "بيانات الركاب والدفع",
                    style = MaterialTheme.typography.titleLarge,
                    color = BrandNavy,
                    fontWeight = FontWeight.ExtraBold
                )
                if (trip != null) {
                    Text(
                        text = "${trip.originCity} ← ${trip.destinationCity} • ${state.selectedSeats.size} مقعد",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
        }
        HorizontalDivider(color = LightBorder)

        LazyColumn(
            modifier = Modifier.weight(1f),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 14.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            // Trip summary card
            if (trip != null) {
                item {
                    Surface(
                        shape = RoundedCornerShape(22.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(1.dp, LightBorder),
                        shadowElevation = 2.dp,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(
                            modifier = Modifier.padding(14.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                Box(
                                    modifier = Modifier
                                        .size(40.dp)
                                        .clip(CircleShape)
                                        .background(BrandSkyTint),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Icon(
                                        imageVector = Icons.Filled.DirectionsBus,
                                        contentDescription = null,
                                        tint = BrandBlue,
                                        modifier = Modifier.size(22.dp)
                                    )
                                }
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(
                                        text = trip.companyName.ifBlank { "شركة نقل" },
                                        fontSize = 14.5.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = BrandNavy
                                    )
                                    Text(
                                        text = "${trip.travelDate} • المغادرة ${trip.departureTime}",
                                        fontSize = 12.sp,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }
                            }
                            FlowRow(
                                horizontalArrangement = Arrangement.spacedBy(6.dp),
                                verticalArrangement = Arrangement.spacedBy(6.dp)
                            ) {
                                state.selectedSeats.forEach { seat ->
                                    Surface(
                                        shape = RoundedCornerShape(10.dp),
                                        color = BrandSkyTint
                                    ) {
                                        Text(
                                            text = "مقعد ${seat.seatNumber}",
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Bold,
                                            color = BrandNavy,
                                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }

            if (!isLoggedIn) {
                item {
                    Surface(
                        shape = RoundedCornerShape(16.dp),
                        color = BrandSkyTint,
                        border = BorderStroke(1.dp, BrandBlue.copy(alpha = 0.25f)),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Row(
                            modifier = Modifier.padding(12.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Filled.Lock,
                                contentDescription = null,
                                tint = BrandBlue,
                                modifier = Modifier.size(18.dp)
                            )
                            Text(
                                text = "يمكنك تعبئة البيانات الآن، وعند تأكيد الحجز سيُطلب تسجيل الدخول مع حفظ مقاعدك.",
                                fontSize = 12.5.sp,
                                color = BrandNavy
                            )
                        }
                    }
                }
            }

            // Section header: passengers
            item {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Icon(Icons.Filled.Person, contentDescription = null, tint = BrandNavy, modifier = Modifier.size(20.dp))
                    Text(
                        text = "بيانات الركاب (${state.passengerDrafts.size})",
                        style = MaterialTheme.typography.titleMedium,
                        color = BrandNavy,
                        fontWeight = FontWeight.ExtraBold
                    )
                }
            }

            itemsIndexed(state.passengerDrafts, key = { _, d -> d.seatId }) { idx, draft ->
                PassengerDraftCard(
                    index = idx,
                    draft = draft,
                    phoneCountries = phoneCountries,
                    onUpdate = { updated -> onUpdatePassenger(idx, updated) },
                    onOpenCountryPicker = { countryPickerForIndex = idx }
                )
            }

            // Section header: payment
            item {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    modifier = Modifier.padding(top = 4.dp)
                ) {
                    Icon(Icons.Filled.Payments, contentDescription = null, tint = BrandNavy, modifier = Modifier.size(20.dp))
                    Text(
                        text = "طريقة الدفع",
                        style = MaterialTheme.typography.titleMedium,
                        color = BrandNavy,
                        fontWeight = FontWeight.ExtraBold
                    )
                }
            }

            item {
                PaymentSectionCard(
                    isLoading = state.isLoadingPaymentOptions,
                    channels = state.paymentChannels,
                    selectedCode = state.selectedPaymentCode,
                    selectedBank = state.selectedBank,
                    transferReference = state.transferReference,
                    onSelectChannel = onSelectPaymentChannel,
                    onSelectBank = onSelectBank,
                    onTransferReferenceChanged = onTransferReferenceChanged,
                    onNotifyCopied = onNotifyCopied
                )
            }

            // Final summary breakdown
            item {
                Surface(
                    shape = RoundedCornerShape(22.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(1.dp, LightBorder),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Column(
                        modifier = Modifier.padding(16.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Text(
                            text = "ملخص الحجز",
                            style = MaterialTheme.typography.titleMedium,
                            color = BrandNavy,
                            fontWeight = FontWeight.ExtraBold
                        )
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Text("عدد المقاعد", color = MaterialTheme.colorScheme.onSurfaceVariant, fontSize = 13.5.sp)
                            Text("${state.selectedSeats.size}", color = BrandNavy, fontWeight = FontWeight.Bold, fontSize = 13.5.sp)
                        }
                        if (selectedChannel != null) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Text("طريقة الدفع", color = MaterialTheme.colorScheme.onSurfaceVariant, fontSize = 13.5.sp)
                                Text(selectedChannel.name, color = BrandNavy, fontWeight = FontWeight.Bold, fontSize = 13.5.sp)
                            }
                        }
                        HorizontalDivider(color = LightBorder)
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text("الإجمالي", color = BrandNavy, fontWeight = FontWeight.ExtraBold, fontSize = 15.sp)
                            Text(
                                text = formatCheckoutPrice(totalPrice, currency),
                                color = BrandBlue,
                                fontWeight = FontWeight.Black,
                                fontSize = 20.sp
                            )
                        }
                    }
                }
            }
        }

        // Sticky submit bar
        Surface(
            color = MaterialTheme.colorScheme.surface,
            shadowElevation = 10.dp,
            border = BorderStroke(1.dp, LightBorder),
            modifier = Modifier.fillMaxWidth()
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 12.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Column {
                    Text(
                        text = "الإجمالي المستحق",
                        fontSize = 11.5.sp,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Text(
                        text = formatCheckoutPrice(totalPrice, currency),
                        fontSize = 18.sp,
                        fontWeight = FontWeight.Black,
                        color = BrandNavy
                    )
                }
                Button(
                    onClick = onSubmitBooking,
                    enabled = !state.isSubmittingBooking,
                    shape = RoundedCornerShape(16.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
                    modifier = Modifier
                        .weight(1f)
                        .height(52.dp)
                        .testTag("confirm_booking_button")
                ) {
                    if (state.isSubmittingBooking) {
                        CircularProgressIndicator(
                            modifier = Modifier.size(22.dp),
                            color = Color.White,
                            strokeWidth = 2.dp
                        )
                    } else {
                        Icon(
                            imageVector = Icons.Filled.CheckCircle,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(Modifier.width(8.dp))
                        Text(
                            text = if (isLoggedIn) "تأكيد الحجز" else "دخول وتأكيد الحجز",
                            color = Color.White,
                            fontWeight = FontWeight.Bold,
                            fontSize = 14.5.sp
                        )
                    }
                }
            }
        }
    }

    val pickerIdx = countryPickerForIndex
    if (pickerIdx != null && pickerIdx in state.passengerDrafts.indices) {
        ModalBottomSheet(
            onDismissRequest = { countryPickerForIndex = null },
            containerColor = MaterialTheme.colorScheme.surface
        ) {
            var q by remember { mutableStateOf("") }
            val filtered = phoneCountries.filter {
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
                                    val cur = state.passengerDrafts[pickerIdx]
                                    onUpdatePassenger(pickerIdx, cur.copy(phoneCountryCode = c.dialCode))
                                    countryPickerForIndex = null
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
private fun PassengerDraftCard(
    index: Int,
    draft: PassengerDraft,
    phoneCountries: List<PhoneCountry>,
    onUpdate: (PassengerDraft) -> Unit,
    onOpenCountryPicker: () -> Unit
) {
    val context = LocalContext.current
    val matchedCountry = phoneCountries.firstOrNull { it.dialCode == draft.phoneCountryCode }

    Surface(
        shape = RoundedCornerShape(22.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, LightBorder),
        shadowElevation = 2.dp,
        modifier = Modifier
            .fillMaxWidth()
            .testTag("passenger_card_$index")
    ) {
        Column(
            modifier = Modifier.padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "الراكب ${index + 1}",
                    style = MaterialTheme.typography.titleMedium,
                    color = BrandNavy,
                    fontWeight = FontWeight.ExtraBold
                )
                Surface(shape = RoundedCornerShape(999.dp), color = BrandSkyTint) {
                    Text(
                        text = "مقعد ${draft.seatNumber}",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold,
                        color = BrandBlue,
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                    )
                }
            }

            OutlinedTextField(
                value = draft.fullNameAr,
                onValueChange = { onUpdate(draft.copy(fullNameAr = it)) },
                label = { Text("الاسم الكامل كما في الهوية / الجواز *") },
                singleLine = true,
                shape = RoundedCornerShape(14.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("passenger_name_$index")
            )

            // Gender chips
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                GenderChip(
                    label = "ذكر",
                    icon = Icons.Filled.Male,
                    selected = draft.gender == "male",
                    onClick = { onUpdate(draft.copy(gender = "male")) },
                    testTag = "passenger_gender_male_$index",
                    modifier = Modifier.weight(1f)
                )
                GenderChip(
                    label = "أنثى",
                    icon = Icons.Filled.Female,
                    selected = draft.gender == "female",
                    onClick = { onUpdate(draft.copy(gender = "female")) },
                    testTag = "passenger_gender_female_$index",
                    modifier = Modifier.weight(1f)
                )
            }

            // Phone + dial code
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Surface(
                    shape = RoundedCornerShape(14.dp),
                    color = LightSurfaceAlt,
                    border = BorderStroke(1.dp, LightBorder),
                    modifier = Modifier
                        .height(56.dp)
                        .clip(RoundedCornerShape(14.dp))
                        .clickable(onClick = onOpenCountryPicker)
                        .testTag("passenger_dial_$index")
                ) {
                    Box(
                        modifier = Modifier.padding(horizontal = 10.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = "${matchedCountry?.flag ?: "🌐"} ${draft.phoneCountryCode}",
                            color = BrandNavy,
                            fontWeight = FontWeight.Bold,
                            fontSize = 13.sp
                        )
                    }
                }
                OutlinedTextField(
                    value = draft.phone,
                    onValueChange = { onUpdate(draft.copy(phone = it.filter { ch -> ch.isDigit() || ch == '+' || ch == ' ' })) },
                    label = { Text("رقم الجوال *") },
                    singleLine = true,
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier
                        .weight(1f)
                        .testTag("passenger_phone_$index")
                )
            }

            OutlinedTextField(
                value = draft.passportNumber,
                onValueChange = { onUpdate(draft.copy(passportNumber = it)) },
                label = { Text("رقم الجواز أو الهوية (اختياري)") },
                singleLine = true,
                shape = RoundedCornerShape(14.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("passenger_passport_$index")
            )

            // Birth date optional field with DatePickerDialog
            OutlinedTextField(
                value = draft.birthDate,
                onValueChange = { onUpdate(draft.copy(birthDate = it)) },
                label = { Text("تاريخ الميلاد (اختياري)") },
                placeholder = { Text("YYYY-MM-DD") },
                singleLine = true,
                trailingIcon = {
                    IconButton(
                        onClick = {
                            val cal = Calendar.getInstance()
                            cal.set(Calendar.YEAR, cal.get(Calendar.YEAR) - 25)
                            DatePickerDialog(
                                context,
                                { _, y, m, d ->
                                    onUpdate(draft.copy(birthDate = String.format(Locale.US, "%04d-%02d-%02d", y, m + 1, d)))
                                },
                                cal.get(Calendar.YEAR),
                                cal.get(Calendar.MONTH),
                                cal.get(Calendar.DAY_OF_MONTH)
                            ).show()
                        }
                    ) {
                        Icon(
                            imageVector = Icons.Filled.CalendarMonth,
                            contentDescription = "اختر تاريخ الميلاد",
                            tint = BrandBlue
                        )
                    }
                },
                shape = RoundedCornerShape(14.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("passenger_birthdate_$index")
            )

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(min = 48.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .clickable { onUpdate(draft.copy(consentSave = !draft.consentSave)) },
                verticalAlignment = Alignment.CenterVertically
            ) {
                Checkbox(
                    checked = draft.consentSave,
                    onCheckedChange = { onUpdate(draft.copy(consentSave = it)) },
                    colors = CheckboxDefaults.colors(checkedColor = BrandNavy)
                )
                Text(
                    text = "حفظ بيانات هذا الراكب للحجوزات القادمة",
                    fontSize = 12.5.sp,
                    color = BrandNavy
                )
            }
        }
    }
}

@Composable
private fun GenderChip(
    label: String,
    icon: ImageVector,
    selected: Boolean,
    onClick: () -> Unit,
    testTag: String,
    modifier: Modifier = Modifier
) {
    Surface(
        shape = RoundedCornerShape(14.dp),
        color = if (selected) BrandSkyTint else LightSurfaceAlt,
        border = BorderStroke(if (selected) 1.5.dp else 1.dp, if (selected) BrandBlue else LightBorder),
        modifier = modifier
            .height(48.dp)
            .clip(RoundedCornerShape(14.dp))
            .clickable(onClick = onClick)
            .testTag(testTag)
    ) {
        Row(
            horizontalArrangement = Arrangement.Center,
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier.padding(horizontal = 12.dp)
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = if (selected) BrandBlue else MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.size(18.dp)
            )
            Spacer(Modifier.width(6.dp))
            Text(
                text = label,
                color = if (selected) BrandNavy else MaterialTheme.colorScheme.onSurfaceVariant,
                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                fontSize = 13.5.sp
            )
        }
    }
}

@Composable
private fun PaymentSectionCard(
    isLoading: Boolean,
    channels: List<PaymentChannelOption>,
    selectedCode: String,
    selectedBank: BankAccountOption?,
    transferReference: String,
    onSelectChannel: (String) -> Unit,
    onSelectBank: (BankAccountOption) -> Unit,
    onTransferReferenceChanged: (String) -> Unit,
    onNotifyCopied: (String) -> Unit
) {
    val clipboard = LocalClipboardManager.current

    Surface(
        shape = RoundedCornerShape(22.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, LightBorder),
        shadowElevation = 2.dp,
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(
            modifier = Modifier.padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            when {
                isLoading -> Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 16.dp),
                    horizontalArrangement = Arrangement.Center,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    CircularProgressIndicator(modifier = Modifier.size(22.dp), color = BrandNavy, strokeWidth = 2.dp)
                    Spacer(Modifier.width(10.dp))
                    Text("جارٍ تحميل طرق الدفع المتاحة...", color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
                channels.isEmpty() -> Text(
                    text = "لا توجد طرق دفع مفعّلة حاليًا من المنصة.",
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(vertical = 8.dp)
                )
                else -> {
                    channels.forEach { channel ->
                        val selected = channel.code == selectedCode
                        val icon = when {
                            channel.code.contains("bank", true) -> Icons.Filled.AccountBalance
                            channel.code.contains("gateway", true) -> Icons.Filled.CreditCard
                            channel.code.contains("company", true) || channel.code.contains("agent", true) -> Icons.Filled.Storefront
                            else -> Icons.Filled.Payments
                        }
                        Surface(
                            shape = RoundedCornerShape(16.dp),
                            color = if (selected) BrandSkyTint else LightSurfaceAlt,
                            border = BorderStroke(if (selected) 1.5.dp else 1.dp, if (selected) BrandBlue else LightBorder),
                            modifier = Modifier
                                .fillMaxWidth()
                                .heightIn(min = 54.dp)
                                .clip(RoundedCornerShape(16.dp))
                                .clickable { onSelectChannel(channel.code) }
                                .testTag("payment_channel_${channel.code}")
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                Icon(icon, contentDescription = null, tint = if (selected) BrandBlue else BrandNavy)
                                Text(
                                    text = channel.name,
                                    style = MaterialTheme.typography.bodyLarge,
                                    color = BrandNavy,
                                    fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                                    modifier = Modifier.weight(1f)
                                )
                                if (selected) {
                                    Icon(
                                        imageVector = Icons.Filled.CheckCircle,
                                        contentDescription = "محدد",
                                        tint = BrandBlue,
                                        modifier = Modifier.size(20.dp)
                                    )
                                }
                            }
                        }
                    }

                    val active = channels.firstOrNull { it.code == selectedCode }
                    if (active != null && active.bankAccounts.isNotEmpty()) {
                        HorizontalDivider(color = LightBorder, modifier = Modifier.padding(vertical = 4.dp))
                        Text(
                            text = "اختر الحساب البنكي للتحويل",
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Bold,
                            color = BrandNavy
                        )
                        active.bankAccounts.forEach { bank ->
                            val isBankSelected = selectedBank?.id == bank.id
                            Surface(
                                shape = RoundedCornerShape(16.dp),
                                color = if (isBankSelected) StatusSuccessSoft else LightSurfaceAlt,
                                border = BorderStroke(
                                    if (isBankSelected) 1.5.dp else 1.dp,
                                    if (isBankSelected) StatusSuccess else LightBorder
                                ),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clip(RoundedCornerShape(16.dp))
                                    .clickable { onSelectBank(bank) }
                                    .testTag("bank_option_${bank.id}")
                            ) {
                                Column(
                                    modifier = Modifier.padding(12.dp),
                                    verticalArrangement = Arrangement.spacedBy(4.dp)
                                ) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.SpaceBetween
                                    ) {
                                        Text(
                                            text = bank.bankName,
                                            fontWeight = FontWeight.Bold,
                                            color = BrandNavy,
                                            fontSize = 14.sp
                                        )
                                        IconButton(
                                            onClick = {
                                                val copyVal = bank.iban.ifBlank { bank.accountNumber }
                                                clipboard.setText(AnnotatedString(copyVal))
                                                onNotifyCopied("تم نسخ رقم الحساب: $copyVal")
                                            },
                                            modifier = Modifier.testTag("copy_bank_${bank.id}")
                                        ) {
                                            Icon(
                                                imageVector = Icons.Filled.ContentCopy,
                                                contentDescription = "نسخ رقم الحساب",
                                                tint = BrandBlue,
                                                modifier = Modifier.size(18.dp)
                                            )
                                        }
                                    }
                                    if (bank.accountHolder.isNotBlank()) {
                                        Text(
                                            text = "باسم: ${bank.accountHolder}",
                                            fontSize = 12.5.sp,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant
                                        )
                                    }
                                    if (bank.accountNumber.isNotBlank()) {
                                        Text(
                                            text = "رقم الحساب: ${bank.accountNumber}",
                                            fontSize = 12.5.sp,
                                            fontWeight = FontWeight.SemiBold,
                                            color = BrandNavy
                                        )
                                    }
                                    if (bank.iban.isNotBlank()) {
                                        Text(
                                            text = "IBAN: ${bank.iban}",
                                            fontSize = 11.5.sp,
                                            color = BrandBlue
                                        )
                                    }
                                }
                            }
                        }
                    }

                    if (active?.requiresTransferReference == true) {
                        OutlinedTextField(
                            value = transferReference,
                            onValueChange = onTransferReferenceChanged,
                            label = { Text("رقم المرجع / الحوالة البنكية *") },
                            leadingIcon = { Icon(Icons.Filled.ReceiptLong, contentDescription = null) },
                            singleLine = true,
                            shape = RoundedCornerShape(14.dp),
                            modifier = Modifier
                                .fillMaxWidth()
                                .testTag("transfer_reference_input")
                        )
                    }

                    if (active?.code == "gateway") {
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
                                Icon(Icons.Filled.Lock, contentDescription = null, tint = BrandBlue, modifier = Modifier.size(18.dp))
                                Text(
                                    text = "بعد تأكيد الحجز سيتم تحويلك تلقائيًا إلى صفحة الدفع الإلكتروني الآمنة.",
                                    fontSize = 12.5.sp,
                                    color = BrandNavy
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
