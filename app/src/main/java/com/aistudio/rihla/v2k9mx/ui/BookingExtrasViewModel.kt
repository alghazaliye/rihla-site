package com.aistudio.rihla.v2k9mx.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.aistudio.rihla.v2k9mx.data.ApiResult
import com.aistudio.rihla.v2k9mx.data.BankAccountOption
import com.aistudio.rihla.v2k9mx.data.BookingItem
import com.aistudio.rihla.v2k9mx.data.BusSeat
import com.aistudio.rihla.v2k9mx.data.CmsPageItem
import com.aistudio.rihla.v2k9mx.data.ContactChannel
import com.aistudio.rihla.v2k9mx.data.HayyaApiClient
import com.aistudio.rihla.v2k9mx.data.PassengerDraft
import com.aistudio.rihla.v2k9mx.data.PaymentChannelOption
import com.aistudio.rihla.v2k9mx.data.SeatMapData
import com.aistudio.rihla.v2k9mx.data.SessionStore
import com.aistudio.rihla.v2k9mx.data.TicketItem
import com.aistudio.rihla.v2k9mx.data.TripItem
import com.aistudio.rihla.v2k9mx.data.UserProfile
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

enum class AppOverlay {
    NONE,
    SEAT_SELECTION,
    PASSENGERS_PAYMENT,
    EDIT_PROFILE,
    SUPPORT,
    CMS_PAGES
}

data class BookingExtrasState(
    val overlay: AppOverlay = AppOverlay.NONE,
    val activeTrip: TripItem? = null,
    val seatMap: SeatMapData? = null,
    val isLoadingSeats: Boolean = false,
    val seatsError: String? = null,
    val selectedSeats: List<BusSeat> = emptyList(),
    val passengerDrafts: List<PassengerDraft> = emptyList(),
    val paymentChannels: List<PaymentChannelOption> = emptyList(),
    val isLoadingPaymentOptions: Boolean = false,
    val selectedPaymentCode: String = "",
    val selectedBank: BankAccountOption? = null,
    val transferReference: String = "",
    val isSubmittingBooking: Boolean = false,
    val createdBooking: BookingItem? = null,
    val hostedCheckoutUrl: String? = null,
    val tickets: List<TicketItem> = emptyList(),
    val isLoadingTickets: Boolean = false,
    val ticketsError: String? = null,
    val contactChannels: List<ContactChannel> = emptyList(),
    val isSendingContact: Boolean = false,
    val cmsPages: List<CmsPageItem> = emptyList(),
    val isLoadingCms: Boolean = false,
    val isUpdatingProfile: Boolean = false,
    val isBookingActionBusy: Boolean = false,
    val toastMessage: String? = null,
    val isToastError: Boolean = false
)

class BookingExtrasViewModel(application: Application) : AndroidViewModel(application) {
    private val sessionStore = SessionStore(application.applicationContext)
    private val api = HayyaApiClient(sessionStore)

    private val _state = MutableStateFlow(BookingExtrasState())
    val state: StateFlow<BookingExtrasState> = _state.asStateFlow()

    fun clearToast() = _state.update { it.copy(toastMessage = null, isToastError = false) }
    fun clearCheckoutUrl() = _state.update { it.copy(hostedCheckoutUrl = null) }
    fun clearCreatedBooking() = _state.update { it.copy(createdBooking = null) }

    private fun toast(msg: String, error: Boolean = false) {
        _state.update { it.copy(toastMessage = msg, isToastError = error) }
    }

    fun closeOverlay() {
        _state.update { state ->
            val next = when (state.overlay) {
                AppOverlay.PASSENGERS_PAYMENT -> AppOverlay.SEAT_SELECTION
                else -> AppOverlay.NONE
            }
            state.copy(overlay = next)
        }
    }

    fun dismissAllOverlays() {
        _state.update { it.copy(overlay = AppOverlay.NONE) }
    }

    fun startSeatSelection(trip: TripItem) {
        _state.update {
            it.copy(
                overlay = AppOverlay.SEAT_SELECTION,
                activeTrip = trip,
                seatMap = null,
                selectedSeats = emptyList(),
                passengerDrafts = emptyList(),
                isLoadingSeats = true,
                seatsError = null,
                createdBooking = null
            )
        }
        viewModelScope.launch {
            when (val res = api.getTripSeats(trip.id, trip.segmentId)) {
                is ApiResult.Success -> _state.update {
                    it.copy(isLoadingSeats = false, seatMap = res.data)
                }
                is ApiResult.Failure -> _state.update {
                    it.copy(isLoadingSeats = false, seatsError = res.message)
                }
            }
        }
    }

    fun reloadSeats() {
        val trip = _state.value.activeTrip ?: return
        startSeatSelection(trip)
    }

