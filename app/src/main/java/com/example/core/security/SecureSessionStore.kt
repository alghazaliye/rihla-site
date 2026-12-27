package com.example.core.security

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.example.domain.model.AppLanguage
import com.example.domain.model.ThemeMode
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.flow.map
import java.security.KeyStore
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

private val Context.rihlaDataStore: DataStore<Preferences> by preferencesDataStore(name = "rihla_secure_prefs")

interface SessionStorage {
    val languageFlow: Flow<AppLanguage>
    suspend fun getLanguage(): AppLanguage
    suspend fun setLanguage(language: AppLanguage)
    suspend fun hasExplicitLanguage(): Boolean = true

    val themeModeFlow: Flow<ThemeMode>
    suspend fun setThemeMode(mode: ThemeMode)

    val timezoneFlow: Flow<String>
        get() = flowOf("Asia/Riyadh")
    suspend fun getTimezone(): String = "Asia/Riyadh"
    suspend fun setTimezone(timezone: String) {}

    val onboardingSeenFlow: Flow<Boolean>
        get() = flowOf(false)
    suspend fun isOnboardingSeen(): Boolean = false
    suspend fun setOnboardingSeen(seen: Boolean) {}

    suspend fun saveBearerToken(token: String?)
    suspend fun getBearerToken(): String?

    suspend fun saveCsrfToken(token: String?)
    suspend fun getCsrfToken(): String?

    suspend fun saveCookieHeader(cookieHeader: String?)
    suspend fun getCookieHeader(): String?

    suspend fun saveTrustToken(token: String?) {}
    suspend fun getTrustToken(): String? = null

    suspend fun saveTrustExpiresAt(expiresAt: String?) {}
    suspend fun getTrustExpiresAt(): String? = null

    /** Stable per-installation identifier used by the server for trusted-device state. */
    suspend fun getDeviceIdentifier(): String

    // Persistent remote config cache & two-tier dynamic connection state
    suspend fun saveCachedRemoteConfigJson(json: String?) {}
    suspend fun getCachedRemoteConfigJson(): String? = null
    suspend fun saveCachedConfigRevision(revision: Long) {}
    suspend fun getCachedConfigRevision(): Long = 0L
    suspend fun saveLastSyncAtMs(timestampMs: Long) {}
    suspend fun getLastSyncAtMs(): Long = 0L
    suspend fun saveActiveApiBaseUrl(url: String?) {}
    suspend fun getActiveApiBaseUrl(): String? = null
    suspend fun saveLastKnownGoodApiBaseUrl(url: String?) {}
    suspend fun getLastKnownGoodApiBaseUrl(): String? = null
    suspend fun saveFallbackApiBaseUrl(url: String?) {}
    suspend fun getFallbackApiBaseUrl(): String? = null
    suspend fun saveTrustedApiHosts(hostsCsv: String?) {}
    suspend fun getTrustedApiHosts(): String? = null

    suspend fun clearSession()
}

class EncryptedSessionStore(private val context: Context) : SessionStorage {

    private object Keys {
        val BEARER_TOKEN = stringPreferencesKey("enc_bearer_token")
        val CSRF_TOKEN = stringPreferencesKey("enc_csrf_token")
        val SESSION_COOKIES = stringPreferencesKey("enc_session_cookies")
        val TRUST_TOKEN = stringPreferencesKey("enc_trust_token")
        val TRUST_EXPIRES_AT = stringPreferencesKey("trust_expires_at")
        val DEVICE_IDENTIFIER = stringPreferencesKey("enc_device_identifier")
        val APP_LANGUAGE = stringPreferencesKey("app_language")
        val THEME_MODE = stringPreferencesKey("theme_mode")
        val TIMEZONE = stringPreferencesKey("user_timezone")
        val ONBOARDING_SEEN = booleanPreferencesKey("onboarding_seen")
        val CACHED_REMOTE_CONFIG = stringPreferencesKey("cached_remote_config_json")
        val CACHED_CONFIG_REVISION = stringPreferencesKey("cached_config_revision")
        val LAST_SYNC_AT_MS = stringPreferencesKey("last_sync_at_ms")
        val ACTIVE_API_BASE_URL = stringPreferencesKey("active_api_base_url")
        val LAST_GOOD_API_BASE_URL = stringPreferencesKey("last_good_api_base_url")
        val FALLBACK_API_BASE_URL = stringPreferencesKey("fallback_api_base_url")
        val TRUSTED_API_HOSTS = stringPreferencesKey("trusted_api_hosts_csv")
    }

