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
            val isTerminal = booking.status == BookingStatus.CANCELLED || booking.status == BookingStatus.REJECTED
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
    val isLoadingTicket: Boolean = false,
    val isCancellingBooking: Boolean = false,
    val cancelBookingError: String? = null,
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
                )
            }
            when (val res = repository.getBookingDetail(bookingId)) {
                is ApiResult.Success -> {
                    val booking = res.data
                    _bookingsState.update { it.copy(isLoadingDetail = false, selectedBooking = booking) }
                    if (booking.status == BookingStatus.CONFIRMED && !booking.ticketId.isNullOrBlank()) {
                        loadTicket(booking.ticketId)
                    }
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

    private fun loadTicket(ticketId: String) {
        viewModelScope.launch {
            _bookingsState.update { it.copy(isLoadingTicket = true) }
            when (val res = repository.getTicketDetail(ticketId)) {
                is ApiResult.Success -> _bookingsState.update { it.copy(isLoadingTicket = false, ticket = res.data) }
                is ApiResult.Error -> _bookingsState.update { it.copy(isLoadingTicket = false) }
            }
        }
    }

    fun cancelBooking(
        bookingId: String,
        reason: String?,
        onSessionExpired: (String) -> Unit,
    ) {
        if (_bookingsState.value.isCancellingBooking) return
        viewModelScope.launch {
            _bookingsState.update { it.copy(isCancellingBooking = true, cancelBookingError = null) }
            when (val res = repository.cancelBooking(bookingId, reason)) {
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
