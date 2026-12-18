package com.example.core.config

import com.example.BuildConfig
import com.example.domain.model.BackendConfigStatus

object NetworkConfig {
    const val CONNECT_TIMEOUT_SECONDS = 20L
    const val READ_TIMEOUT_SECONDS = 30L
    const val WRITE_TIMEOUT_SECONDS = 30L

    @Volatile
    var connectTimeoutSeconds: Long = CONNECT_TIMEOUT_SECONDS

    @Volatile
    var responseTimeoutSeconds: Long = READ_TIMEOUT_SECONDS

    fun applyServerTimeouts(connectSec: Int?, responseSec: Int?) {
        connectSec?.takeIf { it in 5..120 }?.let { connectTimeoutSeconds = it.toLong() }
        responseSec?.takeIf { it in 5..300 }?.let { responseTimeoutSeconds = it.toLong() }
    }

    val rawBaseUrl: String
        get() = BuildConfig.API_BASE_URL.trim()

    private val permittedCleartextDevHosts = setOf(
        "100.88.166.4",
        "10.0.2.2",
        "127.0.0.1",
        "localhost",
    )

    private fun extractHost(url: String): String {
        val afterScheme = url.substringAfter("://", "")
        val authority = afterScheme.substringBefore('/')
        return authority.substringBefore(':').lowercase()
    }

    fun isExplicitlyPermittedDevHttp(url: String): Boolean {
        if (!url.startsWith("http://", ignoreCase = true)) return false
        return extractHost(url) in permittedCleartextDevHosts
    }

    val status: BackendConfigStatus
        get() {
            val url = rawBaseUrl
            if (url.isBlank() || url.contains("YOUR_DOMAIN", ignoreCase = true)) {
                return BackendConfigStatus.PLACEHOLDER_UNCONFIGURED
            }
            if (!BuildConfig.DEBUG &&
                !url.startsWith("https://", ignoreCase = true) &&
                !isExplicitlyPermittedDevHttp(url)
            ) {
                return BackendConfigStatus.INVALID_HTTPS_IN_RELEASE
            }
            return BackendConfigStatus.CONFIGURED
        }

    val isConfigured: Boolean
        get() = status == BackendConfigStatus.CONFIGURED

    val usesQueryRouteFallback: Boolean
        get() = rawBaseUrl.contains("index.php", ignoreCase = true) ||
            !rawBaseUrl.contains("YOUR_DOMAIN", ignoreCase = true)

    /**
     * Retrofit requires a syntactically valid base URL ending with '/'.
     * Standard format is `{API_BASE}/index.php?route={path}` via [RihlaAuthCsrfInterceptor].
     */
    fun normalizedBaseUrlForRetrofit(): String {
        val raw = rawBaseUrl
        val candidate = when {
            raw.contains("index.php", ignoreCase = true) -> {
                raw.substringBefore("index.php").ifBlank { "https://YOUR_DOMAIN/api/v1/" }
            }
            raw.startsWith("http://", true) || raw.startsWith("https://", true) -> raw
            else -> "https://YOUR_DOMAIN/api/v1/"
        }
        return if (candidate.endsWith("/")) candidate else "$candidate/"
    }

    fun isHttpsValidForRelease(url: String, isDebugBuild: Boolean): Boolean {
        if (url.isBlank() || url.contains("YOUR_DOMAIN", ignoreCase = true)) return false
        return if (isDebugBuild) {
            url.startsWith("https://", ignoreCase = true) || url.startsWith("http://", ignoreCase = true)
        } else {
            url.startsWith("https://", ignoreCase = true) || isExplicitlyPermittedDevHttp(url)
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
        val siteScheme = if (schemeEnd > 0) siteRoot.substring(0, schemeEnd) else "http"
        val origin = if (schemeEnd > 0) {
            val hostEnd = siteRoot.indexOf('/', schemeEnd + 3)
            if (hostEnd > 0) siteRoot.substring(0, hostEnd) else siteRoot.trimEnd('/')
        } else {
            ""
        }
        val siteSubpath = if (origin.isNotEmpty()) siteRoot.removePrefix(origin).trim('/') else ""

        val candidate = if (rawPath.startsWith("//")) "$siteScheme:$rawPath" else rawPath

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
