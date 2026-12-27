package com.example.ui.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import com.example.R
import com.example.core.validation.Validators
import com.example.ui.theme.LocalRihlaSemanticColors
import java.util.Calendar
import java.util.Locale

enum class RihlaDatePickerMode {
    BIRTH_DATE,
    PASSPORT_ISSUE_DATE,
}

@Composable
fun RihlaDatePickerDialog(
    title: String,
    initialDate: String,
    mode: RihlaDatePickerMode,
    isArabic: Boolean,
    darkWebsiteStyle: Boolean = false,
    onDismiss: () -> Unit,
    onConfirm: (String) -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val todayCal = remember { Calendar.getInstance() }
    val currentYear = todayCal.get(Calendar.YEAR)
    val currentMonth = todayCal.get(Calendar.MONTH) + 1
    val currentDay = todayCal.get(Calendar.DAY_OF_MONTH)

    val minYear = when (mode) {
        RihlaDatePickerMode.BIRTH_DATE -> 1925
        RihlaDatePickerMode.PASSPORT_ISSUE_DATE -> (currentYear - 25).coerceAtLeast(1980)
    }
    val maxYear = currentYear

    val parsedInitial = remember(initialDate) { Validators.parseUtcDateParts(initialDate) }
    val defaultYear = when (mode) {
        RihlaDatePickerMode.BIRTH_DATE -> (parsedInitial?.first ?: 1995).coerceIn(minYear, maxYear)
        RihlaDatePickerMode.PASSPORT_ISSUE_DATE -> (parsedInitial?.first ?: currentYear).coerceIn(minYear, maxYear)
    }
    val defaultMonth = when (mode) {
        RihlaDatePickerMode.BIRTH_DATE -> (parsedInitial?.second ?: 1).coerceIn(1, if (defaultYear == currentYear) currentMonth else 12)
        RihlaDatePickerMode.PASSPORT_ISSUE_DATE -> (parsedInitial?.second ?: currentMonth).coerceIn(1, if (defaultYear == currentYear) currentMonth else 12)
    }
    val initialMaxDay = maxDayAllowed(defaultYear, defaultMonth, currentYear, currentMonth, currentDay)
    val defaultDay = when (mode) {
        RihlaDatePickerMode.BIRTH_DATE -> (parsedInitial?.third ?: 1).coerceIn(1, initialMaxDay)
        RihlaDatePickerMode.PASSPORT_ISSUE_DATE -> (parsedInitial?.third ?: currentDay).coerceIn(1, initialMaxDay)
    }

    var selectedYear by remember(initialDate, mode) { mutableIntStateOf(defaultYear) }
    var selectedMonth by remember(initialDate, mode) { mutableIntStateOf(defaultMonth) }
    var selectedDay by remember(initialDate, mode) { mutableIntStateOf(defaultDay) }
    var manualInput by remember(initialDate, mode) {
        mutableStateOf(formatYmd(defaultYear, defaultMonth, defaultDay))
    }
    var manualError by remember { mutableStateOf<String?>(null) }

    fun syncManualFromSpinners(y: Int, m: Int, d: Int) {
        manualInput = formatYmd(y, m, d)
        manualError = null
    }

    fun selectYear(newYear: Int) {
        selectedYear = newYear
        val maxM = if (newYear == currentYear) currentMonth else 12
        if (selectedMonth > maxM) selectedMonth = maxM
        val maxD = maxDayAllowed(newYear, selectedMonth, currentYear, currentMonth, currentDay)
        if (selectedDay > maxD) selectedDay = maxD
        syncManualFromSpinners(selectedYear, selectedMonth, selectedDay)
    }

    fun selectMonth(newMonth: Int) {
        selectedMonth = newMonth
        val maxD = maxDayAllowed(selectedYear, newMonth, currentYear, currentMonth, currentDay)
        if (selectedDay > maxD) selectedDay = maxD
        syncManualFromSpinners(selectedYear, selectedMonth, selectedDay)
    }

    fun selectDay(newDay: Int) {
        selectedDay = newDay
        syncManualFromSpinners(selectedYear, selectedMonth, selectedDay)
    }

    val yearsDesc = remember(minYear, maxYear) { (maxYear downTo minYear).toList() }
    val maxMonthForSelectedYear = if (selectedYear == currentYear) currentMonth else 12
    val monthsList = remember(maxMonthForSelectedYear) { (1..maxMonthForSelectedYear).toList() }
    val maxDayForSelection = remember(selectedYear, selectedMonth) {
        maxDayAllowed(selectedYear, selectedMonth, currentYear, currentMonth, currentDay)
    }
    val daysList = remember(maxDayForSelection) { (1..maxDayForSelection).toList() }

    val yearListState = rememberLazyListState()
    val monthListState = rememberLazyListState()
    val dayListState = rememberLazyListState()

    LaunchedEffect(Unit) {
        val yIdx = yearsDesc.indexOf(selectedYear).coerceAtLeast(0)
        val mIdx = monthsList.indexOf(selectedMonth).coerceAtLeast(0)
        val dIdx = daysList.indexOf(selectedDay).coerceAtLeast(0)
        yearListState.scrollToItem((yIdx - 1).coerceAtLeast(0))
        monthListState.scrollToItem((mIdx - 1).coerceAtLeast(0))
        dayListState.scrollToItem((dIdx - 1).coerceAtLeast(0))
    }

    val surfaceColor = if (darkWebsiteStyle) semantic.tripCardSurface else MaterialTheme.colorScheme.surface
    val innerColor = if (darkWebsiteStyle) semantic.formFieldBg else MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f)
    val borderColor = if (darkWebsiteStyle) semantic.tripCardBorder else MaterialTheme.colorScheme.outlineVariant
    val primaryTextColor = if (darkWebsiteStyle) Color.White else MaterialTheme.colorScheme.onSurface
    val mutedTextColor = if (darkWebsiteStyle) semantic.tripCardTextMuted else MaterialTheme.colorScheme.onSurfaceVariant
    val accentColor = if (darkWebsiteStyle) semantic.tripCardCyanAccent else MaterialTheme.colorScheme.primary
    val selectedChipBg = if (darkWebsiteStyle) semantic.tripCardElectricBlue.copy(alpha = 0.25f) else MaterialTheme.colorScheme.primaryContainer
    val selectedChipText = if (darkWebsiteStyle) Color.White else MaterialTheme.colorScheme.onPrimaryContainer

    Dialog(onDismissRequest = onDismiss) {
        Surface(
            modifier = Modifier
                .fillMaxWidth()
                .testTag("rihla_date_picker_dialog"),
            shape = RoundedCornerShape(24.dp),
            color = surfaceColor,
            border = BorderStroke(1.dp, borderColor),
            shadowElevation = 10.dp,
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(18.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    Icon(
                        imageVector = Icons.Filled.CalendarMonth,
                        contentDescription = null,
                        tint = accentColor,
                        modifier = Modifier.size(22.dp),
                    )
                    Text(
                        text = title,
                        color = primaryTextColor,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                }

                // Direct manual YYYY-MM-DD input (auto-formats digits & syncs selectors)
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    OutlinedTextField(
                        value = manualInput,
                        onValueChange = { raw ->
                            val ascii = Validators.normalizeAsciiDigits(raw)
                            val digitsOnly = ascii.filter { it.isDigit() }.take(8)
                            val formatted = if (ascii.contains('-') || ascii.contains('/')) {
                                ascii.replace('/', '-').take(10)
                            } else {
                                buildString {
                                    digitsOnly.forEachIndexed { idx, ch ->
                                        if (idx == 4 || idx == 6) append('-')
                                        append(ch)
                                    }
                                }
                            }
                            manualInput = formatted
                            val parsed = Validators.parseUtcDateParts(formatted)
                            if (parsed != null && parsed.first in minYear..maxYear && Validators.isValidPastOrTodayDate(formatted)) {
                                selectedYear = parsed.first
                                selectedMonth = parsed.second
                                selectedDay = parsed.third
                                manualError = null
                            } else {
                                manualError = null
                            }
                        },
                        label = {
                            Text(
                                text = "YYYY-MM-DD",
                                color = mutedTextColor,
                                fontSize = 12.sp,
                            )
                        },
                        placeholder = {
                            Text(
                                text = "1995-04-12",
                                color = mutedTextColor.copy(alpha = 0.6f),
                            )
                        },
                        singleLine = true,
                        isError = manualError != null,
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                        textStyle = TextStyle(
                            color = primaryTextColor,
                            fontSize = 15.sp,
                            fontWeight = FontWeight.Bold,
                            textAlign = TextAlign.Center,
                        ),
                        shape = RoundedCornerShape(14.dp),
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedContainerColor = innerColor,
                            unfocusedContainerColor = innerColor,
                            focusedBorderColor = accentColor,
                            unfocusedBorderColor = borderColor,
                            cursorColor = accentColor,
                        ),
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("date_picker_manual_input"),
                    )
                }

                if (manualError != null) {
                    Text(
                        text = manualError!!,
                        color = MaterialTheme.colorScheme.error,
                        fontSize = 12.sp,
                    )
                }

                HorizontalDivider(color = borderColor)

                // Three side-by-side picker columns: Day | Month | Year
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    // Day column
                    DateWheelColumn(
                        header = if (isArabic) "اليوم" else "Day",
                        items = daysList,
                        selectedItem = selectedDay,
                        labelProvider = { d -> String.format(Locale.US, "%02d", d) },
                        listState = dayListState,
                        onSelect = ::selectDay,
                        innerColor = innerColor,
                        borderColor = borderColor,
                        accentColor = accentColor,
                        selectedBg = selectedChipBg,
                        selectedText = selectedChipText,
                        normalText = primaryTextColor,
                        mutedText = mutedTextColor,
                        modifier = Modifier.weight(0.85f),
                    )

                    // Month column
                    DateWheelColumn(
                        header = if (isArabic) "الشهر" else "Month",
                        items = monthsList,
                        selectedItem = selectedMonth,
                        labelProvider = { m -> monthDisplayLabel(m, isArabic) },
                        listState = monthListState,
                        onSelect = ::selectMonth,
                        innerColor = innerColor,
                        borderColor = borderColor,
                        accentColor = accentColor,
                        selectedBg = selectedChipBg,
                        selectedText = selectedChipText,
                        normalText = primaryTextColor,
                        mutedText = mutedTextColor,
                        modifier = Modifier.weight(1.35f),
                    )

                    // Year column
                    DateWheelColumn(
                        header = if (isArabic) "السنة" else "Year",
                        items = yearsDesc,
                        selectedItem = selectedYear,
                        labelProvider = { y -> y.toString() },
                        listState = yearListState,
                        onSelect = ::selectYear,
                        innerColor = innerColor,
                        borderColor = borderColor,
                        accentColor = accentColor,
                        selectedBg = selectedChipBg,
                        selectedText = selectedChipText,
                        normalText = primaryTextColor,
                        mutedText = mutedTextColor,
                        modifier = Modifier.weight(1.05f),
                    )
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.End,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    TextButton(
                        onClick = onDismiss,
                        modifier = Modifier.testTag("date_picker_cancel_button"),
                    ) {
                        Text(
                            text = stringResource(R.string.cancel),
                            color = mutedTextColor,
                        )
                    }
                    Spacer(Modifier.width(8.dp))
                    Button(
                        onClick = {
                            val normalizedManual = Validators.normalizeAsciiDate(manualInput)
                            val parsed = Validators.parseUtcDateParts(normalizedManual)
                            if (parsed != null && parsed.first in minYear..maxYear && Validators.isValidPastOrTodayDate(normalizedManual)) {
                                onConfirm(formatYmd(parsed.first, parsed.second, parsed.third))
                            } else if (manualInput.isNotBlank() && parsed == null) {
                                manualError = if (isArabic) {
                                    "تاريخ غير صالح، استخدم الصيغة YYYY-MM-DD"
                                } else {
                                    "Invalid date, use YYYY-MM-DD"
                                }
                            } else if (parsed != null && !Validators.isValidPastOrTodayDate(normalizedManual)) {
                                manualError = if (isArabic) {
                                    "لا يمكن اختيار تاريخ في المستقبل"
                                } else {
                                    "Date cannot be in the future"
                                }
                            } else {
                                onConfirm(formatYmd(selectedYear, selectedMonth, selectedDay))
                            }
                        },
                        shape = RoundedCornerShape(12.dp),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = if (darkWebsiteStyle) semantic.tripCardElectricBlue else MaterialTheme.colorScheme.primary,
                            contentColor = Color.White,
                        ),
                        modifier = Modifier.testTag("date_picker_confirm_button"),
                    ) {
                        Text(
                            text = stringResource(R.string.confirm),
                            fontWeight = FontWeight.Bold,
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun <T> DateWheelColumn(
    header: String,
    items: List<T>,
    selectedItem: T,
    labelProvider: (T) -> String,
    listState: androidx.compose.foundation.lazy.LazyListState,
    onSelect: (T) -> Unit,
    innerColor: Color,
    borderColor: Color,
    accentColor: Color,
    selectedBg: Color,
    selectedText: Color,
    normalText: Color,
    mutedText: Color,
    modifier: Modifier = Modifier,
) {
    Column(
        modifier = modifier,
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Text(
            text = header,
            color = mutedText,
            fontSize = 11.5.sp,
            fontWeight = FontWeight.SemiBold,
        )
        Surface(
            modifier = Modifier
                .fillMaxWidth()
                .height(176.dp),
            shape = RoundedCornerShape(14.dp),
            color = innerColor,
            border = BorderStroke(1.dp, borderColor),
        ) {
            LazyColumn(
                state = listState,
                modifier = Modifier.padding(4.dp),
                verticalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                items(items) { item ->
                    val isSelected = item == selectedItem
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(10.dp))
                            .background(if (isSelected) selectedBg else Color.Transparent)
                            .clickable { onSelect(item) }
                            .padding(vertical = 8.dp, horizontal = 6.dp),
                        contentAlignment = Alignment.Center,
                    ) {
                        Text(
                            text = labelProvider(item),
                            color = if (isSelected) selectedText else normalText,
                            fontSize = 12.5.sp,
                            fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                            textAlign = TextAlign.Center,
                        )
                    }
                }
            }
        }
    }
}

