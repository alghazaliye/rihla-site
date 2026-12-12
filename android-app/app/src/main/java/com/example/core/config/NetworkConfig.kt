package com.example.core.config

import com.example.BuildConfig
import com.example.domain.model.BackendConfigStatus

object NetworkConfig {
    const val CONNECT_TIMEOUT_SECONDS = 20L
    const val READ_TIMEOUT_SECONDS = 30L
    const val WRITE_TIMEOUT_SECONDS = 30L

    val rawBaseUrl: String
        get() = BuildConfig.API_BASE_URL.trim()

    val status: BackendConfigStatus
        get() {
            val url = rawBaseUrl
            if (url.isBlank() || url.contains("YOUR_DOMAIN", ignoreCase = true)) {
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
            url.startsWith("https://", ignoreCase = true)
        }
    }

    fun resolveMediaUrl(path: String?, baseOverride: String? = null): String? {
        val rawPath = path?.trim()?.takeIf { it.isNotBlank() } ?: return null
        if (rawPath.startsWith("http://", ignoreCase = true) ||
            rawPath.startsWith("https://", ignoreCase = true)
        ) {
            return rawPath
        }
        val base = (baseOverride ?: rawBaseUrl).trim()
        val apiIdx = base.indexOf("/api/", ignoreCase = true)
        val siteRoot = when {
            apiIdx > 0 -> base.substring(0, apiIdx + 1)
            base.contains("index.php", ignoreCase = true) -> base.substringBefore("index.php")
            else -> base
        }.let { if (it.endsWith("/")) it else "$it/" }

        val cleanPath = rawPath.trimStart('/')
        if (cleanPath.isBlank()) return null
        if (rawPath.startsWith("/")) {
            val schemeEnd = siteRoot.indexOf("://")
            if (schemeEnd > 0) {
                val hostEnd = siteRoot.indexOf('/', schemeEnd + 3)
                val origin = if (hostEnd > 0) siteRoot.substring(0, hostEnd) else siteRoot.trimEnd('/')
                val siteSubpath = siteRoot.removePrefix(origin).trim('/')
                if (siteSubpath.isNotBlank() && !cleanPath.startsWith("$siteSubpath/", ignoreCase = true)) {
                    return "$siteRoot$cleanPath"
                }
                return "$origin/$cleanPath"
            }
        }
        return "$siteRoot$cleanPath"
    }
}