    override val languageFlow: Flow<AppLanguage> = context.rihlaDataStore.data.map { prefs ->
        AppLanguage.fromCode(prefs[Keys.APP_LANGUAGE])
    }

    override suspend fun getLanguage(): AppLanguage {
        return languageFlow.first()
    }

    override suspend fun hasExplicitLanguage(): Boolean {
        return context.rihlaDataStore.data.first()[Keys.APP_LANGUAGE] != null
    }

    override suspend fun setLanguage(language: AppLanguage) {
        context.getSharedPreferences("rihla_locale_hint", Context.MODE_PRIVATE)
            .edit()
            .putString("app_language", language.code)
            .apply()
        context.rihlaDataStore.edit { prefs ->
            prefs[Keys.APP_LANGUAGE] = language.code
        }
    }

    override val themeModeFlow: Flow<ThemeMode> = context.rihlaDataStore.data.map { prefs ->
        ThemeMode.fromCode(prefs[Keys.THEME_MODE])
    }

    override suspend fun setThemeMode(mode: ThemeMode) {
        context.rihlaDataStore.edit { prefs ->
            prefs[Keys.THEME_MODE] = mode.code
        }
    }

    override val timezoneFlow: Flow<String> = context.rihlaDataStore.data.map { prefs ->
        prefs[Keys.TIMEZONE]?.takeIf { it.isNotBlank() } ?: "Asia/Riyadh"
    }

    override suspend fun getTimezone(): String = timezoneFlow.first()

    override suspend fun setTimezone(timezone: String) {
        val clean = timezone.trim().ifBlank { "Asia/Riyadh" }
        context.rihlaDataStore.edit { prefs ->
            prefs[Keys.TIMEZONE] = clean
        }
    }

    override val onboardingSeenFlow: Flow<Boolean> = context.rihlaDataStore.data.map { prefs ->
        prefs[Keys.ONBOARDING_SEEN] ?: false
    }

    override suspend fun isOnboardingSeen(): Boolean = onboardingSeenFlow.first()

    override suspend fun setOnboardingSeen(seen: Boolean) {
        context.rihlaDataStore.edit { prefs ->
            prefs[Keys.ONBOARDING_SEEN] = seen
        }
    }

    override suspend fun saveBearerToken(token: String?) {
        saveEncryptedValue(Keys.BEARER_TOKEN, token)
    }

    override suspend fun getBearerToken(): String? {
        return readEncryptedValue(Keys.BEARER_TOKEN)
    }

    override suspend fun saveCsrfToken(token: String?) {
        saveEncryptedValue(Keys.CSRF_TOKEN, token)
    }

    override suspend fun getCsrfToken(): String? {
        return readEncryptedValue(Keys.CSRF_TOKEN)
    }

    override suspend fun saveCookieHeader(cookieHeader: String?) {
        saveEncryptedValue(Keys.SESSION_COOKIES, cookieHeader)
    }

    override suspend fun getCookieHeader(): String? {
        return readEncryptedValue(Keys.SESSION_COOKIES)
    }

    override suspend fun saveTrustToken(token: String?) {
        saveEncryptedValue(Keys.TRUST_TOKEN, token)
    }

    override suspend fun getTrustToken(): String? {
        return readEncryptedValue(Keys.TRUST_TOKEN)
    }

    override suspend fun saveTrustExpiresAt(expiresAt: String?) {
        context.rihlaDataStore.edit { prefs ->
            if (expiresAt.isNullOrBlank()) {
                prefs.remove(Keys.TRUST_EXPIRES_AT)
            } else {
                prefs[Keys.TRUST_EXPIRES_AT] = expiresAt.trim()
            }
        }
    }

    override suspend fun getTrustExpiresAt(): String? {
        return context.rihlaDataStore.data.first()[Keys.TRUST_EXPIRES_AT]
    }

    override suspend fun getDeviceIdentifier(): String {
        val existing = readEncryptedValue(Keys.DEVICE_IDENTIFIER)
        if (!existing.isNullOrBlank()) return existing
        val generated = UUID.randomUUID().toString()
        saveEncryptedValue(Keys.DEVICE_IDENTIFIER, generated)
        return generated
    }

    private suspend fun savePlain(key: Preferences.Key<String>, value: String?) {
        context.rihlaDataStore.edit { prefs ->
            if (value.isNullOrBlank()) prefs.remove(key) else prefs[key] = value.trim()
        }
    }

    private suspend fun readPlain(key: Preferences.Key<String>): String? =
        context.rihlaDataStore.data.first()[key]?.takeIf { it.isNotBlank() }