    fun toggleSeat(seat: BusSeat, maxPassengers: Int) {
        if (!seat.isSelectable) return
        _state.update { s ->
            val exists = s.selectedSeats.any { it.id == seat.id }
            if (exists) {
                s.copy(selectedSeats = s.selectedSeats.filterNot { it.id == seat.id })
            } else if (s.selectedSeats.size >= maxPassengers.coerceAtLeast(1)) {
                s.copy(
                    toastMessage = "يمكنك اختيار حتى $maxPassengers مقعد حسب عدد الركاب.",
                    isToastError = true
                )
            } else {
                s.copy(selectedSeats = s.selectedSeats + seat)
            }
        }
    }

    fun proceedToPassengers(currentUser: UserProfile?) {
        val s = _state.value
        if (s.selectedSeats.isEmpty()) {
            toast("اختر مقعدًا واحدًا على الأقل للمتابعة.", error = true)
            return
        }
        val drafts = s.selectedSeats.mapIndexed { idx, seat ->
            PassengerDraft(
                seatId = seat.id,
                seatNumber = seat.seatNumber,
                fullNameAr = if (idx == 0) currentUser?.fullName.orEmpty() else "",
                phone = if (idx == 0) currentUser?.phone.orEmpty().removePrefix("+967") else ""
            )
        }
        _state.update {
            it.copy(
                overlay = AppOverlay.PASSENGERS_PAYMENT,
                passengerDrafts = drafts,
                isLoadingPaymentOptions = true
            )
        }
        viewModelScope.launch {
            when (val res = api.getPaymentOptions()) {
                is ApiResult.Success -> {
                    val channels = res.data
                    val first = channels.firstOrNull()
                    _state.update {
                        it.copy(
                            isLoadingPaymentOptions = false,
                            paymentChannels = channels,
                            selectedPaymentCode = first?.code.orEmpty(),
                            selectedBank = first?.bankAccounts?.firstOrNull()
                        )
                    }
                }
                is ApiResult.Failure -> {
                    _state.update { it.copy(isLoadingPaymentOptions = false) }
                    toast(res.message, error = true)
                }
            }
        }
    }

    fun updatePassengerDraft(index: Int, updated: PassengerDraft) {
        _state.update { s ->
            val list = s.passengerDrafts.toMutableList()
            if (index in list.indices) list[index] = updated
            s.copy(passengerDrafts = list)
        }
    }

    fun selectPaymentChannel(code: String) {
        val ch = _state.value.paymentChannels.firstOrNull { it.code == code }
        _state.update {
            it.copy(
                selectedPaymentCode = code,
                selectedBank = ch?.bankAccounts?.firstOrNull()
            )
        }
    }

    fun selectBank(bank: BankAccountOption) {
        _state.update { it.copy(selectedBank = bank) }
    }

    fun setTransferReference(ref: String) {
        _state.update { it.copy(transferReference = ref) }
    }

    fun submitBooking(
        isLoggedIn: Boolean,
        onRequireLogin: () -> Unit,
        onBooked: () -> Unit
    ) {
        if (!isLoggedIn) {
            toast("سجّل دخولك أولًا لإتمام الحجز (ستُحفظ مقاعدك).", error = true)
            onRequireLogin()
            return
        }
        val s = _state.value
        val trip = s.activeTrip ?: return
        val segmentId = s.seatMap?.segmentId.orEmpty().ifBlank { trip.segmentId }
        val invalid = s.passengerDrafts.firstOrNull {
            it.fullNameAr.trim().length < 2 || it.phone.trim().length < 6
        }
        if (invalid != null) {
            toast("أكمل الاسم ورقم الهاتف للمقعد ${invalid.seatNumber}.", error = true)
            return
        }
        val channel = s.paymentChannels.firstOrNull { it.code == s.selectedPaymentCode }
        if (channel == null) {
            toast("اختر طريقة الدفع المناسبة.", error = true)
            return
        }
        if (channel.requiresTransferReference && s.transferReference.trim().isEmpty()) {
            toast("أدخل رقم المرجع / الحوالة البنكية.", error = true)
            return
        }

        viewModelScope.launch {
            _state.update { it.copy(isSubmittingBooking = true) }
            val res = api.createBooking(
                tripId = trip.id,
                segmentId = segmentId,
                seats = s.selectedSeats.map { it.id },
                passengers = s.passengerDrafts,
                paymentChannel = channel.code,
                bankId = s.selectedBank?.id,
                referenceNumber = s.transferReference.ifBlank { null }
            )
            when (res) {
                is ApiResult.Success -> {
                    val booking = res.data
                    _state.update {
                        it.copy(
                            isSubmittingBooking = false,
                            createdBooking = booking,
                            overlay = AppOverlay.NONE,
                            transferReference = ""
                        )
                    }
                    toast("تم إنشاء الحجز ${booking.bookingCode} بنجاح!")
                    if (channel.code == "gateway" && booking.id.isNotBlank()) {
                        when (val payRes = api.startHostedPayment(booking.id)) {
                            is ApiResult.Success -> if (payRes.data.startsWith("https://")) {
                                _state.update { it.copy(hostedCheckoutUrl = payRes.data) }
                            }
                            is ApiResult.Failure -> toast(payRes.message, error = true)
                        }
                    }
                    onBooked()
                }
                is ApiResult.Failure -> {
                    _state.update { it.copy(isSubmittingBooking = false) }
                    toast(res.message, error = true)
                }
            }
        }
    }

