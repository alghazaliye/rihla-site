package com.example.core.network

import android.util.Log
import com.example.BuildConfig
import com.squareup.moshi.JsonAdapter
import com.squareup.moshi.Moshi
import com.squareup.moshi.Types
import java.io.IOException
import java.net.ConnectException
import java.net.SocketTimeoutException
import java.net.UnknownHostException
import javax.net.ssl.SSLException

class HostingSecurityChallengeException(message: String) : IOException(message)

internal object RihlaNetLog {
    private const val TAG = "RihlaNetwork"

    fun d(message: String) {
        runCatching { Log.d(TAG, message) }
    }

    fun w(message: String) {
        runCatching { Log.w(TAG, message) }
    }

    fun e(message: String, throwable: Throwable? = null) {
        runCatching {
            if (throwable != null) Log.e(TAG, message, throwable) else Log.e(TAG, message)
        }
    }
}

sealed class ApiError(open val userMessage: String) {
    data class UnconfiguredBackend(
        override val userMessage: String = "الخادم غير مهيأ بشكل صحيح (تحقق من API_BASE_URL).",
    ) : ApiError(userMessage)

    data class UnsupportedEndpoint(
        override val userMessage: String,
    ) : ApiError(userMessage)

    data class NetworkUnavailable(
        override val userMessage: String = "لا يوجد اتصال بالإنترنت أو تعذر الوصول إلى الخادم.",
    ) : ApiError(userMessage)

    data class Timeout(
        override val userMessage: String = "انتهت مهلة الاتصال بالخادم. يرجى التحقق قبل إعادة الإرسال.",
    ) : ApiError(userMessage)

    data class SessionExpired(
        override val userMessage: String = "انتهت صلاحية الجلسة. يرجى تسجيل الدخول للمتابعة.",
    ) : ApiError(userMessage)

    data class Forbidden(
        override val userMessage: String = "ليس لديك صلاحية لتنفيذ هذا الإجراء.",
        val serverCode: String = "",
    ) : ApiError(userMessage)

    data class NotFound(
        override val userMessage: String = "العنصر المطلوب غير موجود.",
    ) : ApiError(userMessage)

    data class ValidationError(
        override val userMessage: String,
        val fieldErrors: Map<String, String> = emptyMap(),
        val serverCode: String = "",
    ) : ApiError(userMessage)

    data class SeatConflict(
        val code: String,
        override val userMessage: String,
    ) : ApiError(userMessage)

    data class Conflict(
        val code: String = "CONFLICT",
        override val userMessage: String = "يوجد تعارض مع حالة الطلب الحالية على الخادم.",
    ) : ApiError(userMessage)

    data class RateLimited(
        override val userMessage: String = "عدد كبير من الطلبات. يرجى الانتظار قليلًا ثم المحاولة مجددًا.",
    ) : ApiError(userMessage)

    data class ServerError(
        val httpCode: Int,
        override val userMessage: String = "حدث خطأ في الخادم. يرجى المحاولة لاحقًا.",
    ) : ApiError(userMessage)

    data class Unknown(
        override val userMessage: String = "حدث خطأ غير متوقع.",
    ) : ApiError(userMessage)
}

sealed interface ApiResult<out T> {
    data class Success<T>(val data: T) : ApiResult<T>
    data class Error(val error: ApiError) : ApiResult<Nothing>
}

object ApiErrorMapper {
    private val moshi = Moshi.Builder().build()
    private val mapType = Types.newParameterizedType(Map::class.java, String::class.java, Any::class.java)
    private val mapAdapter: JsonAdapter<Map<String, Any>> = moshi.adapter(mapType)

    fun fromException(throwable: Throwable): ApiError {
        val typeName = throwable::class.java.simpleName.ifBlank { "Throwable" }
        val detail = throwable.message?.trim()?.take(180).orEmpty()
        RihlaNetLog.e("Network failure [$typeName]: $detail", throwable)
        val debugSuffix = if (BuildConfig.DEBUG && detail.isNotBlank()) " ($typeName: $detail)" else if (BuildConfig.DEBUG) " ($typeName)" else ""
        return when (throwable) {
            is HostingSecurityChallengeException -> ApiError.RateLimited(
                "يخضع الاتصال حاليًا للتحقق الأمني من الاستضافة. يرجى الانتظار قليلًا ثم إعادة المحاولة.",
            )
            is SocketTimeoutException -> ApiError.Timeout(
                "انتهت مهلة الاتصال بالخادم. يرجى التحقق قبل إعادة الإرسال.$debugSuffix",
            )
            is UnknownHostException -> ApiError.NetworkUnavailable(
                "تعذر العثور على عنوان الخادم (DNS). تحقق من الإنترنت وحاول مجددًا.$debugSuffix",
            )
            is SSLException -> ApiError.NetworkUnavailable(
                "تعذر إنشاء اتصال آمن (SSL/TLS) مع الخادم.$debugSuffix",
            )
            is ConnectException -> ApiError.NetworkUnavailable(
                "تعذر الاتصال بالخادم حاليًا.$debugSuffix",
            )
            is IOException -> ApiError.NetworkUnavailable(
                "تعذر الاتصال بالخادم أو انقطع الاتصال بالشبكة.$debugSuffix",
            )
            else -> ApiError.Unknown(
                throwable.localizedMessage?.takeIf { it.isNotBlank() } ?: "حدث خطأ غير متوقع.$debugSuffix",
            )
        }
    }