    override suspend fun saveCachedRemoteConfigJson(json: String?) = savePlain(Keys.CACHED_REMOTE_CONFIG, json)
    override suspend fun getCachedRemoteConfigJson(): String? = readPlain(Keys.CACHED_REMOTE_CONFIG)
    override suspend fun saveCachedConfigRevision(revision: Long) = savePlain(Keys.CACHED_CONFIG_REVISION, revision.toString())
    override suspend fun getCachedConfigRevision(): Long = readPlain(Keys.CACHED_CONFIG_REVISION)?.toLongOrNull() ?: 0L
    override suspend fun saveLastSyncAtMs(timestampMs: Long) = savePlain(Keys.LAST_SYNC_AT_MS, timestampMs.toString())
    override suspend fun getLastSyncAtMs(): Long = readPlain(Keys.LAST_SYNC_AT_MS)?.toLongOrNull() ?: 0L
    override suspend fun saveActiveApiBaseUrl(url: String?) = savePlain(Keys.ACTIVE_API_BASE_URL, url)
    override suspend fun getActiveApiBaseUrl(): String? = readPlain(Keys.ACTIVE_API_BASE_URL)
    override suspend fun saveLastKnownGoodApiBaseUrl(url: String?) = savePlain(Keys.LAST_GOOD_API_BASE_URL, url)
    override suspend fun getLastKnownGoodApiBaseUrl(): String? = readPlain(Keys.LAST_GOOD_API_BASE_URL)
    override suspend fun saveFallbackApiBaseUrl(url: String?) = savePlain(Keys.FALLBACK_API_BASE_URL, url)
    override suspend fun getFallbackApiBaseUrl(): String? = readPlain(Keys.FALLBACK_API_BASE_URL)
    override suspend fun saveTrustedApiHosts(hostsCsv: String?) = savePlain(Keys.TRUSTED_API_HOSTS, hostsCsv)
    override suspend fun getTrustedApiHosts(): String? = readPlain(Keys.TRUSTED_API_HOSTS)

    override suspend fun clearSession() {
        context.rihlaDataStore.edit { prefs ->
            prefs.remove(Keys.BEARER_TOKEN)
            prefs.remove(Keys.CSRF_TOKEN)
            prefs.remove(Keys.SESSION_COOKIES)
            prefs.remove(Keys.TRUST_TOKEN)
            prefs.remove(Keys.TRUST_EXPIRES_AT)
        }
    }

    private suspend fun saveEncryptedValue(key: Preferences.Key<String>, plainText: String?) {
        context.rihlaDataStore.edit { prefs ->
            if (plainText.isNullOrBlank()) {
                prefs.remove(key)
            } else {
                prefs[key] = KeystoreCrypto.encrypt(plainText)
            }
        }
    }

    private suspend fun readEncryptedValue(key: Preferences.Key<String>): String? {
        val cipherText = context.rihlaDataStore.data.first()[key] ?: return null
        return runCatching { KeystoreCrypto.decrypt(cipherText) }.getOrNull()
    }

    private object KeystoreCrypto {
        private const val ANDROID_KEYSTORE = "AndroidKeyStore"
        private const val KEY_ALIAS = "rihla_session_aes_key_v1"
        private const val TRANSFORMATION = "AES/GCM/NoPadding"
        private const val GCM_TAG_BITS = 128

        private fun getOrCreateKey(): SecretKey {
            val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
            val existing = keyStore.getKey(KEY_ALIAS, null) as? SecretKey
            if (existing != null) return existing

            val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
            val spec = KeyGenParameterSpec.Builder(
                KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build()
            generator.init(spec)
            return generator.generateKey()
        }

        fun encrypt(plainText: String): String {
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
            val iv = cipher.iv
            val encrypted = cipher.doFinal(plainText.toByteArray(Charsets.UTF_8))
            val combined = ByteArray(1 + iv.size + encrypted.size)
            combined[0] = iv.size.toByte()
            System.arraycopy(iv, 0, combined, 1, iv.size)
            System.arraycopy(encrypted, 0, combined, 1 + iv.size, encrypted.size)
            return Base64.encodeToString(combined, Base64.NO_WRAP)
        }

        fun decrypt(encoded: String): String {
            val combined = Base64.decode(encoded, Base64.NO_WRAP)
            val ivSize = combined[0].toInt() and 0xFF
            val iv = combined.copyOfRange(1, 1 + ivSize)
            val cipherBytes = combined.copyOfRange(1 + ivSize, combined.size)
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(Cipher.DECRYPT_MODE, getOrCreateKey(), GCMParameterSpec(GCM_TAG_BITS, iv))
            return String(cipher.doFinal(cipherBytes), Charsets.UTF_8)
        }
    }
}
