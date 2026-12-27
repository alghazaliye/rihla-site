package com.example

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.example.domain.model.AppLanguage
import com.example.domain.model.ThemeMode
import com.example.ui.navigation.RihlaRootNav
import com.example.ui.theme.RihlaTheme
import com.example.ui.theme.resolveEffectiveDarkTheme
import com.example.ui.viewmodel.RihlaAppViewModel
import java.util.Locale

class MainActivity : ComponentActivity() {

    private var appliedLanguageCode: String = AppLanguage.ARABIC.code

    override fun attachBaseContext(newBase: Context) {
        val savedCode = newBase.getSharedPreferences("rihla_locale_hint", Context.MODE_PRIVATE)
            .getString("app_language", AppLanguage.ARABIC.code)
            ?: AppLanguage.ARABIC.code
        appliedLanguageCode = savedCode
        val locale = Locale.forLanguageTag(savedCode)
        Locale.setDefault(locale)
        val config = Configuration(newBase.resources.configuration).apply {
            setLocale(locale)
            setLayoutDirection(locale)
        }
        super.attachBaseContext(newBase.createConfigurationContext(config))
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val appContainer = (application as RihlaApplication).container

        setContent {
            val appViewModel: RihlaAppViewModel = viewModel(
                factory = RihlaAppViewModel.Factory(appContainer.repository, appContainer.errorReportQueue),
            )
            val language by appViewModel.language.collectAsStateWithLifecycle()
            val themeMode by appViewModel.themeMode.collectAsStateWithLifecycle()
            val appSettings by appViewModel.appSettings.collectAsStateWithLifecycle()
            val isSystemDark = isSystemInDarkTheme()
            val effectiveDark = resolveEffectiveDarkTheme(themeMode, isSystemDark, appSettings)

            LaunchedEffect(effectiveDark) {
                enableEdgeToEdge(
                    statusBarStyle = if (effectiveDark) {
                        SystemBarStyle.dark(Color.TRANSPARENT)
                    } else {
                        SystemBarStyle.light(Color.TRANSPARENT, Color.TRANSPARENT)
                    },
                    navigationBarStyle = if (effectiveDark) {
                        SystemBarStyle.dark(Color.TRANSPARENT)
                    } else {
                        SystemBarStyle.light(Color.TRANSPARENT, Color.TRANSPARENT)
                    },
                )
            }

            LaunchedEffect(language) {
                if (language.code != appliedLanguageCode) {
                    recreate()
                }
            }

            RihlaTheme(
                language = language,
                themeMode = themeMode,
                serverSettings = appSettings,
            ) {
                RihlaRootNav(
                    container = appContainer,
                    appViewModel = appViewModel,
                )
            }
        }
    }
}
