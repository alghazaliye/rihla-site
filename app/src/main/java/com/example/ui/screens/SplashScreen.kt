package com.example.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import coil.compose.AsyncImage
import com.example.R
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppStatusInfo
import com.example.domain.model.AppVersionInfo
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.RihlaBrandMark
import com.example.ui.viewmodel.SessionState
import kotlinx.coroutines.delay

@Composable
fun SplashScreen(
    sessionState: SessionState,
    splashError: String?,
    isArabic: Boolean,
    appStatus: AppStatusInfo = AppStatusInfo(),
    appSettings: AndroidAppSettings = AndroidAppSettings(),
    appVersion: AppVersionInfo = AppVersionInfo(),
    onboardingSeen: Boolean = true,
    onRetry: () -> Unit,
    onOpenUpdateUrl: (String) -> Unit = {},
    onNavigateToOnboarding: () -> Unit = {},
    onNavigateToHome: () -> Unit,
) {
    val isBlockedByMaintenance = appStatus.maintenanceMode || appSettings.maintenanceMode
    val isBlockedByForceUpdate = appVersion.isForced

    LaunchedEffect(
        sessionState,
        splashError,
        isBlockedByMaintenance,
        isBlockedByForceUpdate,
        onboardingSeen,
    ) {
        if (sessionState !is SessionState.Checking &&
            splashError == null &&
            !isBlockedByMaintenance &&
            !isBlockedByForceUpdate
        ) {
            delay(450L)
            if (!onboardingSeen) {
                onNavigateToOnboarding()
            } else {
                onNavigateToHome()
            }
        }
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    colors = listOf(
                        MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.45f),
                        MaterialTheme.colorScheme.background,
                        MaterialTheme.colorScheme.secondaryContainer.copy(alpha = 0.25f),
                    ),
                ),
            )
            .systemBarsPadding()
            .padding(24.dp),
        contentAlignment = Alignment.Center,
    ) {
        Column(
            modifier = Modifier.widthIn(max = 480.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center,
        ) {
            val remoteLogo = appSettings.splashLogoUrl?.takeIf { it.isNotBlank() } ?: appSettings.logoUrl
            if (!remoteLogo.isNullOrBlank()) {
                AsyncImage(
                    model = remoteLogo,
                    contentDescription = appSettings.appName.ifBlank { stringResource(R.string.app_name) },
                    contentScale = ContentScale.Fit,
                    modifier = Modifier
                        .size(88.dp)
                        .clip(RoundedCornerShape(20.dp)),
                )
                Spacer(Modifier.height(10.dp))
                if (appSettings.appName.isNotBlank()) {
                    Text(
                        text = appSettings.appName,
                        style = MaterialTheme.typography.headlineMedium,
                        fontWeight = FontWeight.ExtraBold,
                        color = MaterialTheme.colorScheme.onBackground,
                    )
                }
            } else {
                RihlaBrandMark(compact = false)
            }
            Spacer(modifier = Modifier.height(28.dp))

            when {
                sessionState !is SessionState.Checking && isBlockedByMaintenance -> {
                    MaintenanceBlockView(
                        appName = appStatus.appName.ifBlank { appSettings.appName },
                        message = appStatus.maintenanceMessage.ifBlank { appSettings.maintenanceMessage },
                        isArabic = isArabic,
                        onRetry = onRetry,
                    )
                }
                sessionState !is SessionState.Checking && isBlockedByForceUpdate -> {
                    ForceUpdateView(
                        versionInfo = appVersion,
                        isArabic = isArabic,
                        onUpdateClick = {
                            appVersion.updateUrl?.let(onOpenUpdateUrl)
                        },
                        onRetry = onRetry,
                    )
                }
                splashError != null && sessionState !is SessionState.Checking -> {
                    NetworkErrorState(
                        message = splashError,
                        onRetry = onRetry,
                        modifier = Modifier.fillMaxWidth(),
                    )
                    Spacer(modifier = Modifier.height(10.dp))
                    TextButton(
                        onClick = onNavigateToHome,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("splash_continue_guest_button"),
                    ) {
                        Text(if (isArabic) "المتابعة بدون اتصال بالخادم" else "Continue offline")
                    }
                }
                else -> {
                    CircularProgressIndicator(
                        modifier = Modifier.size(30.dp),
                        strokeWidth = 3.dp,
                        color = MaterialTheme.colorScheme.primary,
                    )
                    Spacer(modifier = Modifier.height(12.dp))
                    Text(
                        text = stringResource(R.string.loading),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            }
        }
    }
}