private fun formatYmd(year: Int, month: Int, day: Int): String =
    String.format(Locale.US, "%04d-%02d-%02d", year, month, day)

private fun maxDayAllowed(
    year: Int,
    month: Int,
    currentYear: Int,
    currentMonth: Int,
    currentDay: Int,
): Int {
    val daysInMonth = when (month) {
        1, 3, 5, 7, 8, 10, 12 -> 31
        4, 6, 9, 11 -> 30
        2 -> if ((year % 4 == 0 && year % 100 != 0) || (year % 400 == 0)) 29 else 28
        else -> 30
    }
    return if (year == currentYear && month == currentMonth) {
        daysInMonth.coerceAtMost(currentDay)
    } else {
        daysInMonth
    }
}

private fun monthDisplayLabel(month: Int, isArabic: Boolean): String = if (isArabic) {
    when (month) {
        1 -> "01 يناير"
        2 -> "02 فبراير"
        3 -> "03 مارس"
        4 -> "04 أبريل"
        5 -> "05 مايو"
        6 -> "06 يونيو"
        7 -> "07 يوليو"
        8 -> "08 أغسطس"
        9 -> "09 سبتمبر"
        10 -> "10 أكتوبر"
        11 -> "11 نوفمبر"
        12 -> "12 ديسمبر"
        else -> month.toString()
    }
} else {
    when (month) {
        1 -> "01 Jan"
        2 -> "02 Feb"
        3 -> "03 Mar"
        4 -> "04 Apr"
        5 -> "05 May"
        6 -> "06 Jun"
        7 -> "07 Jul"
        8 -> "08 Aug"
        9 -> "09 Sep"
        10 -> "10 Oct"
        11 -> "11 Nov"
        12 -> "12 Dec"
        else -> month.toString()
    }
}
