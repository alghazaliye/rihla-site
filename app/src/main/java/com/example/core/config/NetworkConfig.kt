package com.example.core.config

import com.example.BuildConfig
import com.example.domain.model.BackendConfigStatus
import java.net.URI

/**
 * Two-tier safe API connection configuration:
 * Tier 1 (Bootstrap): Compiled trusted production URL (`DEFAULT_PRODUCTION_BASE_URL` / `BuildConfig.API_BASE_URL`).
 * Tier 2 (Dynamic): Admin-supplied HTTPS URL validated against trusted host allowlist, blocked/private IPs,
 * and health-probed before adoption, with automatic fallback & rollback to last-known-good URL.
 */
object NetworkConfig {
    const val DEFAULT_PRODUCTION_BASE_URL = "https://hayyansaffer.mihosting.site/api/v1/"
    const val DEFAULT_PRODUCTION_HOST = "hayyansaffer.mihosting.site"
    const val CONNECT_TIMEOUT_SECONDS = 30L
    const val READ_TIMEOUT_SECONDS = 30L
    const val WRITE_TIMEOUT_SECONDS = 30L
    const val DEFAULT_RETRY_MAX_ATTEMPTS = 1
    const val DEFAULT_SYNC_INTERVAL_MINUTES = 15

    @Volatile
    var connectTimeoutSeconds: Long = CONNECT_TIMEOUT_SECONDS

    @Volatile
    var responseTimeoutSeconds: Long = READ_TIMEOUT_SECONDS

    @Volatile
    var retryMaxAttempts: Int = DEFAULT_RETRY_MAX_ATTEMPTS

    @Volatile
    var syncIntervalMinutes: Int = DEFAULT_SYNC_INTERVAL_MINUTES

    @Volatile
    private var dynamicActiveBaseUrl: String? = null

    @Volatile
    private var lastKnownGoodBaseUrl: String? = null

    @Volatile
    private var fallbackBaseUrl: String? = null

    @Volatile
    private var trustedHosts: Set<String> = setOf(DEFAULT_PRODUCTION_HOST)

    /**
     * Applies server-provided timeout bounds without forcing a 30s floor.
     */
    fun applyServerTimeouts(connectSec: Int?, responseSec: Int?) {
        connectSec?.takeIf { it in 5..120 }?.let { connectTimeoutSeconds = it.toLong() }
        responseSec?.takeIf { it in 5..300 }?.let { responseTimeoutSeconds = it.toLong() }
    }

    fun applySyncPolicy(retryMax: Int?, syncIntervalMin: Int?) {
        retryMax?.let { retryMaxAttempts = it.coerceIn(0, 3) }
        syncIntervalMin?.let { syncIntervalMinutes = it.coerceIn(1, 1440) }
    }

    fun updateTrustedHosts(hosts: Collection<String>?) {
        val cleaned = hosts
            .orEmpty()
            .map { it.trim().lowercase().substringBefore(':') }
            .filter { it.isNotBlank() && isValidHostnameOrPublic(it) }
            .toMutableSet()
        // Always keep the compiled production host trusted so we never lock ourselves out.
        cleaned.add(DEFAULT_PRODUCTION_HOST)
        bootstrapHost()?.let { cleaned.add(it) }
        trustedHosts = cleaned
    }

    fun currentTrustedHosts(): Set<String> = trustedHosts

    /** Restores persisted dynamic/fallback/last-known-good URLs safely on app launch. */
    fun hydrateDynamicConnection(
        activeUrl: String?,
        lastGoodUrl: String?,
        fallbackUrl: String?,
        hosts: Collection<String>? = null,
    ) {
        if (!hosts.isNullOrEmpty()) {
            updateTrustedHosts(hosts)
        }
        val validLastGood = validateDynamicCandidate(lastGoodUrl)
        val validFallback = validateDynamicCandidate(fallbackUrl)
        val validActive = validateDynamicCandidate(activeUrl)
        lastKnownGoodBaseUrl = validLastGood ?: bootstrapBaseUrl()
        fallbackBaseUrl = validFallback
        dynamicActiveBaseUrl = validActive ?: validLastGood
    }

