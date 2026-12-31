package dev.kutluhangil.kirakanit.ui

import androidx.activity.compose.LocalActivity
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.Verified
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.DEFAULT_MODEL_TURN
import dev.kutluhangil.kirakanit.core.designsystem.HomeModel
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.data.InspectionReport

@Composable
private fun ShowcaseModel(height: Dp) {
    var turn by remember { mutableFloatStateOf(DEFAULT_MODEL_TURN) }
    val rooms = remember { InspectionReport.showcaseRooms() }
    HomeModel(modelRooms(rooms), turn, { turn = it }, stringResource(R.string.model_label), Modifier.fillMaxWidth().height(height))
}

@Composable
fun OnboardingScreen(state: AppState) {
    Column(
        Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.safeDrawing),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Box(Modifier.weight(1f).verticalScroll(rememberScrollState())) {
            Column(Modifier.widthIn(max = 560.dp).padding(KiraKanitSpacing.xl), verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)) {
                Text(stringResource(R.string.app_name), color = KK.colors.onBgMuted, style = KK.type.headline)
                Text(stringResource(R.string.onboarding_headline), Modifier.semantics { heading() }, style = KK.type.hero)
                ShowcaseModel(264.dp)
                Text(stringResource(R.string.onboarding_body), style = KK.type.body)
                Muted(stringResource(R.string.legal_boundary), onGround = true)
            }
        }
        Column(Modifier.widthIn(max = 560.dp).padding(ScreenPadding), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            MaketButton(stringResource(R.string.onboarding_start), { state.open(Screen.NewReport) })
            MaketButton(stringResource(R.string.onboarding_demo), { state.container.repository.loadDemo() }, tone = ButtonTone.QUIET)
        }
    }
}

@Composable
fun PaywallScreen(state: AppState) {
    val context = LocalContext.current
    val activity = LocalActivity.current
    val billing = state.container.billing
    val entitlement by billing.entitlement.collectAsState()
    val product by billing.product.collectAsState()
    val isLoading by billing.isLoading.collectAsState()
    val message by billing.message.collectAsState()
    LaunchedEffect(Unit) { billing.refresh() }

    Page(stringResource(R.string.action_see_pack), state::back, maxWidth = 560.dp) {
        ShowcaseModel(220.dp)
        ScreenHeading(stringResource(R.string.paywall_title), subtitle = stringResource(R.string.paywall_subtitle))
        MaketCard {
            listOf(R.string.paywall_rooms, R.string.paywall_pdf, R.string.paywall_approval, R.string.paywall_compare).forEach { line ->
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Rounded.Check, null, tint = KK.colors.action)
                    Text(stringResource(line), style = KK.type.headline)
                }
            }
        }
        val price = product?.oneTimePurchaseOfferDetailsList?.firstOrNull()?.formattedPrice
        when {
            entitlement.unlockedReportPack -> MaketCard {
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Rounded.Verified, null, tint = KK.colors.action)
                    Text(stringResource(R.string.paywall_active), style = KK.type.headline)
                }
            }
            price != null -> MaketButton(stringResource(R.string.action_buy, price), { activity?.let(billing::buy) })
            else -> {
                if (!isLoading) Muted(stringResource(R.string.purchase_unavailable), style = KK.type.callout, onGround = true)
                MaketButton(stringResource(R.string.action_retry_products), billing::refresh, enabled = !isLoading, isWorking = isLoading)
            }
        }
        message?.let { Muted(it.text(context), style = KK.type.callout, onGround = true) }
        MaketButton(stringResource(R.string.action_restore), billing::restore, tone = ButtonTone.QUIET)
        Row(horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.lg)) {
            TextLink(stringResource(R.string.link_privacy)) { context.openLink("${state.container.server.baseUrl}/gizlilik") }
            TextLink(stringResource(R.string.link_terms)) { context.openLink("${state.container.server.baseUrl}/kosullar") }
        }
    }
}

@Composable
private fun TextLink(text: String, onClick: () -> Unit) = Text(
    text,
    Modifier.clickable(onClick = onClick).heightIn(min = 48.dp).wrapContentHeight(),
    style = KK.type.caption, textDecoration = TextDecoration.Underline
)
