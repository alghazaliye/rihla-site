package com.example.ui.screens

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Build
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.Security
import androidx.compose.material.icons.filled.SystemUpdate
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import coil.compose.AsyncImage
import com.example.R
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppVersionInfo
import com.example.domain.model.HomeBannerElement
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.theme.LocalRihlaSemanticColors
import kotlinx.coroutines.launch

private data class OnboardingSlide(
    val title: String,
    val body: String,
    val imageUrl: String? = null,
    val icon: ImageVector = Icons.Filled.DirectionsBus,
)

@Composable
fun OnboardingScreen(
    appSettings: AndroidAppSettings,
    homeElements: List<HomeBannerElement>,
    isArabic: Boolean,
    onFinish: () -> Unit,
) {
    val slides = buildList {
        val dynamicBanners = homeElements.filter { it.isVisible && (it.titleAr.isNotBlank() || it.titleEn.isNotBlank()) }
        if (dynamicBanners.isNotEmpty()) {
            dynamicBanners.take(3).forEachIndexed { idx, el ->
                add(
                    OnboardingSlide(
                        title = el.localizedTitle(isArabic),
                        body = el.localizedBody(isArabic).ifBlank { appSettings.introText },
                        imageUrl = el.imageUrl,
                        icon = when (idx) {
                            0 -> Icons.Filled.DirectionsBus
                            1 -> Icons.Filled.ConfirmationNumber
                            else -> Icons.Filled.Security
                        },
                    ),
                )
            }
        }
        if (isEmpty()) {
            add(
                OnboardingSlide(
                    title = if (isArabic) {
                        "مرحبًا بك في ${appSettings.appName.ifBlank { "رِحلة" }}"
                    } else {
                        "Welcome to ${appSettings.appName.ifBlank { "Rihla" }}"
                    },
                    body = appSettings.introText.ifBlank {
                        if (isArabic) {
                            "احجز رحلتك بسهولة بين المدن مع اختيار مقعدك مباشرة على مخطط الحافلة."
                        } else {
                            "Book intercity and international trips easily and pick your exact seat."
                        }
                    },
                    imageUrl = appSettings.splashImageUrl,
                    icon = Icons.Filled.DirectionsBus,
                ),
            )
            add(
                OnboardingSlide(
                    title = if (isArabic) "تذاكر إلكترونية فورية" else "Instant E-Tickets",
                    body = if (isArabic) {
                        "استعرض تذكرتك الرقمية ورمز QR في أي وقت وأضف مسافرين محفوظين لحجوزات أسرع."
                    } else {
                        "Access your digital boarding pass & QR anytime and save frequent passengers."
                    },
                    icon = Icons.Filled.ConfirmationNumber,
                ),
            )
            add(
                OnboardingSlide(
                    title = if (isArabic) "حساب آمن ومزامنة فورية" else "Secure Account & Sync",
                    body = if (isArabic) {
                        "إدارة الأجهزة الموثوقة، المنطقة الزمنية، وإشعارات الرحلات لحظة بلحظة."
                    } else {
                        "Trusted device protection, timezone sync, and live trip notifications."
                    },
                    icon = Icons.Filled.Security,
                ),
            )
        }
    }

    val pagerState = rememberPagerState(pageCount = { slides.size })
    val scope = rememberCoroutineScope()
    val semantic = LocalRihlaSemanticColors.current

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    colors = listOf(
                        MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.25f),
                        MaterialTheme.colorScheme.background,
                    ),
                ),
            )
            .systemBarsPadding()
            .padding(20.dp),
        contentAlignment = Alignment.Center,
    ) {
        Column(
            modifier = Modifier
                .widthIn(max = 540.dp)
                .fillMaxSize(),
            verticalArrangement = Arrangement.SpaceBetween,
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.End,
            ) {
                TextButton(
                    onClick = onFinish,
                    modifier = Modifier
                        .minimumInteractiveComponentSize()
                        .testTag("onboarding_skip_button"),
                ) {
                    Text(if (isArabic) "تخطي" else "Skip")
                }
            }

            HorizontalPager(
                state = pagerState,
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth(),
            ) { page ->
                val slide = slides[page]
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(horizontal = 8.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.Center,
                ) {
                    Card(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(240.dp),
                        shape = MaterialTheme.shapes.extraLarge,
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    ) {
                        Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                            if (!slide.imageUrl.isNullOrBlank()) {
                                AsyncImage(
                                    model = slide.imageUrl,
                                    contentDescription = slide.title,
                                    contentScale = ContentScale.Crop,
                                    modifier = Modifier.fillMaxSize(),
                                )
                            } else {
                                Image(
                                    painter = painterResource(id = R.drawable.img_home_hero),
                                    contentDescription = null,
                                    contentScale = ContentScale.Crop,
                                    modifier = Modifier.fillMaxSize(),
                                )
                                Box(
                                    modifier = Modifier
                                        .fillMaxSize()
                                        .background(semantic.heroScrimBottom.copy(alpha = 0.55f)),
                                )
                                Surface(
                                    modifier = Modifier.size(72.dp),
                                    shape = RoundedCornerShape(20.dp),
                                    color = MaterialTheme.colorScheme.primary.copy(alpha = 0.9f),
                                ) {
                                    Box(contentAlignment = Alignment.Center) {
                                        Icon(
                                            imageVector = slide.icon,
                                            contentDescription = null,
                                            tint = MaterialTheme.colorScheme.onPrimary,
                                            modifier = Modifier.size(36.dp),
                                        )
                                    }
                                }
                            }
                        }
                    }

                    Spacer(Modifier.height(28.dp))
                    Text(
                        text = slide.title,
                        style = MaterialTheme.typography.headlineSmall,
                        fontWeight = FontWeight.Bold,
                        color = MaterialTheme.colorScheme.onBackground,
                        textAlign = TextAlign.Center,
                    )
                    Spacer(Modifier.height(12.dp))
                    Text(
                        text = slide.body,
                        style = MaterialTheme.typography.bodyLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        textAlign = TextAlign.Center,
                    )
                }
            }

            Column(
                modifier = Modifier.fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(18.dp),
            ) {
                Row(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    repeat(slides.size) { index ->
                        val active = pagerState.currentPage == index
                        Box(
                            modifier = Modifier
                                .size(width = if (active) 24.dp else 8.dp, height = 8.dp)
                                .clip(CircleShape)
                                .background(
                                    if (active) MaterialTheme.colorScheme.primary
                                    else MaterialTheme.colorScheme.outlineVariant,
                                ),
                        )
                    }
                }

                val isLastPage = pagerState.currentPage == slides.lastIndex
                RihlaPrimaryButton(
                    text = if (isLastPage) {
                        if (isArabic) "ابدأ الآن" else "Get Started"
                    } else {
                        if (isArabic) "التالي" else "Next"
                    },
                    onClick = {
                        if (isLastPage) {
                            onFinish()
                        } else {
                            scope.launch { pagerState.animateScrollToPage(pagerState.currentPage + 1) }
                        }
                    },
                    testTag = "onboarding_next_button",
                )
            }
        }
    }
}

