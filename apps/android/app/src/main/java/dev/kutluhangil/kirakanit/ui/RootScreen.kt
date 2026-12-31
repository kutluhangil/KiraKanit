package dev.kutluhangil.kirakanit.ui

import androidx.activity.compose.BackHandler
import androidx.annotation.StringRes
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.snap
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.CompareArrows
import androidx.compose.material.icons.rounded.GridView
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.ViewInAr
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitRadius
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.data.AppContainer
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.StoreProblem
import java.util.concurrent.TimeUnit

val AppTab.title: Int
    @StringRes get() = when (this) {
        AppTab.REPORT -> R.string.tab_report
        AppTab.ROOMS -> R.string.tab_rooms
        AppTab.COMPARE -> R.string.tab_compare
        AppTab.APPROVAL -> R.string.tab_approval
        AppTab.SETTINGS -> R.string.tab_settings
    }

private val AppTab.icon: ImageVector
    get() = when (this) {
        AppTab.REPORT -> Icons.Rounded.ViewInAr
        AppTab.ROOMS -> Icons.Rounded.GridView
        AppTab.COMPARE -> Icons.AutoMirrored.Rounded.CompareArrows
        AppTab.APPROVAL -> Icons.Rounded.Home
        AppTab.SETTINGS -> Icons.Rounded.Settings
    }

@Composable
fun RootScreen(container: AppContainer) {
    val state = rememberAppState(container)
    var isOnboarded by rememberSaveable { mutableStateOf(container.settings.hasCompletedOnboarding) }
    val hasReports = state.reports.isNotEmpty()
    LaunchedEffect(hasReports) {
        if (hasReports && !isOnboarded) {
            container.settings.hasCompletedOnboarding = true
            isOnboarded = true
        }
    }

    BoxWithConstraints(Modifier.fillMaxSize().background(KK.colors.bg)) {
        val isWide = maxWidth >= 840.dp
        val isCovered = state.stack.isNotEmpty()
        Box(Modifier.fillMaxSize().then(if (isCovered) Modifier.clearAndSetSemantics {} else Modifier)) {
            when {
                !isOnboarded -> OnboardingScreen(state)
                isWide -> WideLayout(state)
                else -> PhoneLayout(state)
            }
        }
        Pages(state)
    }

    BackHandler(state.stack.isEmpty() && state.tab != AppTab.REPORT) { state.tab = AppTab.REPORT }
    BackHandler(state.stack.isNotEmpty()) { state.back() }
    StoreProblemDialog(container)
    RetentionDialog(container)
}

@Composable
private fun Pages(state: AppState) {
    val holder = rememberSaveableStateHolder()
    val isStill = KK.reducedMotion
    AnimatedContent(
        targetState = state.stack.lastOrNull(),
        transitionSpec = {
            if (isStill) {
                fadeIn(snap()) togetherWith fadeOut(snap())
            } else {
                (fadeIn() + slideInVertically { it / 12 }) togetherWith (fadeOut() + slideOutVertically { it / 12 })
            }
        },
        label = "page"
    ) { screen ->
        if (screen == null) return@AnimatedContent
        holder.SaveableStateProvider(screen.toString()) {
            Box(Modifier.fillMaxSize().background(KK.colors.bg).pointerInput(Unit) {}) { PageContent(state, screen) }
        }
    }
}

@Composable
private fun PageContent(state: AppState, screen: Screen) {
    when (screen) {
        Screen.NewReport -> PropertyFormScreen(state)
        Screen.Settings -> SettingsPage(state)
        Screen.Paywall -> PaywallScreen(state)
        else -> {
            val report = state.report ?: return
            when (screen) {
                Screen.Handover -> HandoverScreen(state, report)
                Screen.Meters -> DamagesAndMetersScreen(state, report)
                Screen.FaceToFace -> FaceToFaceScreen(state, report)
                Screen.Share -> ShareLinkScreen(state, report)
                Screen.Pdf -> PdfScreen(state, report)
                is Screen.Detail -> state.room(screen.roomId)?.let { RoomDetailScreen(state, report, it) }
                is Screen.Capture -> state.room(screen.roomId)?.let { CaptureScreen(state, report, it) }
                is Screen.Annotate -> {
                    val room = state.room(screen.roomId)
                    val media = room?.media?.firstOrNull { it.id == screen.mediaId }
                    if (room != null && media != null) DamageAnnotationScreen(state, report, room, media)
                }
                else -> Unit
            }
        }
    }
}

@Composable
private fun TabContent(state: AppState, isWide: Boolean) {
    val holder = rememberSaveableStateHolder()
    val tab = if (state.tab == AppTab.SETTINGS && !isWide) AppTab.REPORT else state.tab
    holder.SaveableStateProvider(tab.name) {
        when (tab) {
            AppTab.REPORT -> OverviewScreen(state, isWide)
            AppTab.ROOMS -> RoomsScreen(state)
            AppTab.COMPARE -> ComparisonScreen(state, isWide)
            AppTab.APPROVAL -> ApprovalScreen(state, isWide)
            AppTab.SETTINGS -> SettingsTab(state)
        }
    }
}

@Composable
private fun PhoneLayout(state: AppState) {
    val density = LocalDensity.current
    var barHeight by remember { mutableIntStateOf(0) }
    Box(Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))) {
        CompositionLocalProvider(LocalBarHeight provides with(density) { barHeight.toDp() }) { TabContent(state, isWide = false) }
        Box(
            Modifier
                .align(Alignment.BottomCenter)
                .onSizeChanged { barHeight = it.height }
                .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom))
        ) { LimitedFontScale { MaketTabBar(state) } }
    }
}

