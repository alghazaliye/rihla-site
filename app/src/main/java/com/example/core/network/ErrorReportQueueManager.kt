package com.example.core.network

import android.content.Context
import android.os.Build
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.example.BuildConfig
import com.squareup.moshi.JsonAdapter
import com.squareup.moshi.JsonClass
import com.squareup.moshi.Moshi
import com.squareup.moshi.Types
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

private val Context.errorReportDataStore: DataStore<Preferences> by preferencesDataStore(
    name = "rihla_error_reports_queue",
)

@JsonClass(generateAdapter = true)
data class QueuedErrorReport(
    val message: String,
    val screen: String? = null,
    val operation: String? = null,
    val errorCode: String? = null,
    val details: Map<String, String> = emptyMap(),
    val occurredAt: String,
    val deviceType: String = "android",
    val deviceModel: String = "",
    val osVersion: String = "",
    val appVersion: String = "",
)

/**
 * Stores failed critical API / UI error reports offline in DataStore and flushes
 * them with secret/PII scrubbing once connectivity recovers.
 */
class ErrorReportQueueManager(private val context: Context) {

    private val queueKey = stringPreferencesKey("pending_reports_json")
    private val flushMutex = Mutex()
    private val moshi: Moshi = Moshi.Builder().addLast(KotlinJsonAdapterFactory()).build()
    private val listType = Types.newParameterizedType(List::class.java, QueuedErrorReport::class.java)
    private val listAdapter: JsonAdapter<List<QueuedErrorReport>> = moshi.adapter(listType)

    suspend fun enqueue(
        message: String,
        screen: String? = null,
        operation: String? = null,
        errorCode: String? = null,
        details: Map<String, String> = emptyMap(),
    ): QueuedErrorReport {
        val entry = buildSanitizedReport(
            message = message,
            screen = screen,
            operation = operation,
            errorCode = errorCode,
            details = details,
        )
        flushMutex.withLock {
            val current = readQueueLocked().toMutableList()
            if (current.size >= MAX_QUEUED_REPORTS) {
                current.removeAt(0)
            }
            current.add(entry)
            writeQueueLocked(current)
        }
        ErrorReportSyncScheduler.schedule(context)
        return entry
    }

    suspend fun flushPending(sender: suspend (QueuedErrorReport) -> Boolean): Int {
        return flushMutex.withLock {
            val current = readQueueLocked()
            if (current.isEmpty()) return@withLock 0
            val remaining = mutableListOf<QueuedErrorReport>()
            var sentCount = 0
            var stopBatch = false
            for (item in current) {
                if (stopBatch) {
                    remaining.add(item)
                    continue
                }
                val delivered = runCatching { sender(item) }.getOrDefault(false)
                if (delivered) {
                    sentCount++
                } else {
                    remaining.add(item)
                    stopBatch = true
                }
            }
            writeQueueLocked(remaining)
            sentCount
        }
    }

    suspend fun pendingCount(): Int = flushMutex.withLock { readQueueLocked().size }

    private suspend fun readQueueLocked(): List<QueuedErrorReport> {
        val raw = context.errorReportDataStore.data.first()[queueKey].orEmpty()
        if (raw.isBlank()) return emptyList()
        return runCatching { listAdapter.fromJson(raw).orEmpty() }.getOrDefault(emptyList())
    }

    private suspend fun writeQueueLocked(items: List<QueuedErrorReport>) {
        context.errorReportDataStore.edit { prefs ->
            if (items.isEmpty()) {
                prefs.remove(queueKey)
            } else {
                prefs[queueKey] = listAdapter.toJson(items)
            }
        }
    }

    companion object {
        private const val MAX_QUEUED_REPORTS = 25
        private val SENSITIVE_KEY_TOKENS = setOf(
            "password",
            "token",
            "csrf",
            "bearer",
            "passport",
            "secret",
            "authorization",
            "cookie",
            "trust",
        )

        fun buildSanitizedReport(
            message: String,
            screen: String? = null,
            operation: String? = null,
            errorCode: String? = null,
            details: Map<String, String> = emptyMap(),
        ): QueuedErrorReport {
            val cleanDetails = details
                .filterKeys { key ->
                    val lower = key.lowercase(Locale.US)
                    SENSITIVE_KEY_TOKENS.none { lower.contains(it) }
                }
                .mapValues { (_, value) -> value.take(240) }
            val cleanAppVersion = BuildConfig.VERSION_NAME
                .replace(Regex("[^0-9.]"), "")
                .ifBlank { "1.0" }
            val model = "${Build.MANUFACTURER.orEmpty()} ${Build.MODEL.orEmpty()}".trim().take(120)
            val osVersion = "Android ${Build.VERSION.RELEASE.orEmpty()}".trim().take(60)
            return QueuedErrorReport(
                message = message.trim().take(1000).ifBlank { "Unknown client error" },
                screen = screen?.trim()?.take(160)?.takeIf { it.isNotBlank() },
                operation = operation?.trim()?.take(160)?.takeIf { it.isNotBlank() },
                errorCode = errorCode?.trim()?.take(64)?.takeIf { it.isNotBlank() },
                details = cleanDetails,
                occurredAt = utcIsoNow(),
                deviceType = "android",
                deviceModel = model,
                osVersion = osVersion,
                appVersion = cleanAppVersion,
            )
        }

        fun shouldReportCriticalError(error: ApiError): Boolean = when (error) {
            is ApiError.ServerError -> error.httpCode >= 500
            is ApiError.Unknown -> true
            else -> false
        }

        private fun utcIsoNow(): String {
            val fmt = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US)
            fmt.timeZone = TimeZone.getTimeZone("UTC")
            return fmt.format(Date())
        }
    }
}
