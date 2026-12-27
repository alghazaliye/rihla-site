package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.core.validation.SeatLayoutCalculator
import com.example.core.validation.Validators
import com.example.data.repository.RihlaRepository
import com.example.domain.model.BankAccountOption
import com.example.domain.model.BookingRecord
import com.example.domain.model.BusSeat
import com.example.domain.model.CityOption
import com.example.domain.model.CountryOption
import com.example.domain.model.HostedPaymentAttempt
import com.example.domain.model.PassengerFieldDef
import com.example.domain.model.PassengerFieldErrors
import com.example.domain.model.PassengerFieldSchema
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassportRulesConfig
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.SavedPassenger
import com.example.domain.model.SeatMap
import com.example.domain.model.TripDetail
import com.example.domain.model.TripSearchQuery
import com.example.domain.model.TripSegment
import com.example.domain.model.TripSortOption
import com.example.domain.model.TripSummary
import com.example.domain.model.UserProfile
import com.example.domain.model.VisaTypeOption
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

data class BookingFlowUiState(
    val cities: List<CityOption> = emptyList(),
    val isLoadingCities: Boolean = false,
    val citiesError: String? = null,
    val upcomingTrips: List<TripSummary> = emptyList(),
    val isLoadingUpcomingTrips: Boolean = false,
    val upcomingTripsError: String? = null,
    val searchQuery: TripSearchQuery = TripSearchQuery(
        travelDate = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date()),
        passengersCount = 1,
    ),
    val searchValidationError: String? = null,

    val rawResults: List<TripSummary> = emptyList(),
    val filteredResults: List<TripSummary> = emptyList(),
    val sortOption: TripSortOption = TripSortOption.DEPARTURE_TIME_ASC,
    val selectedCarrierFilter: String? = null,
    val isSearchingTrips: Boolean = false,
    val searchResultsError: String? = null,

    val tripDetail: TripDetail? = null,
    val isLoadingTripDetail: Boolean = false,
    val tripDetailError: String? = null,
    val selectedSegment: TripSegment? = null,

    val seatMap: SeatMap? = null,
    val selectedSeats: List<BusSeat> = emptyList(),
    val isLoadingSeats: Boolean = false,
    val seatsError: String? = null,
    val seatConflictMessage: String? = null,

    val passengers: List<PassengerForm> = emptyList(),
    val passengerErrors: Map<Int, PassengerFieldErrors> = emptyMap(),
    val savedPassengers: List<SavedPassenger> = emptyList(),
    val passengerFields: List<PassengerFieldDef> = emptyList(),
    val isLoadingPassengerFields: Boolean = false,
    val passengerFieldsLoaded: Boolean = false,
    val passengerFieldsError: String? = null,
    val visaTypes: List<VisaTypeOption> = emptyList(),
    val passportRules: PassportRulesConfig? = null,
    val countries: List<CountryOption> = emptyList(),
    val uploadingPassportForIndex: Int? = null,
    val passportUploadError: String? = null,

    val paymentChannels: List<PaymentChannelOption> = emptyList(),
    val isLoadingPaymentChannels: Boolean = false,
    val paymentChannelsError: String? = null,
    val selectedPaymentChannel: PaymentChannelOption? = null,
    val selectedBankAccount: BankAccountOption? = null,
    val transferReference: String = "",
    val receiptUriString: String? = null,
    val receiptFileName: String? = null,
    val receiptError: String? = null,

    val isSubmittingBooking: Boolean = false,
    val bookingSubmissionAttempted: Boolean = false,
    val bookingTimeoutUnconfirmed: Boolean = false,
    val isCheckingPendingBooking: Boolean = false,
    val bookingSubmitError: String? = null,
    val createdBooking: BookingRecord? = null,

    val hostedPaymentAttempt: HostedPaymentAttempt? = null,
    val isCreatingHostedPayment: Boolean = false,
    val isPollingPayment: Boolean = false,
    val hostedPaymentError: String? = null,
) {
    val availableCarriers: List<String>
        get() = rawResults.map { it.carrierName }.filter { it.isNotBlank() }.distinct()
}

