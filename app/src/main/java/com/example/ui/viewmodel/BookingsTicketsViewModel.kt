package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.data.repository.RihlaRepository
import com.example.domain.model.AppNotification
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.TicketRecord
import com.example.domain.model.TicketTemplate
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

enum class BookingFilterTab {
    ALL,
    UPCOMING,
    PAST,
}

data class PartitionedBookings(
    val upcoming: List<BookingRecord>,
    val past: List<BookingRecord>,
)

object BookingsPartition {
    fun partition(
        bookings: List<BookingRecord>,
        todayIso: String = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date()),
    ): PartitionedBookings {
        val upcoming = mutableListOf<BookingRecord>()
        val past = mutableListOf<BookingRecord>()
        val isoRegex = Regex("""^\d{4}-\d{2}-\d{2}$""")

        for (booking in bookings) {
            val isTerminal = booking.status == BookingStatus.CANCELLED ||
                booking.status == BookingStatus.REJECTED ||
                booking.status == BookingStatus.COMPLETED ||
                booking.status == BookingStatus.EXPIRED
            val datePart = booking.travelDate.trim().take(10)
            val isPastDate = isoRegex.matches(datePart) && datePart < todayIso
            if (isTerminal || isPastDate) {
                past.add(booking)
            } else {
                upcoming.add(booking)
            }
        }
        return PartitionedBookings(upcoming = upcoming, past = past)
    }
}

data class BookingsUiState(
    val bookings: List<BookingRecord> = emptyList(),
    val isLoading: Boolean = false,
    val error: String? = null,
    val selectedBooking: BookingRecord? = null,
    val isLoadingDetail: Boolean = false,
    val detailError: String? = null,
    val ticket: TicketRecord? = null,
    val tickets: List<TicketRecord> = emptyList(),
    val isLoadingTicket: Boolean = false,
    val isCancellingBooking: Boolean = false,
    val cancelBookingError: String? = null,
    val feePolicy: com.example.domain.model.FeePolicy? = null,
    val bookingRequests: List<com.example.domain.model.BookingRequestRecord> = emptyList(),
    val isSubmittingBookingRequest: Boolean = false,
    val bookingRequestMessage: String? = null,
    val isSubmittingReview: Boolean = false,
    val reviewError: String? = null,
    val reviewSubmittedSuccess: Boolean = false,
    val verifiedTicket: TicketRecord? = null,
    val isVerifyingQr: Boolean = false,
    val qrVerifyError: String? = null,
    val allTickets: List<TicketRecord> = emptyList(),
    val isLoadingAllTickets: Boolean = false,
    val allTicketsError: String? = null,
    val ticketTemplate: TicketTemplate = TicketTemplate(),
    val ticketStatusFilter: String? = null,
    val bookingDateFrom: String = "",
    val bookingDateTo: String = "",
    val travelDateFrom: String = "",
    val travelDateTo: String = "",
    val selectedTicketDetail: TicketRecord? = null,
)

data class NotificationsUiState(
    val items: List<AppNotification> = emptyList(),
    val isLoading: Boolean = false,
    val error: String? = null,
)