    /** Adopts a new dynamic base URL ONLY if it passes strict HTTPS + allowlist + public-host checks. */
    fun adoptValidatedBaseUrl(candidate: String?): Boolean {
        val validated = validateDynamicCandidate(candidate) ?: return false
        val previous = dynamicActiveBaseUrl ?: bootstrapBaseUrl()
        if (lastKnownGoodBaseUrl.isNullOrBlank()) {
            lastKnownGoodBaseUrl = previous
        }
        dynamicActiveBaseUrl = validated
        return true
    }

    /** Marks the currently active URL as last-known-good after a successful health check. */
    fun markCurrentAsLastKnownGood(confirmedUrl: String? = null) {
        val target = validateDynamicCandidate(confirmedUrl ?: rawBaseUrl) ?: bootstrapBaseUrl()
        lastKnownGoodBaseUrl = target
    }

    /** Rolls back to last-known-good, then fallback, then compiled bootstrap URL. Returns the chosen URL. */
    fun rollbackToSafeBaseUrl(): String {
        val current = dynamicActiveBaseUrl
        val candidates = listOfNotNull(lastKnownGoodBaseUrl, fallbackBaseUrl, bootstrapBaseUrl())
            .mapNotNull(::validateDynamicCandidate)
        val safe = candidates.firstOrNull { !it.equals(current, ignoreCase = true) }
            ?: bootstrapBaseUrl()
        dynamicActiveBaseUrl = safe
        return safe
    }

    fun activeHost(): String = extractHost(rawBaseUrl) ?: DEFAULT_PRODUCTION_HOST

    fun getLastKnownGoodBaseUrl(): String = lastKnownGoodBaseUrl ?: bootstrapBaseUrl()

    fun getFallbackBaseUrl(): String? = fallbackBaseUrl

    fun resetDynamicStateForTests() {
        dynamicActiveBaseUrl = null
        lastKnownGoodBaseUrl = null
        fallbackBaseUrl = null
        trustedHosts = setOf(DEFAULT_PRODUCTION_HOST)
        connectTimeoutSeconds = CONNECT_TIMEOUT_SECONDS
        responseTimeoutSeconds = READ_TIMEOUT_SECONDS
        retryMaxAttempts = DEFAULT_RETRY_MAX_ATTEMPTS
        syncIntervalMinutes = DEFAULT_SYNC_INTERVAL_MINUTES
    }

    private val legacyOrBlockedHosts = listOf(
        "YOUR_DOMAIN",
        "rihla.kesug.com",
        "100.88.166.4",
        "10.0.2.2",
        "localhost",
        "127.0.0.1",
        "0.0.0.0",
        "::1",
        ":8081",
    )

    private val privateIpv4Regex = Regex(
        """^(10\.|127\.|169\.254\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[0-1])\.)"""
    )

    private val isInvalidPlaceholder: (String) -> Boolean = { url ->
        url.isBlank() || legacyOrBlockedHosts.any { url.contains(it, ignoreCase = true) }
    }

    private fun extractHost(url: String?): String? {
        if (url.isNullOrBlank()) return null
        return runCatching {
            URI(url.trim()).host?.trim()?.lowercase()?.removePrefix("[")?.removeSuffix("]")
        }.getOrNull()?.takeIf { it.isNotBlank() }
    }

    private fun isValidHostnameOrPublic(host: String): Boolean {
        val h = host.trim().lowercase()
        if (h.isBlank() || h == "localhost" || h.endsWith(".local") || h.endsWith(".internal")) return false
        if (legacyOrBlockedHosts.any { h.equals(it, ignoreCase = true) }) return false
        if (privateIpv4Regex.containsMatchIn(h)) return false
        if (h == "::1" || h.startsWith("fe80:") || h.startsWith("fc") || h.startsWith("fd")) return false
        return true
    }

    private fun bootstrapHost(): String? = extractHost(bootstrapBaseUrl())