/** Four tabs; the ink block slides under the chosen one. */
@Composable
private fun MaketTabBar(state: AppState) {
    val tabs = AppTab.entries - AppTab.SETTINGS
    val selected = tabs.indexOf(state.tab).coerceAtLeast(0)
    val haptics = LocalHapticFeedback.current
    val shape = RoundedCornerShape(KiraKanitRadius.bar)
    Box(
        Modifier
            .fillMaxWidth()
            .padding(horizontal = KiraKanitSpacing.md, vertical = KiraKanitSpacing.xs),
        contentAlignment = Alignment.Center
    ) {
        BoxWithConstraints(
            Modifier.widthIn(max = 560.dp).shadow(12.dp, shape).background(KK.colors.surface, shape)
                .border(1.dp, KK.colors.divider, shape).padding(5.dp)
        ) {
            val slot = maxWidth / tabs.size
            val x by animateDpAsState(slot * selected, KK.spring(), label = "tab")
            Box(
                Modifier.matchParentSize().offset { IntOffset(x.roundToPx(), 0) }.padding(end = slot * (tabs.size - 1))
                    .background(KK.colors.primary, ControlShape)
            )
            Row(Modifier.selectableGroup()) {
                tabs.forEachIndexed { index, tab ->
                    val isSelected = index == selected
                    val color by animateColorAsState(if (isSelected) KK.colors.onPrimary else KK.colors.muted, KK.spring(), label = "tint")
                    Column(
                        Modifier
                            .weight(1f)
                            .clip(ControlShape)
                            .selectable(isSelected, role = Role.Tab) {
                                if (!isSelected) haptics.performHapticFeedback(HapticFeedbackType.SegmentTick)
                                state.tab = tab
                            }
                            .heightIn(min = 56.dp)
                            .padding(vertical = 6.dp),
                        verticalArrangement = Arrangement.spacedBy(2.dp, Alignment.CenterVertically),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Icon(tab.icon, null, Modifier.size(22.dp), tint = color)
                        Text(stringResource(tab.title), color = color, style = KK.type.micro, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                }
            }
        }
    }
}

@Composable
private fun WideLayout(state: AppState) {
    Row(Modifier.fillMaxSize()) {
        Column(
            Modifier
                .fillMaxHeight()
                .background(KK.colors.surface)
                .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Vertical + WindowInsetsSides.Start))
                .width(232.dp)
                .verticalScroll(rememberScrollState())
                .padding(KiraKanitSpacing.md)
                .selectableGroup(),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            Text(stringResource(R.string.app_name), Modifier.padding(12.dp), style = KK.type.title)
            AppTab.entries.forEach { tab ->
                val isSelected = tab == state.tab
                val content = if (isSelected) KK.colors.onPrimary else KK.colors.ink
                Row(
                    Modifier
                        .fillMaxWidth()
                        .clip(ControlShape)
                        .background(if (isSelected) KK.colors.primary else KK.colors.surface)
                        .selectable(isSelected, role = Role.Tab) { state.tab = tab }
                        .heightIn(min = 52.dp)
                        .padding(horizontal = 14.dp),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(tab.icon, null, tint = content)
                    Text(stringResource(tab.title), color = content, style = KK.type.headline)
                }
            }
        }
        Box(
            Modifier.weight(1f).windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Vertical + WindowInsetsSides.End))
        ) { TabContent(state, isWide = true) }
    }
}

@Composable
private fun StoreProblemDialog(container: AppContainer) {
    val problem by container.repository.problem.collectAsState()
    val message = when (val it = problem ?: return) {
        is StoreProblem.Recovered -> stringResource(R.string.error_store_recovered, it.backupName)
        StoreProblem.NotSaved -> stringResource(R.string.error_store_not_saved)
    }
    MaketDialog(
        stringResource(R.string.alert_storage_title), message, stringResource(R.string.action_ok),
        onConfirm = container.repository::dismissProblem,
        onDismiss = container.repository::dismissProblem
    )
}

/** Asks before removing a report whose keeping time is over; "keep" asks again after half a year. */
@Composable
private fun RetentionDialog(container: AppContainer) {
    val settings = container.settings
    var expired by remember { mutableStateOf<InspectionReport?>(null) }
    LaunchedEffect(Unit) {
        if (System.currentTimeMillis() >= settings.retentionAskAfterMillis) {
            expired = container.repository.reportsPastRetention(settings.retentionYears).firstOrNull()
        }
    }
    val report = expired ?: return
    MaketDialog(
        title = stringResource(R.string.retention_ask_title),
        message = stringResource(R.string.retention_ask_message, report.propertyLabel, settings.retentionYears),
        confirmLabel = stringResource(R.string.action_delete),
        dismissLabel = stringResource(R.string.retention_keep),
        isDanger = true,
        onConfirm = {
            container.uploads.removeJobsForReport(report.id)
            report.basedOnReportId?.let(container.uploads::removeJobsForReport)
            container.repository.deleteReportPair(report.id)
            expired = null
        },
        onDismiss = {
            settings.retentionAskAfterMillis = System.currentTimeMillis() + TimeUnit.DAYS.toMillis(180)
            expired = null
        }
    )
}