@Composable
fun MaintenanceBlockView(
    appName: String,
    message: String,
    isArabic: Boolean,
    onRetry: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("maintenance_block_card"),
        shape = MaterialTheme.shapes.extraLarge,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        border = BorderStroke(1.dp, semantic.warning.copy(alpha = 0.45f)),
    ) {
        Column(
            modifier = Modifier.padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Surface(
                modifier = Modifier.size(64.dp),
                shape = CircleShape,
                color = semantic.warningContainer,
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(
                        imageVector = Icons.Filled.Build,
                        contentDescription = null,
                        tint = semantic.warning,
                        modifier = Modifier.size(30.dp),
                    )
                }
            }
            Text(
                text = if (isArabic) {
                    "${appName.ifBlank { "التطبيق" }} في وضع الصيانة حاليًا"
                } else {
                    "${appName.ifBlank { "App" }} Under Maintenance"
                },
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.Bold,
                textAlign = TextAlign.Center,
            )
            Text(
                text = message.ifBlank {
                    if (isArabic) {
                        "نقوم حاليًا بأعمال صيانة وتحسينات للخدمة. يرجى المحاولة لاحقًا."
                    } else {
                        "We are performing scheduled maintenance. Please check back shortly."
                    }
                },
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = TextAlign.Center,
            )
            RihlaPrimaryButton(
                text = if (isArabic) "إعادة المحاولة" else "Retry",
                onClick = onRetry,
                testTag = "maintenance_retry_button",
            )
        }
    }
}