    fun bootstrapBaseUrl(): String = sanitizeBaseUrl(BuildConfig.API_BASE_URL)

    /**
     * Validates a remotely supplied or persisted dynamic base URL:
     * must be HTTPS, non-placeholder, public host, and inside `trustedHosts`.
     */
    fun validateDynamicCandidate(candidate: String?): String? {
        val trimmed = candidate?.trim().orEmpty()
        if (trimmed.isBlank()) return null
        if (isInvalidPlaceholder(trimmed)) return null
        if (!trimmed.startsWith("https://", ignoreCase = true)) return null
        val host = extractHost(trimmed) ?: return null
        if (!isValidHostnameOrPublic(host)) return null
        if (host !in trustedHosts) return null
        return if (trimmed.endsWith("/")) trimmed else "$trimmed/"
    }

    fun sanitizeBaseUrl(candidate: String?): String {
        val trimmed = candidate?.trim().orEmpty()
        if (isInvalidPlaceholder(trimmed) || !trimmed.startsWith("https://", ignoreCase = true)) {
            return DEFAULT_PRODUCTION_BASE_URL
        }
        val host = extractHost(trimmed) ?: return DEFAULT_PRODUCTION_BASE_URL
        if (!isValidHostnameOrPublic(host)) return DEFAULT_PRODUCTION_BASE_URL
        return if (trimmed.endsWith("/")) trimmed else "$trimmed/"
    }

    val rawBaseUrl: String
        get() = dynamicActiveBaseUrl?.let(::validateDynamicCandidate) ?: bootstrapBaseUrl()

    val status: BackendConfigStatus
        get() {
            val url = rawBaseUrl
            if (isInvalidPlaceholder(url)) {
                return BackendConfigStatus.PLACEHOLDER_UNCONFIGURED
            }
            if (!BuildConfig.DEBUG && !url.startsWith("https://", ignoreCase = true)) {
                return BackendConfigStatus.INVALID_HTTPS_IN_RELEASE
            }
            return BackendConfigStatus.CONFIGURED
        }

    val isConfigured: Boolean
        get() = status == BackendConfigStatus.CONFIGURED

    val usesQueryRouteFallback: Boolean
        get() = true

    /**
     * Retrofit requires a syntactically valid base URL ending with '/'.
     * Standard format is `{API_BASE}/index.php?route={path}` via [RihlaAuthCsrfInterceptor].
     */
    fun normalizedBaseUrlForRetrofit(overrideUrl: String? = null): String {
        val raw = overrideUrl?.let(::validateDynamicCandidate) ?: rawBaseUrl
        val candidate = when {
            raw.contains("index.php", ignoreCase = true) -> {
                raw.substringBefore("index.php").ifBlank { DEFAULT_PRODUCTION_BASE_URL }
            }
            raw.startsWith("http://", true) || raw.startsWith("https://", true) -> raw
            else -> DEFAULT_PRODUCTION_BASE_URL
        }
        return if (candidate.endsWith("/")) candidate else "$candidate/"
    }

    fun isHttpsValidForRelease(url: String, isDebugBuild: Boolean): Boolean {
        if (isInvalidPlaceholder(url)) return false
        val host = extractHost(url) ?: return false
        if (!isValidHostnameOrPublic(host)) return false
        return if (isDebugBuild) {
            url.startsWith("https://", ignoreCase = true) || url.startsWith("http://", ignoreCase = true)
        } else {
            url.startsWith("https://", ignoreCase = true)
        }
    }

