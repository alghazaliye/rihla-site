package com.example.core.validation

import com.example.domain.model.BusSeat
import com.example.domain.model.PassengerFieldErrors
import com.example.domain.model.PassengerForm
import com.example.domain.model.SeatMap
import com.example.domain.model.SeatStatus
import com.example.domain.model.SeatType

object Validators {
    private val EMAIL_REGEX = Regex("^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$")
    private val PHONE_REGEX = Regex("^[0-9]{7,15}$")
    private val DATE_REGEX = Regex("^\\d{4}-\\d{2}-\\d{2}$")
    private val PASSPORT_REGEX = Regex("^[A-Za-z0-9-]{5,20}$")
    private val OTP_REGEX = Regex("^[0-9]{4,8}$")

    fun isValidEmail(email: String): Boolean = EMAIL_REGEX.matches(email.trim())

    fun isValidPhone(phone: String): Boolean =
        PHONE_REGEX.matches(phone.trim().replace(" ", "").replace("-", ""))

    fun isValidPassword(password: String, minLength: Int = 8): Boolean =
        password.length >= minLength

    fun isValidOtp(code: String, minLen: Int = 4, maxLen: Int = 8): Boolean {
        val trimmed = code.trim()
        return OTP_REGEX.matches(trimmed) && trimmed.length in minLen..maxLen
    }

    fun isValidDate(date: String): Boolean = DATE_REGEX.matches(date.trim())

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

        val birthDateErr = if (!isValidDate(form.birthDate)) {
            if (isArabic) "أدخل تاريخ الميلاد بصيغة YYYY-MM-DD" else "Enter birth date as YYYY-MM-DD"
        } else null

        val birthPlaceErr = if (form.birthPlace.trim().length < 2) {
            if (isArabic) "أدخل مكان الميلاد" else "Enter birth place"
        } else null

        val issueDateErr = if (!isValidDate(form.passportIssueDate)) {
            if (isArabic) "أدخل تاريخ إصدار الجواز بصيغة YYYY-MM-DD" else "Enter passport issue date as YYYY-MM-DD"
        } else null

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
}