class BookingFlowViewModel(
    private val repository: RihlaRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(BookingFlowUiState())
    val uiState: StateFlow<BookingFlowUiState> = _uiState.asStateFlow()

    init {
        loadCities()
        loadUpcomingTrips()
    }

    fun loadCities() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoadingCities = true, citiesError = null) }
            when (val res = repository.getCities()) {
                is ApiResult.Success -> _uiState.update { it.copy(cities = res.data, isLoadingCities = false) }
                is ApiResult.Error -> _uiState.update { it.copy(isLoadingCities = false, citiesError = res.error.userMessage) }
            }
        }
    }

    fun refreshHomeData() {
        loadCities()
        loadUpcomingTrips()
    }

    fun loadUpcomingTrips(limit: Int = 20) {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoadingUpcomingTrips = true, upcomingTripsError = null) }
            when (val res = repository.getUpcomingTrips(limit)) {
                is ApiResult.Success -> _uiState.update {
                    it.copy(
                        upcomingTrips = res.data,
                        isLoadingUpcomingTrips = false,
                        upcomingTripsError = null,
                    )
                }
                is ApiResult.Error -> _uiState.update {
                    it.copy(
                        isLoadingUpcomingTrips = false,
                        upcomingTripsError = res.error.userMessage,
                    )
                }
            }
        }
    }

    fun selectOriginCity(city: CityOption) {
        _uiState.update {
            it.copy(
                searchQuery = it.searchQuery.copy(originCity = city),
                searchValidationError = null,
            )
        }
    }

    fun selectDestinationCity(city: CityOption) {
        _uiState.update {
            it.copy(
                searchQuery = it.searchQuery.copy(destinationCity = city),
                searchValidationError = null,
            )
        }
    }

    fun swapCities() {
        _uiState.update { state ->
            val current = state.searchQuery
            state.copy(
                searchQuery = current.copy(
                    originCity = current.destinationCity,
                    destinationCity = current.originCity,
                ),
                searchValidationError = null,
            )
        }
    }

    fun selectTravelDate(dateFormatted: String) {
        _uiState.update {
            it.copy(
                searchQuery = it.searchQuery.copy(travelDate = dateFormatted),
                searchValidationError = null,
            )
        }
    }

    fun setPassengersCount(count: Int) {
        val clamped = count.coerceIn(1, 10)
        _uiState.update {
            it.copy(searchQuery = it.searchQuery.copy(passengersCount = clamped))
        }
    }

    fun searchTrips(isArabic: Boolean, onNavigateToResults: () -> Unit) {
        val query = _uiState.value.searchQuery
        val validationError = Validators.validateSearchRoute(
            originCityId = query.originCity?.id,
            destinationCityId = query.destinationCity?.id,
            date = query.travelDate,
            isArabic = isArabic,
        )
        if (validationError != null) {
            _uiState.update { it.copy(searchValidationError = validationError) }
            return
        }
        onNavigateToResults()
        executeSearch()
    }

    fun executeSearch() {
        val query = _uiState.value.searchQuery
        val originId = query.originCity?.id ?: return
        val destId = query.destinationCity?.id ?: return

        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    isSearchingTrips = true,
                    searchResultsError = null,
                    rawResults = emptyList(),
                    filteredResults = emptyList(),
                )
            }
            when (
                val res = repository.searchTrips(
                    originCityId = originId,
                    destinationCityId = destId,
                    date = query.travelDate,
                    passengers = query.passengersCount,
                )
            ) {
                is ApiResult.Success -> {
                    _uiState.update { state ->
                        val updated = applySortAndFilter(res.data, state.sortOption, state.selectedCarrierFilter)
                        state.copy(
                            isSearchingTrips = false,
                            rawResults = res.data,
                            filteredResults = updated,
                        )
                    }
                }
                is ApiResult.Error -> {
                    _uiState.update {
                        it.copy(isSearchingTrips = false, searchResultsError = res.error.userMessage)
                    }
                }
            }
        }
    }

    fun updateSortAndFilter(sortOption: TripSortOption, carrierFilter: String?) {
        _uiState.update { state ->
            state.copy(
                sortOption = sortOption,
                selectedCarrierFilter = carrierFilter,
                filteredResults = applySortAndFilter(state.rawResults, sortOption, carrierFilter),
            )
        }
    }

    private fun applySortAndFilter(
        trips: List<TripSummary>,
        sortOption: TripSortOption,
        carrierFilter: String?,
    ): List<TripSummary> {
        val filtered = if (carrierFilter.isNullOrBlank()) {
            trips
        } else {
            trips.filter { it.carrierName == carrierFilter }
        }
        return when (sortOption) {
            TripSortOption.DEPARTURE_TIME_ASC -> filtered.sortedBy { it.departureTime }
            TripSortOption.PRICE_ASC -> filtered.sortedBy { it.priceAmount }
            TripSortOption.PRICE_DESC -> filtered.sortedByDescending { it.priceAmount }
            TripSortOption.AVAILABLE_SEATS_DESC -> filtered.sortedByDescending { it.availableSeats }
        }
    }

    fun openTripForSeatSelection(trip: TripSummary) {
        _uiState.update {
            it.copy(
                tripDetail = TripDetail(
                    summary = trip,
                    stops = emptyList(),
                    segments = emptyList(),
                    amenities = emptyList(),
                    policies = emptyList(),
                ),
                selectedSegment = trip.defaultSegmentId?.let { segId ->
                    TripSegment(
                        id = segId,
                        fromStation = trip.originStationName,
                        toStation = trip.destinationStationName,
                        departureTime = trip.departureTime,
                        arrivalTime = trip.arrivalTime,
                        priceAmount = trip.priceAmount,
                        currencyCode = trip.currencyCode,
                        availableSeats = trip.availableSeats,
                    )
                },
                seatMap = null,
                isLoadingSeats = true,
                seatsError = null,
                selectedSeats = emptyList(),
                passengers = emptyList(),
                passengerErrors = emptyMap(),
                seatConflictMessage = null,
                bookingSubmitError = null,
                bookingTimeoutUnconfirmed = false,
                createdBooking = null,
                hostedPaymentAttempt = null,
                hostedPaymentError = null,
            )
        }
        val initialSegId = trip.defaultSegmentId
        if (!initialSegId.isNullOrBlank()) {
            loadSeatMap(trip.id, initialSegId)
        }
        viewModelScope.launch {
            when (val res = repository.getTripDetail(trip.id)) {
                is ApiResult.Success -> {
                    val detail = res.data
                    val resolvedSegment = _uiState.value.selectedSegment
                        ?: detail.segments.firstOrNull { it.id == detail.summary.defaultSegmentId }
                        ?: detail.segments.firstOrNull()
                    _uiState.update { state ->
                        state.copy(
                            isLoadingTripDetail = false,
                            tripDetail = detail,
                            selectedSegment = state.selectedSegment ?: resolvedSegment,
                        )
                    }
                    if (initialSegId.isNullOrBlank()) {
                        val fallbackSegId = detail.summary.defaultSegmentId ?: resolvedSegment?.id
                        loadSeatMap(trip.id, fallbackSegId)
                    }
                }
                is ApiResult.Error -> {
                    if (initialSegId.isNullOrBlank()) {
                        loadSeatMap(trip.id, null)
                    }
                }
            }
        }
    }

    fun loadTripDetail(tripId: String, preloadedSummary: TripSummary? = null) {
        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    isLoadingTripDetail = preloadedSummary == null,
                    tripDetailError = null,
                    tripDetail = preloadedSummary?.let { summary ->
                        TripDetail(
                            summary = summary,
                            stops = emptyList(),
                            segments = emptyList(),
                            amenities = emptyList(),
                            policies = emptyList(),
                        )
                    },
                    selectedSegment = null,
                    seatMap = null,
                    selectedSeats = emptyList(),
                    passengers = emptyList(),
                    passengerErrors = emptyMap(),
                    bookingSubmitError = null,
                    bookingTimeoutUnconfirmed = false,
                    createdBooking = null,
                    hostedPaymentAttempt = null,
                    hostedPaymentError = null,
                )
            }
            when (val res = repository.getTripDetail(tripId)) {
                is ApiResult.Success -> {
                    val detail = res.data
                    val resolvedSegment = detail.segments.firstOrNull { it.id == detail.summary.defaultSegmentId }
                        ?: if (detail.segments.size == 1) detail.segments.first() else null
                    _uiState.update {
                        it.copy(
                            isLoadingTripDetail = false,
                            tripDetail = detail,
                            selectedSegment = resolvedSegment,
                        )
                    }
                }
                is ApiResult.Error -> {
                    _uiState.update {
                        it.copy(
                            isLoadingTripDetail = false,
                            tripDetailError = if (it.tripDetail == null) res.error.userMessage else null,
                        )
                    }
                }
            }
        }
    }

    fun selectSegment(segment: TripSegment) {
        val tripId = _uiState.value.tripDetail?.summary?.id
        _uiState.update { it.copy(selectedSegment = segment, selectedSeats = emptyList(), passengers = emptyList()) }
        if (!tripId.isNullOrBlank()) {
            loadSeatMap(tripId, segment.id)
        }
    }

    fun loadSeatMap(tripId: String, segmentId: String?, clearConflictMessage: Boolean = true) {
        val resolvedSegmentId = segmentId
            ?: _uiState.value.selectedSegment?.id
            ?: _uiState.value.tripDetail?.summary?.defaultSegmentId
        if (_uiState.value.paymentChannels.isEmpty() && !_uiState.value.isLoadingPaymentChannels) {
            loadPaymentChannels()
        }
        if (!_uiState.value.passengerFieldsLoaded || _uiState.value.visaTypes.isEmpty() || _uiState.value.countries.isEmpty()) {
            loadPassengerBookingMetadata(isAuthenticated = true)
        }
        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    isLoadingSeats = true,
                    seatsError = null,
                    seatConflictMessage = if (clearConflictMessage) null else it.seatConflictMessage,
                )
            }
            when (val res = repository.getSeatMap(tripId, resolvedSegmentId)) {
                is ApiResult.Success -> {
                    val freshMap = res.data
                    // Retain only selected seats that remain AVAILABLE in the refreshed server map
                    val validSelected = _uiState.value.selectedSeats.filter { prev ->
                        freshMap.seats.any { it.id == prev.id && SeatLayoutCalculator.isSelectable(it) }
                    }
                    _uiState.update { state ->
                        val syncedForms = buildSyncedPassengerForms(validSelected, state.passengers)
                        state.copy(
                            isLoadingSeats = false,
                            seatMap = freshMap,
                            selectedSeats = validSelected,
                            passengers = syncedForms,
                        )
                    }
                }
                is ApiResult.Error -> {
                    _uiState.update {
                        it.copy(isLoadingSeats = false, seatsError = res.error.userMessage)
                    }
                }
            }
        }
    }

    fun toggleSeat(seat: BusSeat) {
        _uiState.update { state ->
            val max = state.searchQuery.passengersCount.coerceAtLeast(8).coerceAtMost(8)
            val updated = SeatLayoutCalculator.toggleSelection(state.selectedSeats, seat, max)
            val syncedForms = buildSyncedPassengerForms(updated, state.passengers)
            state.copy(
                selectedSeats = updated,
                passengers = syncedForms,
                passengerErrors = emptyMap(),
                seatConflictMessage = null,
                bookingSubmitError = null,
            )
        }
    }

    private fun buildSyncedPassengerForms(
        seats: List<BusSeat>,
        existing: List<PassengerForm>,
    ): List<PassengerForm> {
        val existingBySeatId = existing.associateBy { it.seatId }
        return seats.map { seat ->
            val resolvedDisplay = seat.displayNumber.ifBlank { seat.seatNumber }
            val prior = existingBySeatId[seat.id]
            prior?.copy(seatNumber = resolvedDisplay) ?: PassengerForm(
                seatId = seat.id,
                seatNumber = resolvedDisplay,
                phoneCountryCode = "+967",
            )
        }
    }

    private fun normalizeBookingSeatDisplays(
        booking: BookingRecord,
        selectedSeats: List<BusSeat>,
    ): BookingRecord {
        if (selectedSeats.isEmpty()) return booking
        val rawToDisplay = buildMap<String, String> {
            selectedSeats.forEach { seat ->
                val display = seat.displayNumber.ifBlank { seat.seatNumber }.trim()
                if (display.isNotEmpty()) {
                    seat.id.trim().takeIf { it.isNotEmpty() }?.let { put(it, display) }
                    seat.seatNumber.trim().takeIf { it.isNotEmpty() }?.let { put(it, display) }
                    put(display, display)
                }
            }
        }
        val normalizedSeats = if (booking.seatNumbers.isNotEmpty()) {
            booking.seatNumbers.map { rawToDisplay[it.trim()] ?: it }
        } else {
            selectedSeats.map { it.displayNumber.ifBlank { it.seatNumber } }
        }
        val normalizedTickets = booking.tickets.map { ticket ->
            val mappedSeat = rawToDisplay[ticket.seatNumber.trim()] ?: ticket.seatNumber
            if (mappedSeat == ticket.seatNumber) ticket else ticket.copy(seatNumber = mappedSeat)
        }
        return booking.copy(
            seatNumbers = normalizedSeats,
            tickets = normalizedTickets,
        )
    }

    fun loadPassengerBookingMetadata(isAuthenticated: Boolean) {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoadingPassengerFields = true, passengerFieldsError = null) }
            coroutineScope {
                val countriesDef = async { repository.getCountries() }
                val visaDef = async { repository.getVisaTypes() }
                val rulesDef = async { repository.getPassportRules() }
                val fieldsDef = async {
                    repository.getPassengerFields(channel = "app")
                }
                val savedDef = if (isAuthenticated) {
                    async { repository.getSavedPassengers() }
                } else {
                    null
                }

                val countries = (countriesDef.await() as? ApiResult.Success)?.data ?: _uiState.value.countries
                val visaTypes = (visaDef.await() as? ApiResult.Success)?.data ?: _uiState.value.visaTypes
                val passportRules = (rulesDef.await() as? ApiResult.Success)?.data ?: _uiState.value.passportRules
                val fieldsRes = fieldsDef.await()
                val fields = ((fieldsRes as? ApiResult.Success)?.data ?: _uiState.value.passengerFields)
                    .let { PassengerFieldSchema.deduplicateAll(it) }
                val fieldsLoaded = fieldsRes is ApiResult.Success || _uiState.value.passengerFieldsLoaded
                val fieldsError = (fieldsRes as? ApiResult.Error)?.error?.userMessage
                val savedPassengers = ((savedDef?.await() as? ApiResult.Success)?.data ?: _uiState.value.savedPassengers)
                    .distinctBy { it.id.ifBlank { "${it.fullNameAr}:${it.phone}" } }

                _uiState.update { state ->
                    state.copy(
                        countries = countries,
                        visaTypes = visaTypes,
                        passportRules = passportRules,
                        passengerFields = fields,
                        isLoadingPassengerFields = false,
                        passengerFieldsLoaded = fieldsLoaded,
                        passengerFieldsError = if (fieldsLoaded) null else fieldsError,
                        savedPassengers = if (isAuthenticated) savedPassengers else emptyList(),
                    )
                }
            }
        }
    }

    fun retryPassengerFields(isAuthenticated: Boolean = true) {
        loadPassengerBookingMetadata(isAuthenticated = isAuthenticated)
    }

    private fun reloadPassengerDynamicFields(nationalityCode: String?, visaTypeId: String?) {
        viewModelScope.launch {
            when (
                val res = repository.getPassengerFields(
                    nationalityCode = nationalityCode?.trim()?.takeIf { it.isNotEmpty() },
                    visaTypeId = visaTypeId?.trim()?.takeIf { it.isNotEmpty() },
                    channel = "app",
                )
            ) {
                is ApiResult.Success -> _uiState.update {
                    it.copy(
                        passengerFields = PassengerFieldSchema.deduplicateAll(res.data),
                        passengerFieldsLoaded = true,
                        passengerFieldsError = null,
                    )
                }
                is ApiResult.Error -> Unit
            }
        }
    }

    fun preparePassengerForms(isAuthenticated: Boolean = true) {
        _uiState.update { state ->
            state.copy(
                passengers = buildSyncedPassengerForms(state.selectedSeats, state.passengers),
                passengerErrors = emptyMap(),
                passportUploadError = null,
            )
        }
        val state = _uiState.value
        if (!state.passengerFieldsLoaded ||
            state.visaTypes.isEmpty() ||
            state.countries.isEmpty() ||
            (isAuthenticated && state.savedPassengers.isEmpty())
        ) {
            loadPassengerBookingMetadata(isAuthenticated = isAuthenticated)
        }
    }

    fun updatePassenger(index: Int, transform: (PassengerForm) -> PassengerForm) {
        var nationalityOrVisaChanged = false
        var newNationality: String? = null
        var newVisaTypeId: String? = null
        _uiState.update { state ->
            val mutable = state.passengers.toMutableList()
            if (index !in mutable.indices) return@update state
            val prev = mutable[index]
            val next = transform(prev)
            mutable[index] = next
            if (next.nationalityCode != prev.nationalityCode || next.visaTypeId != prev.visaTypeId) {
                nationalityOrVisaChanged = true
                newNationality = next.nationalityCode
                newVisaTypeId = next.visaTypeId
            }
            state.copy(
                passengers = mutable,
                passengerErrors = state.passengerErrors - index,
                passportUploadError = null,
            )
        }
        if (nationalityOrVisaChanged) {
            reloadPassengerDynamicFields(newNationality, newVisaTypeId)
        }
    }

    fun applySavedPassenger(index: Int, saved: SavedPassenger) {
        updatePassenger(index) { prev ->
            prev.copy(
                savedPassengerId = saved.id,
                fullNameAr = saved.fullNameAr,
                gender = saved.gender ?: prev.gender,
                phoneCountryCode = saved.phoneCountryCode.ifBlank { prev.phoneCountryCode },
                phone = saved.phone,
                passportNumber = "",
                maskedPassportHint = saved.passportNumberMasked.ifBlank { null },
                birthDate = saved.birthDate,
                birthPlace = saved.birthPlace,
                passportIssueDate = saved.passportIssueDate,
                passportIssuePlace = saved.passportIssuePlace,
                nationalityCode = saved.nationalityCode.ifBlank { saved.nationalityName },
                nationalityName = saved.nationalityName,
                visaTypeId = saved.visaTypeId.orEmpty(),
                visaNumber = saved.visaNumber,
                consentSave = saved.consentSave,
                dynamicFields = saved.dynamicFields.filterKeys { !PassengerFieldSchema.isCanonicalKey(it) },
            )
        }
    }

    fun uploadPassengerPassportDoc(
        index: Int,
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        isArabic: Boolean,
        onSessionExpired: (String) -> Unit = {},
    ) {
        val validationErr = Validators.validatePassportDocumentAttachment(
            mimeType = mimeType,
            sizeBytes = bytes.size.toLong(),
            isArabic = isArabic,
        )
        if (validationErr != null) {
            _uiState.update { it.copy(passportUploadError = validationErr) }
            return
        }
        val passengerId = _uiState.value.passengers.getOrNull(index)?.savedPassengerId
        viewModelScope.launch {
            _uiState.update { it.copy(uploadingPassportForIndex = index, passportUploadError = null) }
            when (val res = repository.uploadPassportDocument(bytes, fileName, mimeType, passengerId = passengerId)) {
                is ApiResult.Success -> {
                    _uiState.update { state ->
                        val mutable = state.passengers.toMutableList()
                        if (index in mutable.indices) {
                            mutable[index] = mutable[index].copy(passportImagePath = res.data.path)
                        }
                        state.copy(
                            passengers = mutable,
                            uploadingPassportForIndex = null,
                            passportUploadError = null,
                        )
                    }
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _uiState.update { it.copy(uploadingPassportForIndex = null) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _uiState.update {
                            it.copy(
                                uploadingPassportForIndex = null,
                                passportUploadError = res.error.userMessage,
                            )
                        }
                    }
                }
            }
        }
    }

    fun prefillFirstPassengerFromAccount(user: UserProfile?) {
        if (user == null) return
        updatePassenger(0) { form ->
            form.copy(
                fullNameAr = if (form.fullNameAr.isBlank()) user.fullName else form.fullNameAr,
                phoneCountryCode = if (user.phoneCountryCode.isNotBlank()) user.phoneCountryCode else form.phoneCountryCode,
                phone = if (form.phone.isBlank()) user.phone else form.phone,
            )
        }
        viewModelScope.launch {
            when (val res = repository.getCustomerProfile()) {
                is ApiResult.Success -> {
                    val saved = res.data
                    updatePassenger(0) { form ->
                        form.copy(
                            fullNameAr = form.fullNameAr.ifBlank { saved.fullNameAr.ifBlank { user.fullName } },
                            gender = form.gender ?: saved.gender,
                            phoneCountryCode = form.phoneCountryCode.ifBlank { saved.phoneCountryCode },
                            phone = form.phone.ifBlank { saved.phone },
                            passportNumber = form.passportNumber.ifBlank { saved.passportNumber },
                            birthDate = form.birthDate.ifBlank { saved.birthDate },
                            birthPlace = form.birthPlace.ifBlank { saved.birthPlace },
                            passportIssueDate = form.passportIssueDate.ifBlank { saved.passportIssueDate },
                            passportIssuePlace = form.passportIssuePlace.ifBlank { saved.passportIssuePlace },
                            nationalityCode = form.nationalityCode.ifBlank { saved.nationality },
                            nationalityName = form.nationalityName.ifBlank { saved.nationality },
                        )
                    }
                }
                is ApiResult.Error -> Unit
            }
        }
    }

    fun validatePassengersOnly(isArabic: Boolean): Boolean {
        val state = _uiState.value
        val forms = if (state.passengers.isEmpty() && state.selectedSeats.isNotEmpty()) {
            buildSyncedPassengerForms(state.selectedSeats, state.passengers)
        } else {
            state.passengers
        }
        if (!state.passengerFieldsLoaded && state.passengerFieldsError != null) {
            _uiState.update {
                it.copy(
                    passengers = forms,
                    bookingSubmitError = state.passengerFieldsError,
                )
            }
            return false
        }
        val activeFields = PassengerFieldSchema.activeAppFields(state.passengerFields)
        val errors = mutableMapOf<Int, PassengerFieldErrors>()
        forms.forEachIndexed { idx, form ->
            val merged = Validators.validatePassengerWithServerFields(
                form = form,
                activeFields = activeFields,
                allConfiguredFields = state.passengerFields,
                passportRules = state.passportRules,
                visaTypes = state.visaTypes,
                isArabic = isArabic,
            )
            if (merged.hasErrors) errors[idx] = merged
        }
        if (errors.isNotEmpty()) {
            _uiState.update { it.copy(passengers = forms, passengerErrors = errors) }
            return false
        }
        _uiState.update { it.copy(passengers = forms, passengerErrors = emptyMap(), bookingSubmitError = null) }
        return true
    }

    fun validatePassengersAndProceed(isArabic: Boolean, onValid: () -> Unit) {
        if (!validatePassengersOnly(isArabic)) return
        loadPaymentChannels()
        onValid()
    }

    fun loadPaymentChannels() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoadingPaymentChannels = true, paymentChannelsError = null) }
            when (val res = repository.getPaymentChannels()) {
                is ApiResult.Success -> {
                    _uiState.update {
                        it.copy(
                            isLoadingPaymentChannels = false,
                            paymentChannels = res.data,
                            selectedPaymentChannel = res.data.firstOrNull(),
                            selectedBankAccount = res.data.firstOrNull()?.bankAccounts?.firstOrNull(),
                        )
                    }
                }
                is ApiResult.Error -> {
                    _uiState.update {
                        it.copy(
                            isLoadingPaymentChannels = false,
                            paymentChannelsError = res.error.userMessage,
                        )
                    }
                }
            }
        }
    }

    fun selectPaymentChannel(channel: PaymentChannelOption) {
        _uiState.update {
            it.copy(
                selectedPaymentChannel = channel,
                selectedBankAccount = channel.bankAccounts.firstOrNull(),
                receiptError = null,
            )
        }
    }

    fun selectBankAccount(account: BankAccountOption) {
        _uiState.update { it.copy(selectedBankAccount = account) }
    }

    fun updateTransferReference(reference: String) {
        _uiState.update { it.copy(transferReference = reference, bookingSubmitError = null) }
    }

    fun setReceiptAttachment(
        uriString: String?,
        fileName: String?,
        mimeType: String?,
        sizeBytes: Long,
        isArabic: Boolean,
    ) {
        if (uriString.isNullOrBlank()) return
        val channel = _uiState.value.selectedPaymentChannel
        val allowed = channel?.allowedMimeTypes ?: listOf("image/jpeg", "image/png", "image/webp")
        val maxBytes = channel?.maxReceiptSizeBytes ?: (5L * 1024L * 1024L)
        val err = Validators.validateReceiptAttachment(mimeType, sizeBytes, allowed, maxBytes, isArabic)
        if (err != null) {
            _uiState.update { it.copy(receiptError = err) }
            return
        }
        _uiState.update {
            it.copy(
                receiptUriString = uriString,
                receiptFileName = fileName ?: "receipt.jpg",
                receiptError = null,
            )
        }
    }

    fun clearReceiptAttachment() {
        _uiState.update {
            it.copy(
                receiptUriString = null,
                receiptFileName = null,
                receiptError = null,
            )
        }
    }

    fun submitStandalonePaymentProof(
        bookingId: String,
        isArabic: Boolean,
        receiptBytes: ByteArray?,
        receiptMimeType: String?,
        onSessionExpired: (String) -> Unit,
    ) {
        val state = _uiState.value
        if (state.isSubmittingBooking) return
        val channel = state.selectedPaymentChannel
        if (channel?.requiresTransferReference == true && state.transferReference.trim().isEmpty()) {
            _uiState.update {
                it.copy(bookingSubmitError = if (isArabic) "أدخل رقم العملية" else "Enter transaction reference")
            }
            return
        }
        viewModelScope.launch {
            _uiState.update { it.copy(isSubmittingBooking = true, bookingSubmitError = null) }
            when (
                val res = repository.submitPaymentProof(
                    bookingId = bookingId,
                    paymentChannelCode = channel?.code,
                    bankAccountId = state.selectedBankAccount?.id,
                    transferReference = state.transferReference,
                    receiptBytes = receiptBytes,
                    receiptFileName = state.receiptFileName,
                    receiptMimeType = receiptMimeType,
                )
            ) {
                is ApiResult.Success -> {
                    _uiState.update { it.copy(isSubmittingBooking = false, createdBooking = res.data) }
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _uiState.update { it.copy(isSubmittingBooking = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _uiState.update { it.copy(isSubmittingBooking = false, bookingSubmitError = res.error.userMessage) }
                    }
                }
            }
        }
    }

    fun submitBooking(
        isArabic: Boolean,
        receiptBytes: ByteArray? = null,
        receiptMimeType: String? = null,
        onSessionExpired: (String) -> Unit,
        onSeatConflict: () -> Unit,
        onSuccess: () -> Unit = {},
    ) {
        val state = _uiState.value
        if (state.isSubmittingBooking || state.createdBooking != null || state.bookingTimeoutUnconfirmed) return

        val tripId = state.tripDetail?.summary?.id ?: return
        val segmentId = state.selectedSegment?.id ?: state.tripDetail?.summary?.defaultSegmentId
        val channel = state.selectedPaymentChannel

        if (channel != null) {
            if (channel.requiresTransferReference && state.transferReference.trim().isEmpty()) {
                _uiState.update {
                    it.copy(
                        bookingSubmitError = if (isArabic) "أدخل رقم مرجع التحويل البنكي" else "Enter bank transfer reference",
                    )
                }
                return
            }
            if (channel.requiresReceiptUpload && state.receiptUriString == null && receiptBytes == null) {
                _uiState.update {
                    it.copy(
                        bookingSubmitError = if (isArabic) "يرجى إرفاق صورة إشعار التحويل" else "Please attach transfer receipt image",
                    )
                }
                return
            }
        }

        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    isSubmittingBooking = true,
                    bookingSubmissionAttempted = true,
                    bookingSubmitError = null,
                )
            }

            // Re-verify seat availability from server before creating booking
            if (state.selectedSeats.isNotEmpty()) {
                when (val seatCheck = repository.getSeatMap(tripId, segmentId)) {
                    is ApiResult.Success -> {
                        val unavailable = state.selectedSeats.any { chosen ->
                            val fresh = seatCheck.data.seats.firstOrNull { it.id == chosen.id }
                            fresh == null || !SeatLayoutCalculator.isSelectable(fresh)
                        }
                        if (unavailable) {
                            _uiState.update {
                                it.copy(
                                    isSubmittingBooking = false,
                                    seatMap = seatCheck.data,
                                    seatConflictMessage = if (isArabic) {
                                        "تم حجز أحد المقاعد المختارة من مسافر آخر. تم تحديث خريطة المقاعد."
                                    } else {
                                        "One of your selected seats was taken. Seat map refreshed."
                                    },
                                )
                            }
                            onSeatConflict()
                            return@launch
                        }
                    }
                    is ApiResult.Error -> {
                        if (seatCheck.error is ApiError.SessionExpired) {
                            _uiState.update { it.copy(isSubmittingBooking = false) }
                            onSessionExpired(seatCheck.error.userMessage)
                            return@launch
                        }
                        _uiState.update {
                            it.copy(isSubmittingBooking = false, bookingSubmitError = seatCheck.error.userMessage)
                        }
                        return@launch
                    }
                }
            }

            when (
                val res = repository.createBooking(
                    tripId = tripId,
                    segmentId = segmentId,
                    seatIds = state.selectedSeats.map { it.seatNumber.ifBlank { it.id } },
                    passengers = state.passengers,
                    paymentChannelCode = channel?.code,
                    bankAccountId = state.selectedBankAccount?.id,
                    transferReference = state.transferReference,
                )
            ) {
                is ApiResult.Success -> {
                    val created = normalizeBookingSeatDisplays(res.data, state.selectedSeats)
                    if (receiptBytes != null && receiptBytes.isNotEmpty()) {
                        when (
                            val receiptRes = repository.submitPaymentProof(
                                bookingId = created.id,
                                paymentChannelCode = channel?.code,
                                bankAccountId = state.selectedBankAccount?.id,
                                transferReference = state.transferReference,
                                receiptBytes = receiptBytes,
                                receiptFileName = state.receiptFileName,
                                receiptMimeType = receiptMimeType,
                            )
                        ) {
                            is ApiResult.Success -> {
                                val normalizedAfterReceipt = normalizeBookingSeatDisplays(receiptRes.data, state.selectedSeats)
                                _uiState.update {
                                    it.copy(
                                        isSubmittingBooking = false,
                                        createdBooking = normalizedAfterReceipt,
                                        bookingSubmitError = null,
                                    )
                                }
                                onSuccess()
                            }
                            is ApiResult.Error -> {
                                _uiState.update {
                                    it.copy(
                                        isSubmittingBooking = false,
                                        createdBooking = created,
                                        bookingSubmitError = receiptRes.error.userMessage,
                                    )
                                }
                            }
                        }
                    } else {
                        _uiState.update {
                            it.copy(
                                isSubmittingBooking = false,
                                createdBooking = created,
                                bookingSubmitError = null,
                            )
                        }
                        onSuccess()
                    }
                }
                is ApiResult.Error -> {
                    when (val err = res.error) {
                        is ApiError.SessionExpired -> {
                            _uiState.update { it.copy(isSubmittingBooking = false) }
                            onSessionExpired(err.userMessage)
                        }
                        is ApiError.SeatConflict -> {
                            _uiState.update {
                                it.copy(
                                    isSubmittingBooking = false,
                                    seatConflictMessage = err.userMessage,
                                )
                            }
                            loadSeatMap(tripId, segmentId, clearConflictMessage = false)
                            onSeatConflict()
                        }
                        is ApiError.Timeout, is ApiError.NetworkUnavailable -> {
                            _uiState.update {
                                it.copy(
                                    isSubmittingBooking = false,
                                    bookingTimeoutUnconfirmed = true,
                                    bookingSubmitError = if (isArabic) {
                                        "انتهت مهلة الاتصال قبل وصول رد الخادم. لتفادي تكرار الحجز، تحقق أولًا من قائمة حجوزاتك على الخادم."
                                    } else {
                                        "Connection timed out before confirmation. Check server bookings first to avoid duplicate bookings."
                                    },
                                )
                            }
                        }
                        else -> {
                            _uiState.update {
                                it.copy(isSubmittingBooking = false, bookingSubmitError = err.userMessage)
                            }
                        }
                    }
                }
            }
        }
    }

    fun verifyBookingAfterTimeout(
        isArabic: Boolean,
        onSessionExpired: (String) -> Unit,
        onFoundExistingBooking: (BookingRecord) -> Unit = {},
    ) {
        val state = _uiState.value
        if (state.isCheckingPendingBooking) return
        val tripId = state.tripDetail?.summary?.id
        val selectedSeatNumbers = state.selectedSeats
            .flatMap { listOf(it.seatNumber.trim(), it.displayNumber.trim()) }
            .filter { it.isNotEmpty() }
            .toSet()

        viewModelScope.launch {
            _uiState.update { it.copy(isCheckingPendingBooking = true, bookingSubmitError = null) }
            when (val res = repository.getBookings()) {
                is ApiResult.Success -> {
                    val matched = res.data.firstOrNull { b ->
                        val sameTrip = tripId != null && b.tripId == tripId
                        val sameSeats = selectedSeatNumbers.isNotEmpty() && b.seatNumbers.any { it.trim() in selectedSeatNumbers }
                        sameTrip && (sameSeats || selectedSeatNumbers.isEmpty())
                    }?.let { normalizeBookingSeatDisplays(it, state.selectedSeats) }
                    if (matched != null) {
                        _uiState.update {
                            it.copy(
                                isCheckingPendingBooking = false,
                                bookingTimeoutUnconfirmed = false,
                                createdBooking = matched,
                                bookingSubmitError = null,
                            )
                        }
                        onFoundExistingBooking(matched)
                    } else {
                        _uiState.update {
                            it.copy(
                                isCheckingPendingBooking = false,
                                bookingTimeoutUnconfirmed = false,
                                bookingSubmitError = if (isArabic) {
                                    "تم التحقق من الخادم ولم يُعثر على حجز منشأ؛ يمكنك إعادة الإرسال الآن بأمان."
                                } else {
                                    "Checked server: no booking was created. You may safely retry submitting now."
                                },
                            )
                        }
                    }
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _uiState.update { it.copy(isCheckingPendingBooking = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _uiState.update {
                            it.copy(isCheckingPendingBooking = false, bookingSubmitError = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun startHostedPayment(
        bookingId: String,
        onCheckoutUrlReady: (String) -> Unit,
        onSessionExpired: (String) -> Unit,
    ) {
        if (_uiState.value.isCreatingHostedPayment) return
        viewModelScope.launch {
            _uiState.update { it.copy(isCreatingHostedPayment = true, hostedPaymentError = null) }
            when (val res = repository.createHostedPayment(bookingId)) {
                is ApiResult.Success -> {
                    val attempt = res.data
                    _uiState.update { it.copy(isCreatingHostedPayment = false, hostedPaymentAttempt = attempt) }
                    attempt.checkoutUrl?.takeIf { it.isNotBlank() }?.let(onCheckoutUrlReady)
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _uiState.update { it.copy(isCreatingHostedPayment = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _uiState.update {
                            it.copy(isCreatingHostedPayment = false, hostedPaymentError = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun refreshHostedPaymentAttempt(
        attemptId: String,
        bookingId: String,
        isArabic: Boolean,
        onSessionExpired: (String) -> Unit,
        onPaid: (BookingRecord) -> Unit = {},
    ) {
        if (_uiState.value.isPollingPayment) return
        viewModelScope.launch {
            _uiState.update { it.copy(isPollingPayment = true, hostedPaymentError = null) }
            when (val res = repository.getPaymentAttempt(attemptId)) {
                is ApiResult.Success -> {
                    val attempt = res.data
                    if (attempt.isPaid) {
                        val synced = repository.getBookingDetail(bookingId)
                        val updatedBooking = (synced as? ApiResult.Success)?.data
                            ?.let { normalizeBookingSeatDisplays(it, _uiState.value.selectedSeats) }
                        _uiState.update {
                            it.copy(
                                isPollingPayment = false,
                                hostedPaymentAttempt = attempt,
                                createdBooking = updatedBooking ?: it.createdBooking,
                            )
                        }
                        if (updatedBooking != null) onPaid(updatedBooking)
                    } else {
                        _uiState.update {
                            it.copy(
                                isPollingPayment = false,
                                hostedPaymentAttempt = attempt,
                                hostedPaymentError = if (attempt.isTerminalFailure) {
                                    if (isArabic) "تعذر إتمام الدفع (${attempt.state}). يمكنك المحاولة مجددًا." else "Payment ${attempt.state}. Please try again."
                                } else null,
                            )
                        }
                    }
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _uiState.update { it.copy(isPollingPayment = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _uiState.update { it.copy(isPollingPayment = false, hostedPaymentError = res.error.userMessage) }
                    }
                }
            }
        }
    }

    fun resetBookingSession() {
        _uiState.update {
            it.copy(
                tripDetail = null,
                selectedSegment = null,
                seatMap = null,
                selectedSeats = emptyList(),
                passengers = emptyList(),
                passengerErrors = emptyMap(),
                transferReference = "",
                receiptUriString = null,
                receiptFileName = null,
                receiptError = null,
                isSubmittingBooking = false,
                bookingSubmissionAttempted = false,
                bookingTimeoutUnconfirmed = false,
                isCheckingPendingBooking = false,
                bookingSubmitError = null,
                createdBooking = null,
                hostedPaymentAttempt = null,
                isCreatingHostedPayment = false,
                isPollingPayment = false,
                hostedPaymentError = null,
            )
        }
    }

    class Factory(private val repository: RihlaRepository) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return BookingFlowViewModel(repository) as T
        }
    }
}
