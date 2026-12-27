# Rihla (رِحلة) Android Customer API Integration Audit & Implementation Report

**Audit Reference:** `RIHLA ANDROID CUSTOMER API DOCUMENTATION`  
**Target Package:** `com.example` (`applicationId = "com.aistudio.rihla.v2k9mx"`)  
**Audit Date:** December 14, 2026

---

## 1. Environment & Base URL Configuration

- **Central Configuration:** Defined in `app/build.gradle.kts` (`BuildConfig.API_BASE_URL`) and consumed exclusively via `com.example.core.config.NetworkConfig`:
  - **Debug (`BuildConfig.DEBUG == true`):** Defaults to `http://100.88.166.4:8081/rihla-site/api/v1/` (overridable via `RIHLA_API_BASE_URL_DEBUG` or `RIHLA_API_BASE_URL` Gradle/env properties).
  - **Release (`BuildConfig.DEBUG == false`):** Reads `RIHLA_API_BASE_URL_RELEASE` (defaults to placeholder `https://YOUR_DOMAIN/api/v1/` and rejects non-HTTPS URLs via `NetworkConfig.status == BackendConfigStatus.INVALID_HTTPS_IN_RELEASE`).
- **Route Rewriting (`index.php?route=`):** `RihlaAuthCsrfInterceptor.rewriteToIndexRoute()` rewrites Retrofit paths into `{API_BASE}/index.php?route={path}` while preserving all query parameters (`origin_city_id`, `destination_city_id`, `date`, `bus_type`, `segment_id`, `booking_id`, `status`, `challenge_id`, `key`, `country_id`, `city_id`).
- **Media URL Normalization:** `NetworkConfig.resolveMediaUrl()` rewrites relative `/uploads/...` paths and any leaked `localhost` / `127.0.0.1` media URLs returned by local dev servers onto the active configured origin/subpath (`http://100.88.166.4:8081/rihla-site/...`).

---

## 2. Session, Cookie Jar, CSRF & Timeout Safety

Implemented in `com.example.core.network.RihlaNetworkInterceptors.kt`:

| Requirement | Implementation | Verified Behavior |
|---|---|---|
| Persistent Session Cookies | `RihlaCookieJar` backed by `SecureSessionStore` (`DataStore`) | Saves response cookies per host, restores across app restarts, and injects `Cookie` headers on API & Coil media requests (`createMediaOkHttpClient`). |
| CSRF Token Acquisition & Refresh | `RihlaAuthCsrfInterceptor.captureCsrfFromResponse` & `refreshCsrfFromHealth` | Reads `X-CSRF-Token` response headers and JSON `data.csrf_token` from `health`, `auth/me`, and authenticated responses; persists in `SessionStorage`. |
| Mutating Request Header Injection | `RihlaAuthCsrfInterceptor.buildRequestWithHeaders` | Attaches `Accept: application/json`, `Authorization: Bearer ...` (when present), and `X-CSRF-Token` on all `POST`, `PUT`, `PATCH`, `DELETE` requests. |
| Startup Session Verification | `AuthViewModel` / `RihlaRepository.bootstrapSession()` | Calls `health` then `auth/me` on launch (clearing stale local session on `401`). |
| **No Auto-Retry on High-Risk Mutations** | `RihlaAuthCsrfInterceptor.isSafeForCsrfRetry()` + `OkHttpClient.retryOnConnectionFailure(false)` | On `403 CSRF_VALIDATION_FAILED`, safe endpoints refresh CSRF and retry once; **`POST bookings` and `POST */payments/*` NEVER auto-retry** (they silently refresh CSRF via `health` for the user's next manual action and return the `403` error). |
| Timeout Duplicate-Booking Guard | `BookingFlowViewModel.verifyBookingAfterTimeout()` | If `POST bookings` times out, the UI displays an explicit "Verify Booking Before Retrying" card calling `GET bookings` to check whether the booking already succeeded on the server. |

---

## 3. Complete Endpoint Coverage Matrix (`RihlaApiService`)

### A. Health, Auth, OTP & Account Security
| Endpoint | Status | Notes / Screen / Verification |
|---|---|---|
| `GET health` | Connected | Startup check + silent CSRF token refresh. |
| `GET auth/otp/channels` | Connected | `LoginScreen`, `RegisterScreen`, `ForgotPasswordScreen` inspect enabled channels (`whatsapp`, `sms`, `email`). |
| `POST auth/otp/login/request` | Connected | Handles HTTP `202` as pending `OtpChallenge` (not completed login). |
| `POST auth/otp/registration/request` | Connected | Sends `full_name`, `phone_country_code`, `phone`, `country_id`, `city_id`, optional `email`, `password`, `channel`; handles `202` challenge. |
| `POST auth/otp/password-reset/request` | Connected | Initiates password reset OTP challenge. |
| `POST auth/otp/verify` | Connected | Verifies code, switches HTTP `202` flow into authenticated `AuthUser` when `user` is returned. |
| `POST auth/otp/resend` | Connected | Resends challenge OTP via selected channel. |
| `GET auth/otp/status` | Connected | Polls challenge status (`pending`, `verified`, `expired`, `attempts_remaining`). |
| `POST auth/password/reset` | Connected | Completes reset with `reset_token` / challenge credentials. |
| `POST auth/login` | Connected | Email/phone + password fallback/direct login. |
| `POST auth/register` | Connected | Direct registration with Country/City dropdown selectors. |
| `POST auth/token` | Connected | Token exchange support in `RihlaApiService`. |
| `POST auth/refresh` | Connected | Refreshes active session / bearer token & user payload. |
| `POST auth/logout` | Connected | Clears server session, `RihlaCookieJar`, CSRF token, and bearer token. |
| `GET auth/me` | Connected | Verifies active session at startup & refreshes CSRF/user flags. |
| `PUT auth/me` | Connected | Updates account profile (`ProfileEditScreen`). |
| `POST auth/me/verification/request` | Connected | Re-verifies email or phone from `CustomerSecurityScreen`. |
| `GET / PUT auth/me/customer-profile` | Connected | Saves & prefills default traveler identity (`full_name_ar`, `passport_number`, `birth_date`, `passport_issue_date`, `passport_issue_place`, `birth_place`) into `BookingFlowViewModel`. |
| `GET auth/me/sessions` | Connected | Lists active sessions in `CustomerSecurityScreen`. |
| `POST auth/me/sessions/{id}/revoke` | Connected | Revokes an individual session. |
| `POST auth/me/sessions/revoke-others` | Connected | Revokes all other sessions (`CustomerSecurityScreen`). |
| `GET auth/me/activity` | Connected | Displays security & account activity log (`CustomerSecurityScreen`). |
| `POST auth/me/profile-image` | Connected | Multipart upload enforcing **2 MB** client-side size limit before upload. |

### B. Reference Data & Localization
| Endpoint | Status | Notes |
|---|---|---|
| `GET countries` | Connected | Used in `RegisterScreen` country selector (`country_id`, dial code). |
| `GET cities` | Connected | Used in `HomeSearchScreen` search pickers & `RegisterScreen` dependent `city_id` picker. |
| `GET currencies` | Connected | Loaded into reference metadata. |
| `GET stations` | Connected | Available in reference catalog / station lookups. |
| `GET companies` | Connected | Carrier catalog used on home/explore cards. |
| `GET routes` & `GET routes/{id}` | Connected | Route directory & route details. |
| `GET language/context` | Connected | Reads server locale/language context. |
| `POST language/set` | Connected | Syncs user language choice (`ar` / `en`) to server alongside `LocaleConfig`. |

### C. Trips, Seats & Exact Field Bindings
| Endpoint | Status | Field Mapping Verified |
|---|---|---|
| `GET trips/upcoming` | Connected | Feeds home upcoming showcase cards. |
| `GET trips/search` | Connected | Filters by `origin_city_id`, `destination_city_id`, `date`, optional `bus_type`. |
| `GET trips/{id}` | Connected | Feeds `TripDetailsScreen` with preloaded summary + full detail (`stops`, `segments`, `amenities`, `policies`, gallery). |
| `GET trips/{id}/seats` | Connected | Supports `segment_id`; maps interactive deck & multi-status seats (`available`, `booked`, `locked`, `held`, `blocked`, `unavailable`). |

**Verified Card & Detail Field Bindings (`RihlaDtos.kt`, `RihlaTripShowcaseCard.kt`, `TripDetailsScreen.kt`):**
- Carrier & trip identity: `company_name`, `trip_number`, `logo_path`, `cover_image_path`, `rating`, `rating_count`.
- Origin & destination (strictly separated): `origin_name` (city) vs `origin_station_name` (station); `destination_name` (city) vs `destination_station_name` (station).
- Timing: `departure_at`, `arrival_at`, and stop `scheduled_time` (with fallback calculation using `arrival_offset_minutes` / `departure_offset_minutes` against `departure_at`).
- Pricing: `amount`, `currency_code`, `currency_symbol` (with `TaxSettings` exclusive/inclusive calculation in `BookingReviewPaymentScreen`).
- Seats & bus: `available_seats` strictly separated from `total_seats`, alongside `bus_name` and `bus_type`.

### D. Payment Options, Hosted Checkout, Bookings, Requests & Tickets
| Endpoint | Status | Notes |
|---|---|---|
| `GET payment-options` | Connected | Parses both channel-array and object-map payloads (`settings`, `banks`, `tax`, `gateway.providers` with `display_name_ar` / `display_name` / `display_name_en` fallback). |
| `POST bookings` | Connected | Submits seat & full passenger dossier; protected against auto-retry on `403`/timeout. |
| `GET bookings` & `GET bookings/{id}` | Connected | Partitions upcoming (`pending`, `awaiting_payment`, `under_review`, `confirmed`, `paid`) vs past (`completed`, `expired`, `cancelled`, `rejected`). |
| `POST bookings/{id}/cancel` | Connected | Validates cancellation reason length (**3–500 chars**) before submission. |
| `POST bookings/{id}/receipt` | Connected | Multipart receipt upload (`receipt` image + `payment_channel`, `bank_id`, `reference_number`). |
| `POST bookings/{id}/payments/hosted` | Connected | Creates hosted payment attempt, launches `checkout_url` via `Intent(Intent.ACTION_VIEW)`, tracks `PaymentAttempt`. |
| `GET payments/attempts/{id}` | Connected | Polls hosted checkout status (`paid`, `pending`, `failed`) when user returns to `BookingReviewPaymentScreen`. |
| `GET payments/return` | Connected | Exposed in `RihlaApiService` & repository for deep-link / return key resolution. |
| `GET fee-policy` | Connected | Displayed inside `BookingsScreens` / cancellation & fee policy sheet. |
| `POST / GET booking-requests` & `GET booking-requests/{id}` | Connected | Submit & track booking modification/cancellation requests (3–500 char reason validation). |
| `POST bookings/{id}/review` | Connected | Post-trip 1–5 star rating + comment modal on completed bookings. |
| `GET tickets` & `GET tickets/{id}` | Connected | Multi-ticket display per booking with **ISO 18004 pure-Kotlin QR code bitmap** (`QrCodeGenerator`) encoding `qr_token`. |
| `GET tickets/verify/{qr_token}` | Connected | Verifies server ticket QR token directly from Ticket Detail screen (`verify_ticket_qr_button`). |

### E. Notifications, CMS & Support
| Endpoint | Status | Notes |
|---|---|---|
| `GET notifications` & `PUT notifications/{id}/read` | Connected | Unread badge count + mark-as-read action in `NotificationsScreen`. |
| `GET cms/pages`, `GET cms/pages/{slug}`, `GET cms/settings` | Connected | Displayed in `SupportHelpScreen` (Terms, Privacy, FAQ, Policies). |
| `GET contact-channels` & `POST contact-messages` | Connected | Support phone/WhatsApp/email quick actions + validated contact form in `SupportHelpScreen`. |

---

## 4. Verification Summary & Known Environment Limitation

### Build & Automated Verification Run in This Workspace
- **Build (`compile_applet` / Gradle debug compilation):** Passed cleanly (`0` compilation errors).
- **Automated JVM Unit & MockWebServer / OkHttp Contract Tests:**
  Executed:
  ```bash
  ./gradlew :app:testDebugUnitTest \
    --tests "com.example.Rihla*" \
    --tests "com.example.Hybrid*" \
    --tests "com.example.ExampleUnitTest"
  ```
  **Result: 39 tests run, 39 passed, 0 failed (`BUILD SUCCESSFUL`):**
  - `RihlaApiContractTest` (9/9 passed): Cookie persistence across requests, `index.php?route=` rewriting, CSRF `403` auto-refresh on safe calls, **non-retry enforcement on `POST bookings` and `POST bookings/{id}/payments/hosted`**, multipart profile image & receipt upload, HTTP `202` registration OTP + verify, hosted payment, booking review, fee policy, booking requests, QR verification, sessions, and CMS/support calls.
  - `RihlaDomainAndMappingTest` (14/14 passed): Strict separation of `available_seats` vs `total_seats`, city vs station names, `localhost` media URL rewriting, multi-gallery extraction, stop offset timestamp computation, `TaxSettings` & gateway provider parsing, ISO 18004 QR matrix finder/alignment pattern generation.
  - `RihlaViewModelsTest` (13/13 passed): Auth & OTP states, timeout duplicate-booking verification guard, cancel reason 3–500 char validation, hosted payment return polling, customer profile prefill, `BookingsPartition` (`completed`/`expired`), multi-ticket loading, QR verification, sessions/security, and CMS/support ViewModel flows.
  - `HybridRihlaRepositoryTest` (2/2 passed) & `ExampleUnitTest` (1/1 passed).

### Live Server Reachability Note
- **Private Tailscale IP (`http://100.88.166.4:8081/rihla-site/api/v1/`):** The cloud build container is isolated from the private Tailscale network (`100.88.166.4`), so live end-to-end HTTP traffic against the PHP backend could **not** be executed from the container.
- **Offline Robolectric Caveat:** `ExampleRobolectricTest` requires downloading `android-all` artifacts from Maven at runtime, which is unavailable offline in the container; pure JVM & OkHttp contract suites were used instead.
- **Physical Device / Tailscale E2E Checklist (Recommended on Device Joined to Tailscale):**
  1. Launch app on a device/emulator joined to the Tailscale tailnet and verify `GET health` & `GET trips/upcoming` populate live trips and carrier logos.
  2. Test Registration OTP (`202` -> WhatsApp/Email/SMS code -> `auth/otp/verify`) and confirm session persists across app force-stop via `auth/me`.
  3. Complete a full Search -> Trip Details -> Seat Map -> Passenger Prefill -> Hosted Checkout browser redirect (`ACTION_VIEW`) -> Polling `payments/attempts/{id}` -> QR Ticket rendering & `tickets/verify/{qr_token}`.