sealed interface CoachSlot {
    data class Seat(val seat: BusSeat) : CoachSlot
    data object Aisle : CoachSlot
    data object Empty : CoachSlot
}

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

    fun parseSeatNumericOrder(raw: String): Int? {
        val trimmed = raw.trim()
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

    fun buildCoachRows(seatMap: SeatMap): List<List<CoachSlot>> {
        if (seatMap.seats.isEmpty()) return emptyList()

        // Canonical 52-seat coach layout matching standard RTL coach numbering:
        // Row 1: [1, Empty, Aisle, 2, 3]
        // Rows 2..12: [4r-1, 4r-2, Aisle, 4r-3, 4r-4] (e.g. [7,6 | 5,4] ... [47,46 | 45,44])
        // Row 13 (5-seat back row): [52, 51, 50, 49, 48]
        val passengerSeats = seatMap.seats.filter {
            it.type !in setOf(SeatType.EMPTY, SeatType.AISLE, SeatType.DRIVER, SeatType.DOOR)
        }
        if (passengerSeats.size == 52) {
            val bySeatNum = mutableMapOf<Int, BusSeat>()
            for (seat in passengerSeats) {
                val n = parseSeatNumericOrder(seat.seatNumber) ?: parseSeatNumericOrder(seat.id)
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
                return rows
            }
        }

        // Canonical 32-seat (2+1) coach layout:
        // Row 1:  [1,  2,  Aisle, 3]
        // Row 2:  [6,  5,  Aisle, 4]
        // Row 3:  [9,  8,  Aisle, 7]
        // Row 4:  [11, 10, Aisle, Empty] (right-side mid door)
        // Row 5:  [13, 12, Aisle, Empty] (right-side mid door)
        // Row 6:  [15, 14, Aisle, 25]
        // Row 7:  [18, 17, Aisle, 16]
        // Row 8:  [21, 20, Aisle, 19]
        // Row 9:  [24, 23, Aisle, 22]
        // Row 10: [28, 27, Aisle, 26]
        // Row 11: [32, 31, 30, 29]
        if (passengerSeats.size == 32) {
            val bySeatNum = mutableMapOf<Int, BusSeat>()
            for (seat in passengerSeats) {
                val n = parseSeatNumericOrder(seat.seatNumber) ?: parseSeatNumericOrder(seat.id)
                if (n != null && n in 1..32 && !bySeatNum.containsKey(n)) {
                    bySeatNum[n] = seat
                }
            }
            if (bySeatNum.size == 32) {
                return listOf(
                    listOf(CoachSlot.Seat(bySeatNum.getValue(1)), CoachSlot.Seat(bySeatNum.getValue(2)), CoachSlot.Aisle, CoachSlot.Seat(bySeatNum.getValue(3))),
                    listOf(CoachSlot.Seat(bySeatNum.getValue(6)), CoachSlot.Seat(bySeatNum.getValue(5)), CoachSlot.Aisle, CoachSlot.Seat(bySeatNum.getValue(4))),
                    listOf(CoachSlot.Seat(bySeatNum.getValue(9)), CoachSlot.Seat(bySeatNum.getValue(8)), CoachSlot.Aisle, CoachSlot.Seat(bySeatNum.getValue(7))),
                    listOf(CoachSlot.Seat(bySeatNum.getValue(11)), CoachSlot.Seat(bySeatNum.getValue(10)), CoachSlot.Aisle, CoachSlot.Empty),
                    listOf(CoachSlot.Seat(bySeatNum.getValue(13)), CoachSlot.Seat(bySeatNum.getValue(12)), CoachSlot.Aisle, CoachSlot.Empty),
                    listOf(CoachSlot.Seat(bySeatNum.getValue(15)), CoachSlot.Seat(bySeatNum.getValue(14)), CoachSlot.Aisle, CoachSlot.Seat(bySeatNum.getValue(25))),
                    listOf(CoachSlot.Seat(bySeatNum.getValue(18)), CoachSlot.Seat(bySeatNum.getValue(17)), CoachSlot.Aisle, CoachSlot.Seat(bySeatNum.getValue(16))),
                    listOf(CoachSlot.Seat(bySeatNum.getValue(21)), CoachSlot.Seat(bySeatNum.getValue(20)), CoachSlot.Aisle, CoachSlot.Seat(bySeatNum.getValue(19))),
                    listOf(CoachSlot.Seat(bySeatNum.getValue(24)), CoachSlot.Seat(bySeatNum.getValue(23)), CoachSlot.Aisle, CoachSlot.Seat(bySeatNum.getValue(22))),
                    listOf(CoachSlot.Seat(bySeatNum.getValue(28)), CoachSlot.Seat(bySeatNum.getValue(27)), CoachSlot.Aisle, CoachSlot.Seat(bySeatNum.getValue(26))),
                    listOf(CoachSlot.Seat(bySeatNum.getValue(32)), CoachSlot.Seat(bySeatNum.getValue(31)), CoachSlot.Seat(bySeatNum.getValue(30)), CoachSlot.Seat(bySeatNum.getValue(29))),
                )
            }
        }

        val hasRowMetadata = seatMap.seats.any { it.row > 1 || it.column > 1 } || seatMap.rows > 1
        if (!hasRowMetadata && seatMap.seats.size > 4) {
            return seatMap.seats.chunked(4).map { chunk ->
                val padded = List(4) { idx -> chunk.getOrNull(idx) }
                listOf(
                    padded[0]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    padded[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    CoachSlot.Aisle,
                    padded[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    padded[3]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                )
            }
        }

        val maxRow = seatMap.seats.maxOfOrNull { it.row }?.coerceAtLeast(seatMap.rows) ?: seatMap.rows
        val maxCol = seatMap.seats.maxOfOrNull { it.column }?.coerceAtLeast(seatMap.columns) ?: seatMap.columns
        val grouped = seatMap.seats.groupBy { it.row }

        val standardRows = grouped.values.filter { row ->
            row.count { it.type !in setOf(SeatType.EMPTY, SeatType.AISLE) } <= 4
        }
        val usesCol3AsAisle = maxCol >= 5 &&
            standardRows.isNotEmpty() &&
            standardRows.all { row -> row.none { it.column == 3 && it.type !in setOf(SeatType.EMPTY, SeatType.AISLE) } } &&
            standardRows.any { row -> row.any { it.column == 5 } }

        return (1..maxRow).mapNotNull { r ->
            val rowSeats = grouped[r]?.sortedBy { it.column }.orEmpty()
            if (rowSeats.isEmpty()) return@mapNotNull null

            val visibleSeats = rowSeats.filter { it.type !in setOf(SeatType.EMPTY, SeatType.AISLE) }
            val byCol = visibleSeats.associateBy { it.column }
            if (visibleSeats.size >= 5) {
                if (!usesCol3AsAisle && byCol[5] != null && byCol[3] != null && byCol[4] != null) {
                    return@mapNotNull listOfNotNull(
                        byCol[1],
                        byCol[2],
                        byCol[5],
                        byCol[3],
                        byCol[4],
                    ).map { CoachSlot.Seat(it) }
                }
                return@mapNotNull visibleSeats.take(5).map { CoachSlot.Seat(it) }
            }

            if (maxCol <= 3) {
                return@mapNotNull listOf(
                    byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    byCol[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    CoachSlot.Aisle,
                    byCol[3]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                )
            }

            if (usesCol3AsAisle) {
                listOf(
                    byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    byCol[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    CoachSlot.Aisle,
                    byCol[4]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    byCol[5]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                )
            } else {
                val middleSeat = byCol[5]
                listOf(
                    byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    byCol[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    if (middleSeat != null) CoachSlot.Seat(middleSeat) else CoachSlot.Aisle,
                    byCol[3]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    byCol[4]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                )
            }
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