    fun fromHttp(httpCode: Int, rawErrorBody: String?): ApiError {
        val snippet = rawErrorBody?.trim()?.take(500).orEmpty()
        RihlaNetLog.w("HTTP $httpCode error response: ${if (snippet.isBlank()) "<empty>" else snippet}")
        val parsed = parseSafeMap(rawErrorBody)
        val serverCode = (parsed["code"] as? String)
            ?: (parsed["error_code"] as? String)
            ?: ((parsed["error"] as? Map<*, *>)?.get("code") as? String)
            ?: ""
        val serverMessage = extractSafeMessage(parsed)
        val fieldErrors = extractFieldErrors(parsed)

        if (serverCode.equals("SEAT_NOT_AVAILABLE", ignoreCase = true) ||
            serverCode.equals("SEAT_CONFLICT", ignoreCase = true)
        ) {
            return ApiError.SeatConflict(
                code = serverCode.uppercase(),
                userMessage = serverMessage ?: "تعذر حجز أحد المقاعد المختارة لأن مستخدمًا آخر سبقك إليه. تم تحديث الخريطة.",
            )
        }

        return when (httpCode) {
            400 -> ApiError.ValidationError(
                userMessage = serverMessage ?: "الطلب غير صالح. يرجى التحقق والمحاولة مجددًا.",
                fieldErrors = fieldErrors,
                serverCode = serverCode.uppercase(),
            )
            401 -> ApiError.SessionExpired(serverMessage ?: "انتهت صلاحية الجلسة. يرجى تسجيل الدخول للمتابعة.")
            403 -> ApiError.Forbidden(
                userMessage = serverMessage ?: when {
                    serverCode.equals("CSRF_VALIDATION_FAILED", ignoreCase = true) ->
                        "تعذر التحقق من رمز الأمان (CSRF). أعد المحاولة."
                    serverCode.equals("ACCOUNT_INACTIVE", ignoreCase = true) ->
                        "هذا الحساب غير نشط حاليًا. يرجى التواصل مع الدعم."
                    else -> "ليس لديك صلاحية لتنفيذ هذا الإجراء."
                },
                serverCode = serverCode.uppercase(),
            )
            404 -> ApiError.NotFound(serverMessage ?: "المسار أو العنصر المطلوب غير موجود.")
            409 -> ApiError.Conflict(
                code = serverCode.uppercase().ifBlank { "CONFLICT" },
                userMessage = serverMessage ?: "يوجد تعارض مع حالة الطلب الحالية على الخادم.",
            )
            415, 422 -> ApiError.ValidationError(
                userMessage = serverMessage ?: "يرجى التحقق من الحقول المدخلة.",
                fieldErrors = fieldErrors,
                serverCode = serverCode.uppercase(),
            )
            429 -> ApiError.RateLimited(serverMessage ?: "تم تجاوز الحد المسموح من المحاولات. انتظر قليلًا.")
            in 500..599 -> ApiError.ServerError(
                httpCode = httpCode,
                userMessage = serverMessage ?: "حدث خطأ داخلي في الخادم ($httpCode).",
            )
            else -> ApiError.Unknown(serverMessage ?: "خطأ في الاتصال بالخادم ($httpCode).")
        }
    }

    private fun parseSafeMap(rawBody: String?): Map<String, Any> {
        if (rawBody.isNullOrBlank()) return emptyMap()
        return runCatching { mapAdapter.fromJson(rawBody) ?: emptyMap() }.getOrDefault(emptyMap())
    }

    private fun extractSafeMessage(parsed: Map<String, Any>): String? {
        val detailsMap = parsed["details"] as? Map<*, *>
        val detailsMapMsg = (detailsMap?.get("message") as? String)
            ?.takeIf { it.isNotBlank() }
        val detailsListMsg = (parsed["details"] as? List<*>)
            ?.firstOrNull()
            ?.toString()
            ?.takeIf { it.isNotBlank() }
        val candidates = listOf(
            parsed["message"] as? String,
            parsed["error"] as? String,
            (parsed["error"] as? Map<*, *>)?.get("message") as? String,
            detailsMapMsg,
            detailsListMsg,
        )
        return candidates
            .firstOrNull { !it.isNullOrBlank() }
            ?.take(240)
    }

    private fun extractFieldErrors(parsed: Map<String, Any>): Map<String, String> {
        val detailsMap = parsed["details"] as? Map<*, *>
        val nestedDetailsFields = detailsMap?.get("fields") as? Map<*, *>
        val rawErrors = (parsed["errors"] as? Map<*, *>)
            ?: nestedDetailsFields
            ?: detailsMap?.takeUnless { it.size == 1 && it.containsKey("message") }
            ?: return emptyMap()
        val result = mutableMapOf<String, String>()
        for ((key, value) in rawErrors) {
            val fieldName = key as? String ?: continue
            val msg = when (value) {
                is String -> value
                is List<*> -> value.firstOrNull()?.toString()
                else -> value?.toString()
            }
            if (!msg.isNullOrBlank()) {
                result[fieldName] = msg.take(200)
            }
        }
        return result
    }
}