class BookingsTicketsViewModel(
    private val repository: RihlaRepository,
) : ViewModel() {

    private val _bookingsState = MutableStateFlow(BookingsUiState())
    val bookingsState: StateFlow<BookingsUiState> = _bookingsState.asStateFlow()

    private val _notificationsState = MutableStateFlow(NotificationsUiState())
    val notificationsState: StateFlow<NotificationsUiState> = _notificationsState.asStateFlow()

    fun loadBookings(onSessionExpired: (String) -> Unit) {
        viewModelScope.launch {
            _bookingsState.update { it.copy(isLoading = true, error = null) }
            when (val res = repository.getBookings()) {
                is ApiResult.Success -> _bookingsState.update { it.copy(isLoading = false, bookings = res.data) }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _bookingsState.update { it.copy(isLoading = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _bookingsState.update { it.copy(isLoading = false, error = res.error.userMessage) }
                    }
                }
            }
        }
    }

    fun loadBookingDetail(bookingId: String, onSessionExpired: (String) -> Unit) {
        viewModelScope.launch {
            _bookingsState.update {
                it.copy(
                    isLoadingDetail = true,
                    detailError = null,
                    ticket = null,
                    tickets = emptyList(),
                    cancelBookingError = null,
                    reviewError = null,
                    reviewSubmittedSuccess = false,
                    bookingRequestMessage = null,
                    verifiedTicket = null,
                    qrVerifyError = null,
                )
            }
            when (val res = repository.getBookingDetail(bookingId)) {
                is ApiResult.Success -> {
                    val booking = res.data
                    _bookingsState.update {
                        it.copy(
                            isLoadingDetail = false,
                            selectedBooking = booking,
                            tickets = booking.tickets,
                            ticket = booking.tickets.firstOrNull(),
                            reviewSubmittedSuccess = booking.reviewSubmitted,
                        )
                    }
                    if (booking.status == BookingStatus.CONFIRMED || booking.status == BookingStatus.COMPLETED) {
                        loadTicketsForBooking(booking)
                    }
                    loadFeePolicyAndRequests(bookingId)
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _bookingsState.update { it.copy(isLoadingDetail = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _bookingsState.update { it.copy(isLoadingDetail = false, detailError = res.error.userMessage) }
                    }
                }
            }
        }
    }

    private fun loadTicketsForBooking(booking: BookingRecord) {
        viewModelScope.launch {
            _bookingsState.update { it.copy(isLoadingTicket = true) }
            val filtered = repository.getTicketsFiltered(bookingId = booking.id)
            if (filtered is ApiResult.Success && filtered.data.isNotEmpty()) {
                _bookingsState.update {
                    it.copy(
                        isLoadingTicket = false,
                        tickets = filtered.data,
                        ticket = filtered.data.firstOrNull(),
                    )
                }
                return@launch
            }
            val ticketId = booking.ticketId
            if (!ticketId.isNullOrBlank()) {
                when (val res = repository.getTicketDetail(ticketId)) {
                    is ApiResult.Success -> _bookingsState.update {
                        it.copy(isLoadingTicket = false, ticket = res.data, tickets = listOf(res.data))
                    }
                    is ApiResult.Error -> _bookingsState.update { it.copy(isLoadingTicket = false) }
                }
            } else {
                _bookingsState.update { it.copy(isLoadingTicket = false) }
            }
        }
    }

    private fun loadFeePolicyAndRequests(bookingId: String) {
        viewModelScope.launch {
            val feeRes = repository.getFeePolicy()
            val reqRes = repository.getBookingRequests()
            _bookingsState.update { state ->
                state.copy(
                    feePolicy = (feeRes as? ApiResult.Success)?.data ?: state.feePolicy,
                    bookingRequests = (reqRes as? ApiResult.Success)?.data?.filter { it.bookingId == bookingId }
                        ?: state.bookingRequests,
                )
            }
        }
    }

    fun cancelBooking(
        bookingId: String,
        reason: String?,
        onSessionExpired: (String) -> Unit,
    ) {
        if (_bookingsState.value.isCancellingBooking) return
        val trimmed = reason?.trim().orEmpty()
        if (trimmed.isNotEmpty() && trimmed.length !in 3..500) {
            _bookingsState.update {
                it.copy(cancelBookingError = "يجب أن يكون سبب الإلغاء بين 3 و 500 حرف.")
            }
            return
        }
        viewModelScope.launch {
            _bookingsState.update { it.copy(isCancellingBooking = true, cancelBookingError = null) }
            when (val res = repository.cancelBooking(bookingId, trimmed.ifBlank { null })) {
                is ApiResult.Success -> {
                    val updated = res.data
                    _bookingsState.update { state ->
                        state.copy(
                            isCancellingBooking = false,
                            selectedBooking = updated,
                            bookings = state.bookings.map { if (it.id == updated.id) updated else it },
                        )
                    }
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _bookingsState.update { it.copy(isCancellingBooking = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _bookingsState.update {
                            it.copy(isCancellingBooking = false, cancelBookingError = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun submitReview(
        bookingId: String,
        rating: Int,
        comment: String?,
        isArabic: Boolean,
        onSessionExpired: (String) -> Unit,
    ) {
        if (_bookingsState.value.isSubmittingReview) return
        val clampedRating = rating.coerceIn(1, 5)
        viewModelScope.launch {
            _bookingsState.update { it.copy(isSubmittingReview = true, reviewError = null) }
            when (val res = repository.submitBookingReview(bookingId, clampedRating, comment?.trim()?.ifBlank { null })) {
                is ApiResult.Success -> {
                    _bookingsState.update { state ->
                        state.copy(
                            isSubmittingReview = false,
                            reviewSubmittedSuccess = true,
                            selectedBooking = state.selectedBooking?.copy(reviewSubmitted = true),
                        )
                    }
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _bookingsState.update { it.copy(isSubmittingReview = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _bookingsState.update {
                            it.copy(
                                isSubmittingReview = false,
                                reviewError = res.error.userMessage.ifBlank {
                                    if (isArabic) "تعذر إرسال التقييم" else "Unable to submit review"
                                },
                            )
                        }
                    }
                }
            }
        }
    }

    fun submitBookingRequest(
        bookingId: String,
        requestType: String,
        reason: String,
        isArabic: Boolean,
        onSessionExpired: (String) -> Unit,
    ) {
        if (_bookingsState.value.isSubmittingBookingRequest) return
        val trimmed = reason.trim()
        if (trimmed.length !in 3..500) {
            _bookingsState.update {
                it.copy(
                    bookingRequestMessage = if (isArabic) {
                        "يجب أن يكون السبب بين 3 و 500 حرف."
                    } else {
                        "Reason must be between 3 and 500 characters."
                    },
                )
            }
            return
        }
        viewModelScope.launch {
            _bookingsState.update { it.copy(isSubmittingBookingRequest = true, bookingRequestMessage = null) }
            when (val res = repository.createBookingRequest(bookingId, requestType, trimmed)) {
                is ApiResult.Success -> {
                    _bookingsState.update { state ->
                        state.copy(
                            isSubmittingBookingRequest = false,
                            bookingRequests = listOf(res.data) + state.bookingRequests,
                            bookingRequestMessage = if (isArabic) "تم إرسال الطلب بنجاح." else "Request submitted successfully.",
                        )
                    }
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _bookingsState.update { it.copy(isSubmittingBookingRequest = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _bookingsState.update {
                            it.copy(isSubmittingBookingRequest = false, bookingRequestMessage = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun verifyTicketByQr(qrToken: String) {
        val trimmed = qrToken.trim()
        if (trimmed.isEmpty() || _bookingsState.value.isVerifyingQr) return
        viewModelScope.launch {
            _bookingsState.update { it.copy(isVerifyingQr = true, qrVerifyError = null, verifiedTicket = null) }
            when (val res = repository.verifyTicketQr(trimmed)) {
                is ApiResult.Success -> _bookingsState.update {
                    it.copy(isVerifyingQr = false, verifiedTicket = res.data)
                }
                is ApiResult.Error -> _bookingsState.update {
                    it.copy(isVerifyingQr = false, qrVerifyError = res.error.userMessage)
                }
            }
        }
    }

    fun loadFilteredTickets(
        status: String? = null,
        bookingDateFrom: String? = null,
        bookingDateTo: String? = null,
        travelDateFrom: String? = null,
        travelDateTo: String? = null,
        onSessionExpired: (String) -> Unit = {},
    ) {
        viewModelScope.launch {
            _bookingsState.update {
                it.copy(
                    isLoadingAllTickets = true,
                    allTicketsError = null,
                    ticketStatusFilter = status,
                    bookingDateFrom = bookingDateFrom.orEmpty(),
                    bookingDateTo = bookingDateTo.orEmpty(),
                    travelDateFrom = travelDateFrom.orEmpty(),
                    travelDateTo = travelDateTo.orEmpty(),
                )
            }
            val templateRes = repository.getTicketTemplate("app")
            val tpl = (templateRes as? ApiResult.Success)?.data ?: _bookingsState.value.ticketTemplate
            when (
                val res = repository.getTicketsFiltered(
                    bookingId = null,
                    status = status,
                    bookingDateFrom = bookingDateFrom,
                    bookingDateTo = bookingDateTo,
                    travelDateFrom = travelDateFrom,
                    travelDateTo = travelDateTo,
                )
            ) {
                is ApiResult.Success -> _bookingsState.update {
                    it.copy(
                        isLoadingAllTickets = false,
                        allTickets = res.data,
                        ticketTemplate = tpl,
                    )
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _bookingsState.update { it.copy(isLoadingAllTickets = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _bookingsState.update {
                            it.copy(
                                isLoadingAllTickets = false,
                                allTicketsError = res.error.userMessage,
                                ticketTemplate = tpl,
                            )
                        }
                    }
                }
            }
        }
    }

    fun loadTicketDetailById(ticketId: String, onSessionExpired: (String) -> Unit = {}) {
        viewModelScope.launch {
            _bookingsState.update {
                it.copy(
                    isLoadingTicket = true,
                    allTicketsError = null,
                    verifiedTicket = null,
                    qrVerifyError = null,
                )
            }
            val tpl = (repository.getTicketTemplate("app") as? ApiResult.Success)?.data
                ?: _bookingsState.value.ticketTemplate
            when (val res = repository.getTicketDetail(ticketId)) {
                is ApiResult.Success -> _bookingsState.update {
                    it.copy(
                        isLoadingTicket = false,
                        selectedTicketDetail = res.data,
                        ticketTemplate = tpl,
                    )
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _bookingsState.update { it.copy(isLoadingTicket = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _bookingsState.update {
                            it.copy(
                                isLoadingTicket = false,
                                allTicketsError = res.error.userMessage,
                                ticketTemplate = tpl,
                            )
                        }
                    }
                }
            }
        }
    }

    fun loadNotifications(onSessionExpired: (String) -> Unit) {
        viewModelScope.launch {
            _notificationsState.update { it.copy(isLoading = it.items.isEmpty(), error = null) }
            when (val res = repository.getNotifications()) {
                is ApiResult.Success -> _notificationsState.update { it.copy(isLoading = false, items = res.data, error = null) }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _notificationsState.update { it.copy(isLoading = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _notificationsState.update { it.copy(isLoading = false, error = res.error.userMessage) }
                    }
                }
            }
        }
    }

    fun markNotificationRead(
        id: String,
        onSessionExpired: (String) -> Unit = {},
    ) {
        val target = _notificationsState.value.items.firstOrNull { it.id == id } ?: return
        if (target.isRead) return

        _notificationsState.update { state ->
            state.copy(items = state.items.map { if (it.id == id) it.copy(isRead = true) else it })
        }
        viewModelScope.launch {
            when (val res = repository.markNotificationRead(id)) {
                is ApiResult.Success -> Unit
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        onSessionExpired(res.error.userMessage)
                    }
                }
            }
        }
    }

    fun markAllNotificationsRead(onSessionExpired: (String) -> Unit = {}) {
        val unreadIds = _notificationsState.value.items.filter { !it.isRead }.map { it.id }
        if (unreadIds.isEmpty()) return

        _notificationsState.update { state ->
            state.copy(items = state.items.map { it.copy(isRead = true) })
        }
        viewModelScope.launch {
            for (id in unreadIds) {
                when (val res = repository.markNotificationRead(id)) {
                    is ApiResult.Error -> {
                        if (res.error is ApiError.SessionExpired) {
                            onSessionExpired(res.error.userMessage)
                            return@launch
                        }
                    }
                    is ApiResult.Success -> Unit
                }
            }
        }
    }

    fun clearSessionData() {
        _bookingsState.value = BookingsUiState()
        _notificationsState.value = NotificationsUiState()
    }

    class Factory(private val repository: RihlaRepository) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return BookingsTicketsViewModel(repository) as T
        }
    }
}
