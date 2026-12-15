package com.example.core.validation

import com.example.domain.model.BusSeat
import com.example.domain.model.PassengerFieldErrors
import com.example.domain.model.PassengerForm
import com.example.domain.model.SeatLayoutType
import com.example.domain.model.SeatMap
import com.example.domain.model.SeatNumberingMode
import com.example.domain.model.SeatStatus
import com.example.domain.model.SeatType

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
}

sealed interface CoachSlot {
    data class Seat(val seat: BusSeat) : CoachSlot
    data object Aisle : CoachSlot
    data object Empty : CoachSlot
}

data class SeatMapIntegrityReport(
    val passengerSeatCount: Int,
    val uniqueDisplayNumbersCount: Int,
    val duplicateDisplayNumbers: List<String>,
    val missingSequentialNumbers: List<Int>,
    val outOfRangeNumbers: List<Int>,
    val blankNumbersCount: Int,
    val isValid: Boolean,
)

object SeatLayoutCalculator {
    private val ARABIC_DIGITS = charArrayOf('٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩')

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
        return buildString(input.length) {
            for (ch in input) {
                if (ch in '0'..'9') {
                    append(ARABIC_DIGITS[ch - '0'])
                } else {
                    append(ch)
                }
            }
        }
    }

    fun formatSeatDisplay(seatNumber: String, isArabic: Boolean): String =
        if (isArabic) toArabicNumerals(seatNumber) else seatNumber

    fun parseSeatNumericOrder(raw: String?): Int? {
        val trimmed = raw?.trim().orEmpty()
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

    private fun looksLikeCanonical52Grid(groupedByRow: Map<Int, List<Pair<Int, BusSeat>>>): Boolean {
        if (groupedByRow.size != 13) return false
        val sortedRows = groupedByRow.keys.sorted()
        val firstRow = groupedByRow[sortedRows.first()].orEmpty()
        val lastRow = groupedByRow[sortedRows.last()].orEmpty()
        if (firstRow.size != 3 || lastRow.size != 5) return false
        return sortedRows.drop(1).dropLast(1).all { groupedByRow[it]?.size == 4 }
    }

    fun assignSequentialDisplayNumbers(seats: List<BusSeat>): List<BusSeat> =
        assignSequentialDisplayNumbers(
            seats = seats,
            layoutType = SeatLayoutType.AUTO,
            numberingMode = SeatNumberingMode.AUTO,
            driverOnLeft = true,
        )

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

        val maxAcceptableNum = passengerEntries.size
        val seenRaw = HashSet<String>()
        val numericCodes = ArrayList<Int>(passengerEntries.size)
        var allNumeric = true
        var hasDuplicateOrBlankOrOutOfRange = false

        for ((_, seat) in passengerEntries) {
            val raw = seat.seatNumber.trim()
            if (raw.isEmpty() || !seenRaw.add(raw)) {
                hasDuplicateOrBlankOrOutOfRange = true
            }
            val numeric = parseSeatNumericOrder(raw)
            if (numeric == null) {
                allNumeric = false
            } else {
                numericCodes += numeric
                if (numeric <= 0 || numeric > maxAcceptableNum) {
                    hasDuplicateOrBlankOrOutOfRange = true
                }
            }
        }

        val hasNumericGaps = allNumeric && numericCodes.toSet().size == maxAcceptableNum &&
            (1..maxAcceptableNum).any { it !in numericCodes }

        val forceRenumber = numberingMode == SeatNumberingMode.SERPENTINE ||
            numberingMode == SeatNumberingMode.CANONICAL_52 ||
            numberingMode == SeatNumberingMode.SEQUENTIAL

        val preserveExisting = numberingMode == SeatNumberingMode.EXPLICIT && !hasDuplicateOrBlankOrOutOfRange
        val needsSequential = !preserveExisting && (forceRenumber || hasDuplicateOrBlankOrOutOfRange || hasNumericGaps)

        if (!needsSequential) {
            return seats.map { seat ->
                if (seat.type in STRUCTURAL_SEAT_TYPES || seat.displayNumber == seat.seatNumber) seat
                else seat.copy(displayNumber = seat.seatNumber)
            }
        }

        val maxRow = seats.maxOfOrNull { it.row } ?: 1
        val hasGrid = hasDistinctGridCoordinates(seats, maxRow)
        val assignedNumbers = HashMap<Int, String>(passengerEntries.size)

        if (hasGrid) {
            val groupedByRow = passengerEntries.groupBy { it.second.row }
            val stdGridRows = groupedByRow.values.filter { it.size <= 4 }
            val usesCol3AsAisle = stdGridRows.isNotEmpty() &&
                stdGridRows.all { row -> row.none { it.second.column == 3 } } &&
                stdGridRows.any { row -> row.any { it.second.column == 5 } }
            val usesCenterCol5 = !usesCol3AsAisle && groupedByRow.values.any { row ->
                row.size >= 5 && row.any { it.second.column == 5 } && row.any { it.second.column == 3 }
            }
            val isCanonical52 = numberingMode == SeatNumberingMode.CANONICAL_52 ||
                (numberingMode == SeatNumberingMode.AUTO &&
                    (layoutType == SeatLayoutType.COACH_52 ||
                        (passengerEntries.size == 52 && looksLikeCanonical52Grid(groupedByRow))))

            val sortedRows = groupedByRow.keys.sorted()
            if (isCanonical52 && looksLikeCanonical52Grid(groupedByRow)) {
                // Canonical 52-seat reference coach layout:
                // Row 1: [1, Empty | 2, 3]
                // Rows 2..12: [4r-1, 4r-2 | 4r-3, 4r-4]
                // Row 13 (5-seat rear bench): [52, 51, 50, 49, 48]
                val row1 = groupedByRow.getValue(sortedRows.first())
                    .sortedWith(compareBy({ visualColumnRank(it.second.column, false) }, { it.first }))
                val row1Ordered = if (driverOnLeft) row1 else row1.reversed()
                row1Ordered.forEachIndexed { idx, (origIdx, _) ->
                    assignedNumbers[origIdx] = (idx + 1).toString()
                }

                sortedRows.drop(1).dropLast(1).forEachIndexed { offset, rowNum ->
                    val r = offset + 2
                    val base = r * 4
                    val rowEntries = groupedByRow.getValue(rowNum)
                        .sortedWith(compareBy({ visualColumnRank(it.second.column, false) }, { it.first }))
                    val labels = if (driverOnLeft) {
                        listOf(base - 1, base - 2, base - 3, base - 4)
                    } else {
                        listOf(base - 4, base - 3, base - 2, base - 1)
                    }
                    rowEntries.forEachIndexed { colIdx, (origIdx, _) ->
                        assignedNumbers[origIdx] = labels.getOrElse(colIdx) { base - colIdx }.toString()
                    }
                }

                val lastRow = groupedByRow.getValue(sortedRows.last())
                    .sortedWith(compareBy({ visualColumnRank(it.second.column, usesCenterCol5) }, { it.first }))
                val backLabels = if (driverOnLeft) listOf(52, 51, 50, 49, 48) else listOf(48, 49, 50, 51, 52)
                lastRow.forEachIndexed { colIdx, (origIdx, _) ->
                    assignedNumbers[origIdx] = backLabels.getOrElse(colIdx) { 48 + colIdx }.toString()
                }
            } else {
                var seq = 1
                sortedRows.forEachIndexed { rowIdx, rowNum ->
                    val rowEntries = groupedByRow.getValue(rowNum)
                    val isCenterBack = usesCenterCol5 && rowEntries.size >= 5
                    val ltrSorted = rowEntries.sortedWith(
                        compareBy<Pair<Int, BusSeat>>(
                            { visualColumnRank(it.second.column, isCenterBack) },
                            { it.first },
                        ),
                    )
                    val ordered = when (numberingMode) {
                        SeatNumberingMode.SEQUENTIAL -> if (driverOnLeft) ltrSorted else ltrSorted.reversed()
                        else -> {
                            val reverseRow = if (driverOnLeft) rowIdx % 2 == 1 else rowIdx % 2 == 0
                            if (reverseRow) ltrSorted.reversed() else ltrSorted
                        }
                    }
                    ordered.forEach { (originalIdx, _) ->
                        assignedNumbers[originalIdx] = (seq++).toString()
                    }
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

    fun validateSeatMapIntegrity(seatMap: SeatMap): SeatMapIntegrityReport {
        val passengerSeats = seatMap.seats.filter { it.type !in STRUCTURAL_SEAT_TYPES }
        val counts = linkedMapOf<String, Int>()
        val outOfRange = mutableListOf<Int>()
        val numericValues = HashSet<Int>()
        var allNumeric = passengerSeats.isNotEmpty()
        var blankCount = 0

        for (seat in passengerSeats) {
            val label = seat.displayNumber.ifBlank { seat.seatNumber }.trim()
            if (label.isEmpty()) {
                blankCount++
                allNumeric = false
                continue
            }
            counts[label] = (counts[label] ?: 0) + 1
            val num = parseSeatNumericOrder(label)
            if (num == null) {
                allNumeric = false
            } else {
                numericValues += num
                if (num < 1 || num > passengerSeats.size) {
                    outOfRange += num
                }
            }
        }

        val duplicates = counts.filterValues { it > 1 }.keys.toList()
        val missing = if (allNumeric && passengerSeats.isNotEmpty()) {
            (1..passengerSeats.size).filter { it !in numericValues }
        } else {
            emptyList()
        }

        val isValid = passengerSeats.isNotEmpty() &&
            blankCount == 0 &&
            duplicates.isEmpty() &&
            outOfRange.isEmpty() &&
            missing.isEmpty()

        return SeatMapIntegrityReport(
            passengerSeatCount = passengerSeats.size,
            uniqueDisplayNumbersCount = counts.size,
            duplicateDisplayNumbers = duplicates,
            missingSequentialNumbers = missing,
            outOfRangeNumbers = outOfRange,
            blankNumbersCount = blankCount,
            isValid = isValid,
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
        val useCanonical52 = !hasDistinctCoords &&
            passengerSeats.size == 52 &&
            seatMap.numberingMode != SeatNumberingMode.SERPENTINE &&
            seatMap.numberingMode != SeatNumberingMode.SEQUENTIAL &&
            seatMap.layoutType !in setOf(SeatLayoutType.TWO_PLUS_ONE, SeatLayoutType.ONE_PLUS_TWO, SeatLayoutType.ONE_PLUS_ONE)

        if (useCanonical52) {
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

        // Unpositioned layouts (32-seat 2+2, 32-seat 2+1, 1+2, 1+1, or arbitrary seat count without distinct row/col metadata)
        if (!hasDistinctCoords) {
            val orderedSeats = (if (passengerSeats.isNotEmpty()) passengerSeats else seatMap.seats)
                .sortedWith(
                    compareBy<BusSeat>(
                        { parseSeatNumericOrder(it.displayNumber) ?: parseSeatNumericOrder(it.seatNumber) ?: Int.MAX_VALUE },
                    ),
                )
            val cols = seatMap.columns
            val (leftCount, rightCount) = when {
                seatMap.layoutType == SeatLayoutType.ONE_PLUS_ONE -> 1 to 1
                seatMap.layoutType == SeatLayoutType.ONE_PLUS_TWO -> 1 to 2
                seatMap.layoutType == SeatLayoutType.TWO_PLUS_ONE -> 2 to 1
                seatMap.layoutType == SeatLayoutType.TWO_PLUS_TWO -> 2 to 2
                cols == 2 || (seatMap.aisleAfterColumn == 1 && cols <= 2) -> 1 to 1
                cols == 3 && seatMap.aisleAfterColumn == 1 -> 1 to 2
                cols == 3 -> 2 to 1
                else -> 2 to 2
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
                if (chunk.size == 5 && perRow == 4) {
                    val rowSlots = if (useSerpentine && rowIdx % 2 == 1) {
                        chunk.reversed().map { CoachSlot.Seat(it) }
                    } else {
                        chunk.map { CoachSlot.Seat(it) }
                    }
                    if (seatMap.driverOnLeft) rowSlots else rowSlots.reversed()
                } else {
                    val slotArray = Array<CoachSlot>(perRow) { CoachSlot.Empty }
                    if (useSerpentine && rowIdx % 2 == 1) {
                        for (i in chunk.indices) {
                            slotArray[perRow - 1 - i] = CoachSlot.Seat(chunk[i])
                        }
                    } else {
                        for (i in chunk.indices) {
                            slotArray[i] = CoachSlot.Seat(chunk[i])
                        }
                    }
                    val logicalRow = buildList {
                        for (i in 0 until leftCount) add(slotArray[i])
                        add(CoachSlot.Aisle)
                        for (i in 0 until rightCount) add(slotArray[leftCount + i])
                    }
                    if (seatMap.driverOnLeft) logicalRow else logicalRow.reversed()
                }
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
                (1..maxCol).map { c ->
                    val seat = byCol[c]
                    when {
                        seat?.type == SeatType.AISLE -> CoachSlot.Aisle
                        seat?.type == SeatType.EMPTY -> CoachSlot.Empty
                        seat != null -> CoachSlot.Seat(seat)
                        c in aisleCols -> CoachSlot.Aisle
                        else -> CoachSlot.Empty
                    }
                }
            }
        }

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
                return@mapNotNull visibleSeats.map { CoachSlot.Seat(it) }
            }

            if (maxCol == 2 || seatMap.layoutType == SeatLayoutType.ONE_PLUS_ONE) {
                return@mapNotNull listOf(
                    byCol[1]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                    CoachSlot.Aisle,
                    byCol[2]?.let { CoachSlot.Seat(it) } ?: CoachSlot.Empty,
                )
            }

            if (maxCol == 3) {
                return@mapNotNull if (seatMap.aisleAfterColumn == 1 || seatMap.layoutType == SeatLayoutType.ONE_PLUS_TWO) {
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
        val structural = seat.type in STRUCTURAL_SEAT_TYPES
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