    fun resolveMediaUrl(path: String?, baseOverride: String? = null): String? {
        val rawPath = path
            ?.trim()
            ?.trim('"', '\'')
            ?.replace('\\', '/')
            ?.trim()
            ?.takeIf {
                it.isNotBlank() &&
                    !it.equals("null", ignoreCase = true) &&
                    !it.equals("undefined", ignoreCase = true) &&
                    !it.equals("false", ignoreCase = true)
            }
            ?: return null

        val base = (baseOverride ?: rawBaseUrl).trim()
        val apiIdx = base.indexOf("/api/", ignoreCase = true)
        val siteRoot = when {
            apiIdx > 0 -> base.substring(0, apiIdx + 1)
            base.contains("index.php", ignoreCase = true) -> base.substringBefore("index.php")
            else -> base
        }.let { if (it.endsWith("/")) it else "$it/" }

        val schemeEnd = siteRoot.indexOf("://")
        val siteScheme = if (schemeEnd > 0) siteRoot.substring(0, schemeEnd) else "https"
        val origin = if (schemeEnd > 0) {
            val hostEnd = siteRoot.indexOf('/', schemeEnd + 3)
            if (hostEnd > 0) siteRoot.substring(0, hostEnd) else siteRoot.trimEnd('/')
        } else {
            ""
        }
        val siteSubpath = if (origin.isNotEmpty()) siteRoot.removePrefix(origin).trim('/') else ""

        val candidate = if (rawPath.startsWith("//")) "$siteScheme:$rawPath" else rawPath

        // Reject any explicit URI scheme other than http/https (e.g. javascript:, data:, file:, intent:).
        val schemePrefix = Regex("""^([a-zA-Z][a-zA-Z0-9+.-]*):""").find(candidate)?.groupValues?.get(1)?.lowercase()
        if (schemePrefix != null && schemePrefix != "http" && schemePrefix != "https") {
            return null
        }

        if (candidate.startsWith("http://", ignoreCase = true) ||
            candidate.startsWith("https://", ignoreCase = true)
        ) {
            val urlSchemeEnd = candidate.indexOf("://")
            val authorityStart = urlSchemeEnd + 3
            val pathStart = candidate.indexOf('/', authorityStart)
            val authority = if (pathStart > 0) candidate.substring(authorityStart, pathStart) else candidate.substring(authorityStart)
            val host = authority.substringBefore(':').lowercase()
            if ((host == "localhost" || host == "127.0.0.1" || host == "0.0.0.0" || host == "::1") && origin.isNotEmpty()) {
                val remainder = if (pathStart > 0) candidate.substring(pathStart) else "/"
                val cleanRemainder = remainder.trimStart('/')
                val rewritten = if (siteSubpath.isNotBlank() && !cleanRemainder.startsWith("$siteSubpath/", ignoreCase = true)) {
                    "$siteRoot$cleanRemainder"
                } else {
                    "$origin/$cleanRemainder"
                }
                return rewritten.replace(" ", "%20")
            }
            return candidate.replace(" ", "%20")
        }

        val cleanPath = candidate.trimStart('/')
        if (cleanPath.isBlank()) return null
        val resolved = if (candidate.startsWith("/") && origin.isNotEmpty()) {
            if (siteSubpath.isNotBlank() && !cleanPath.startsWith("$siteSubpath/", ignoreCase = true)) {
                "$siteRoot$cleanPath"
            } else {
                "$origin/$cleanPath"
            }
        } else {
            "$siteRoot$cleanPath"
        }
        return resolved.replace(" ", "%20")
    }

    /**
     * Resolves link URLs strictly accepting absolute http/https URLs or relative paths starting with '/'.
     * Rejects unsafe schemes (e.g. javascript:, data:, file:, intent:).
     */
    fun resolveLinkUrl(path: String?, baseOverride: String? = null): String? {
        val raw = path
            ?.trim()
            ?.trim('"', '\'')
            ?.takeIf {
                it.isNotBlank() &&
                    !it.equals("null", ignoreCase = true) &&
                    !it.equals("undefined", ignoreCase = true) &&
                    !it.equals("false", ignoreCase = true)
            }
            ?: return null

        if (raw.startsWith("http://", ignoreCase = true) ||
            raw.startsWith("https://", ignoreCase = true)
        ) {
            return resolveMediaUrl(raw, baseOverride)
        }
        if (raw.startsWith("/") && !raw.startsWith("//")) {
            return resolveMediaUrl(raw, baseOverride)
        }
        return null
    }
}
