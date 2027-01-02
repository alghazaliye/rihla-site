package com.aistudio.rihla.v2k9mx.data

import android.content.Context
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import java.util.UUID

private val Context.hayyaSessionDataStore by preferencesDataStore(name = "hayya_session")

class SessionStore(private val context: Context) {
    private val csrfKey = stringPreferencesKey("csrf_token")
    private val bearerKey = stringPreferencesKey("bearer_token")
    private val cookiesKey = stringPreferencesKey("session_cookies")
    private val deviceIdKey = stringPreferencesKey("device_id")

    suspend fun getOrCreateDeviceId(): String {
        val existing = context.hayyaSessionDataStore.data.map { it[deviceIdKey] ?: "" }.first()
        if (existing.isNotBlank()) return existing
        val generated = "and-${UUID.randomUUID()}"
        context.hayyaSessionDataStore.edit { prefs ->
            val current = prefs[deviceIdKey]
            if (current.isNullOrBlank()) prefs[deviceIdKey] = generated
        }
        return context.hayyaSessionDataStore.data.map { it[deviceIdKey] ?: generated }.first()
    }

    suspend fun getCsrfToken(): String =
        context.hayyaSessionDataStore.data.map { it[csrfKey] ?: "" }.first()

    suspend fun saveCsrfToken(token: String) {
        if (token.isNotBlank()) {
            context.hayyaSessionDataStore.edit { it[csrfKey] = token }
        }
    }

    suspend fun getBearerToken(): String =
        context.hayyaSessionDataStore.data.map { it[bearerKey] ?: "" }.first()

    suspend fun saveBearerToken(token: String) {
        context.hayyaSessionDataStore.edit {
            if (token.isBlank()) it.remove(bearerKey) else it[bearerKey] = token
        }
    }

    suspend fun getCookieHeader(): String =
        context.hayyaSessionDataStore.data.map { it[cookiesKey] ?: "" }.first()

    suspend fun saveCookieHeader(cookieHeader: String) {
        context.hayyaSessionDataStore.edit {
            if (cookieHeader.isBlank()) it.remove(cookiesKey) else it[cookiesKey] = cookieHeader
        }
    }

    suspend fun clearSession() {
        context.hayyaSessionDataStore.edit {
            it.remove(bearerKey)
            it.remove(cookiesKey)
        }
    }
}