    fun loadTickets() {
        viewModelScope.launch {
            _state.update { it.copy(isLoadingTickets = true, ticketsError = null) }
            when (val res = api.getTickets()) {
                is ApiResult.Success -> _state.update {
                    it.copy(isLoadingTickets = false, tickets = res.data)
                }
                is ApiResult.Failure -> _state.update {
                    it.copy(isLoadingTickets = false, ticketsError = res.message)
                }
            }
        }
    }

    fun cancelBooking(bookingId: String, reason: String, onDone: () -> Unit) {
        if (reason.trim().length < 3) {
            toast("اكتب سبب الإلغاء.", error = true)
            return
        }
        viewModelScope.launch {
            _state.update { it.copy(isBookingActionBusy = true) }
            when (val res = api.cancelBooking(bookingId, reason)) {
                is ApiResult.Success -> {
                    _state.update { it.copy(isBookingActionBusy = false) }
                    toast("تم إرسال طلب إلغاء الحجز.")
                    onDone()
                }
                is ApiResult.Failure -> {
                    _state.update { it.copy(isBookingActionBusy = false) }
                    toast(res.message, error = true)
                }
            }
        }
    }

    fun submitReview(bookingId: String, rating: Int, comment: String, onDone: () -> Unit) {
        viewModelScope.launch {
            _state.update { it.copy(isBookingActionBusy = true) }
            when (val res = api.submitBookingReview(bookingId, rating, comment)) {
                is ApiResult.Success -> {
                    _state.update { it.copy(isBookingActionBusy = false) }
                    toast("شكرًا لك! تم إرسال تقييمك بنجاح.")
                    onDone()
                }
                is ApiResult.Failure -> {
                    _state.update { it.copy(isBookingActionBusy = false) }
                    toast(res.message, error = true)
                }
            }
        }
    }

    fun openEditProfile() {
        _state.update { it.copy(overlay = AppOverlay.EDIT_PROFILE) }
    }

    fun saveProfile(fullName: String, phone: String, onUpdated: (UserProfile) -> Unit) {
        if (fullName.trim().length < 2) {
            toast("أدخل الاسم الكامل.", error = true)
            return
        }
        viewModelScope.launch {
            _state.update { it.copy(isUpdatingProfile = true) }
            when (val res = api.updateProfile(fullName, phone)) {
                is ApiResult.Success -> {
                    _state.update { it.copy(isUpdatingProfile = false, overlay = AppOverlay.NONE) }
                    toast("تم تحديث بيانات حسابك بنجاح.")
                    onUpdated(res.data)
                }
                is ApiResult.Failure -> {
                    _state.update { it.copy(isUpdatingProfile = false) }
                    toast(res.message, error = true)
                }
            }
        }
    }

    fun openSupport() {
        _state.update { it.copy(overlay = AppOverlay.SUPPORT) }
        viewModelScope.launch {
            when (val res = api.getContactChannels()) {
                is ApiResult.Success -> _state.update { it.copy(contactChannels = res.data) }
                is ApiResult.Failure -> Unit
            }
        }
    }

    fun sendSupportMessage(name: String, contact: String, message: String) {
        if (name.trim().length < 2 || contact.trim().isEmpty() || message.trim().length < 5) {
            toast("أكمل جميع حقول رسالة التواصل.", error = true)
            return
        }
        viewModelScope.launch {
            _state.update { it.copy(isSendingContact = true) }
            when (val res = api.sendContactMessage(name, contact, message)) {
                is ApiResult.Success -> {
                    _state.update { it.copy(isSendingContact = false, overlay = AppOverlay.NONE) }
                    toast("تم إرسال رسالتك إلى فريق الدعم بنجاح.")
                }
                is ApiResult.Failure -> {
                    _state.update { it.copy(isSendingContact = false) }
                    toast(res.message, error = true)
                }
            }
        }
    }

    fun openCmsPages() {
        _state.update { it.copy(overlay = AppOverlay.CMS_PAGES, isLoadingCms = true) }
        viewModelScope.launch {
            when (val res = api.getCmsPages()) {
                is ApiResult.Success -> _state.update { it.copy(isLoadingCms = false, cmsPages = res.data) }
                is ApiResult.Failure -> {
                    _state.update { it.copy(isLoadingCms = false) }
                    toast(res.message, error = true)
                }
            }
        }
    }
}