@Composable
fun ForceUpdateView(
    versionInfo: AppVersionInfo,
    isArabic: Boolean,
    fallbackUpdateUrl: String? = null,
    onUpdateClick: () -> Unit,
    onRetry: () -> Unit,
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("force_update_card"),
        shape = MaterialTheme.shapes.extraLarge,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.45f)),
    ) {
        Column(
            modifier = Modifier.padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Surface(
                modifier = Modifier.size(64.dp),
                shape = CircleShape,
                color = MaterialTheme.colorScheme.primaryContainer,
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(
                        imageVector = Icons.Filled.SystemUpdate,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.size(30.dp),
                    )
                }
            }
            Text(
                text = if (isArabic) "يتطلب تحديث التطبيق للمتابعة" else "App Update Required",
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.Bold,
                textAlign = TextAlign.Center,
            )
            if (versionInfo.latestVersion.isNotBlank()) {
                Text(
                    text = if (isArabic) {
                        "الإصدار الأحدث: ${versionInfo.latestVersion}"
                    } else {
                        "Latest version: ${versionInfo.latestVersion}"
                    },
                    style = MaterialTheme.typography.labelLarge,
                    color = MaterialTheme.colorScheme.primary,
                )
            }
            Text(
                text = versionInfo.updateMessage.ifBlank {
                    if (isArabic) {
                        "يرجى تحديث تطبيق رِحلة إلى أحدث إصدار لضمان استمرار الخدمة."
                    } else {
                        "Please update Rihla to the latest version to continue."
                    }
                },
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = TextAlign.Center,
            )
            val resolvedUpdateUrl = versionInfo.updateUrl?.takeIf { it.isNotBlank() } ?: fallbackUpdateUrl?.takeIf { it.isNotBlank() }
            if (resolvedUpdateUrl != null) {
                RihlaPrimaryButton(
                    text = if (isArabic) "تحديث الآن" else "Update Now",
                    onClick = onUpdateClick,
                    testTag = "force_update_button",
                )
            }
            OutlinedButton(
                onClick = onRetry,
                modifier = Modifier
                    .fillMaxWidth()
                    .minimumInteractiveComponentSize()
                    .testTag("force_update_retry_button"),
            ) {
                Text(if (isArabic) "تحقق مرة أخرى" else "Check Again")
            }
        }
    }
}

@Composable
fun OptionalUpdateDialog(
    versionInfo: AppVersionInfo,
    isArabic: Boolean,
    fallbackUpdateUrl: String? = null,
    onUpdateClick: () -> Unit,
    onDismiss: () -> Unit,
) {
    AlertDialog(
        onDismissRequest = onDismiss,
        icon = { Icon(Icons.Filled.SystemUpdate, contentDescription = null) },
        title = {
            Text(if (isArabic) "تحديث جديد متاح" else "New Update Available")
        },
        text = {
            Text(
                text = versionInfo.updateMessage.ifBlank {
                    if (isArabic) {
                        "يتوفر إصدار جديد (${versionInfo.latestVersion}) بتحسينات مهمة في الأداء والأمان."
                    } else {
                        "A new version (${versionInfo.latestVersion}) is available with improvements."
                    }
                },
            )
        },
        confirmButton = {
            val resolvedUpdateUrl = versionInfo.updateUrl?.takeIf { it.isNotBlank() } ?: fallbackUpdateUrl?.takeIf { it.isNotBlank() }
            if (resolvedUpdateUrl != null) {
                TextButton(
                    onClick = onUpdateClick,
                    modifier = Modifier.testTag("optional_update_confirm_button"),
                ) {
                    Text(if (isArabic) "تحديث" else "Update")
                }
            }
        },
        dismissButton = {
            TextButton(
                onClick = onDismiss,
                modifier = Modifier.testTag("optional_update_dismiss_button"),
            ) {
                Text(if (isArabic) "لاحقًا" else "Later")
            }
        },
    )
}
