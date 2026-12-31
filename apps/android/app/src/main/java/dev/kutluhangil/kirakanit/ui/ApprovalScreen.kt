package dev.kutluhangil.kirakanit.ui

import android.content.Intent
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AccountCircle
import androidx.compose.material.icons.rounded.AddLink
import androidx.compose.material.icons.rounded.Description
import androidx.compose.material.icons.rounded.Key
import androidx.compose.material.icons.rounded.Link
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Share
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.HomeModel
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.integrity.IntegrityEngine
import dev.kutluhangil.kirakanit.core.integrity.PartyRole
import dev.kutluhangil.kirakanit.core.integrity.ReportKind
import dev.kutluhangil.kirakanit.data.ApprovalRecord
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.OutdatedApprovalException
import dev.kutluhangil.kirakanit.data.PartyMember
import dev.kutluhangil.kirakanit.data.ReportRepository
import dev.kutluhangil.kirakanit.data.UiText
import dev.kutluhangil.kirakanit.data.UserFacingException
import kotlinx.coroutines.launch

@Composable
fun ApprovalScreen(state: AppState, isWide: Boolean) {
    val report = state.report
    Box(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
        if (report == null) {
            EmptyHome(R.string.empty_report_title, R.string.empty_approval_message) { state.open(Screen.NewReport) }
            return@Box
        }
        val haptics = LocalHapticFeedback.current
        var wasLocked by remember(report.id) { mutableStateOf(report.isLocked) }
        // The roof closes once the approval page is out of the way.
        val isLocked = if (state.stack.isEmpty()) report.isLocked else wasLocked
        LaunchedEffect(isLocked) {
            if (isLocked && !wasLocked) haptics.performHapticFeedback(HapticFeedbackType.Confirm)
            wasLocked = isLocked
        }
        Column(Modifier.padding(ScreenPadding), verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)) {
            ScreenHeading(
                stringResource(if (isLocked) R.string.approval_title_locked else R.string.approval_title_open),
                subtitle = stringResource(if (isLocked) R.string.approval_subtitle_locked else R.string.approval_subtitle_open)
            )
            if (isWide) {
                Row(horizontalArrangement = Arrangement.spacedBy(28.dp)) {
                    RoofModel(report, isLocked, 480.dp, Modifier.weight(1f))
                    Box(Modifier.widthIn(max = 420.dp)) { Cards(state, report) }
                }
            } else {
                RoofModel(report, isLocked, 320.dp)
                Cards(state, report)
            }
        }
    }
}

@Composable
private fun RoofModel(report: InspectionReport, isLocked: Boolean, height: Dp, modifier: Modifier = Modifier) {
    var turn by rememberSaveable { mutableFloatStateOf(-38f) }
    key(report.id) {
        LimitedFontScale {
            HomeModel(
                modelRooms(report.rooms), turn, { turn = it }, stringResource(R.string.model_label),
                modifier.fillMaxWidth().height(height), showsRoof = true, roofClosed = isLocked
            )
        }
    }
}

@Composable
private fun Cards(state: AppState, report: InspectionReport) {
    Column(verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)) {
        Column(Modifier.fillMaxWidth().clip(CardShape).background(KK.colors.surface)) {
            if (report.parties.isEmpty()) {
                PartyRow(stringResource(R.string.party_other), report.approvals.lastOrNull(), report.isLocked)
            }
            report.parties.forEach { party ->
                PartyRow(
                    stringResource(R.string.party_row, stringResource(party.role.label), party.name),
                    decisionOf(party, report), report.isLocked
                )
            }
            FormBlock {
                if (report.isLocked) {
                    MaketButton(stringResource(R.string.action_new_version, report.version + 1), {
                        state.container.repository.createNewVersion(report.id)?.let(state::select)
                    }, tone = ButtonTone.INK)
                } else {
                    MaketButton(stringResource(R.string.action_face_to_face), { state.open(Screen.FaceToFace) })
                    MaketButton(stringResource(R.string.action_send_link), { state.open(Screen.Share) }, tone = ButtonTone.QUIET, icon = Icons.Rounded.Link)
                }
            }
        }
        MaketCard {
            Text(stringResource(R.string.pdf_title), style = KK.type.section)
            Muted(stringResource(R.string.pdf_subtitle), style = KK.type.callout)
            MaketButton(
                stringResource(R.string.action_pdf), { state.open(if (state.canExport(report)) Screen.Pdf else Screen.Paywall) },
                tone = ButtonTone.INK, icon = Icons.Rounded.Description
            )
            if (report.kind == ReportKind.MOVE_OUT) {
                MaketButton(stringResource(R.string.handover_title), { state.open(Screen.Handover) }, tone = ButtonTone.QUIET, icon = Icons.Rounded.Key)
            }
        }
        if (report.approvals.isNotEmpty()) History(report)
        MaketCard(spacing = 6.dp) {
            Text(stringResource(R.string.fingerprint_title), style = KK.type.headline)
            SelectionContainer { Text(report.manifestSha256.ifEmpty { report.computeManifestSha256() }, style = KK.type.hash) }
            Muted(stringResource(R.string.integrity_footer_note))
            Muted(stringResource(R.string.legal_boundary))
        }
    }
}

/**
 * The latest decision of one party. Face-to-face decisions carry the name, decisions made through the link carry only
 * the verified e-mail, which belongs to the other side when no party was entered with it.
 */
internal fun decisionOf(party: PartyMember, report: InspectionReport): ApprovalRecord? {
    fun same(a: String, b: String) = a.isNotBlank() && IntegrityEngine.turkishLowercased(a.trim()) == IntegrityEngine.turkishLowercased(b.trim())
    fun belongs(it: ApprovalRecord, to: PartyMember) = same(it.partyName, to.name) || same(it.verifiedEmail, to.contactHint)
    report.approvals.lastOrNull { belongs(it, party) }?.let { return it }
    val counterparty = report.parties.firstOrNull { it.role != PartyRole.TENANT } ?: return null
    if (party.id != counterparty.id) return null
    return report.approvals.lastOrNull { it.ipPrefix != ReportRepository.LOCAL_IP && report.parties.none { p -> belongs(it, p) } }
}

@Composable
private fun PartyRow(title: String, decision: ApprovalRecord?, isLocked: Boolean) {
    val (text, isDone) = when {
        decision?.decision == "approved" -> R.string.status_approved to true
        decision != null -> R.string.status_disputed to false
        isLocked -> R.string.status_prepared to true
        else -> R.string.status_sent to false
    }
    FormRow {
        Text(title, Modifier.weight(1f), style = KK.type.headline)
        Text(stringResource(text), color = if (isDone) KK.colors.ink else KK.colors.pendingText, style = KK.type.caption)
    }
}

@Composable
private fun History(report: InspectionReport) = MaketCard {
    Text(stringResource(R.string.history_title), style = KK.type.section)
    report.approvals.forEach { item ->
        Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
            val decision = stringResource(if (item.decision == "approved") R.string.status_approved else R.string.status_disputed)
            Text(stringResource(R.string.history_row, item.partyName, decision), style = KK.type.headline)
            Muted(item.decidedAtIsoUtc.asLongDateTime())
            Muted(
                if (item.ipPrefix == ReportRepository.LOCAL_IP) stringResource(R.string.history_local)
                else stringResource(R.string.history_remote, item.verifiedEmail, item.ipPrefix)
            )
            item.note?.let { Text(it, color = KK.colors.pendingText, style = KK.type.callout) }
        }
    }
}

/** Both people are in the room: each reads the report and approves under their own name. */
@Composable
fun FaceToFaceScreen(state: AppState, report: InspectionReport) {
    fun nameOf(role: PartyRole) = report.parties.firstOrNull { it.role == role }?.name.orEmpty()
    var tenant by rememberSaveable { mutableStateOf(nameOf(PartyRole.TENANT)) }
    var landlord by rememberSaveable { mutableStateOf(nameOf(PartyRole.LANDLORD)) }
    var tenantApproves by rememberSaveable { mutableStateOf(false) }
    var landlordApproves by rememberSaveable { mutableStateOf(false) }
    var objector by rememberSaveable { mutableStateOf(PartyRole.LANDLORD) }
    var objection by rememberSaveable { mutableStateOf("") }
    val objectorName = if (objector == PartyRole.TENANT) tenant else landlord
    val repository = state.container.repository
    val words = KeyboardOptions(capitalization = KeyboardCapitalization.Words)

    Page(stringResource(R.string.face_to_face_title), state::back, R.string.action_cancel) {
        FormSection(stringResource(R.string.role_tenant)) {
            FormField(stringResource(R.string.field_party_name), tenant, { tenant = it }, keyboard = words)
            FormToggle(stringResource(R.string.face_to_face_confirm), tenantApproves) { tenantApproves = it }
        }
        FormSection(stringResource(R.string.role_landlord), stringResource(R.string.face_to_face_footer)) {
            FormField(stringResource(R.string.field_party_name), landlord, { landlord = it }, keyboard = words)
            FormToggle(stringResource(R.string.face_to_face_confirm), landlordApproves) { landlordApproves = it }
        }
        MaketButton(
            stringResource(R.string.action_approve_lock),
            {
                repository.recordJointApproval(report.id, listOf(tenant, landlord))
                state.back()
            },
            enabled = tenantApproves && landlordApproves && tenant.isNotBlank() && landlord.isNotBlank()
        )
        FormSection(stringResource(R.string.objection_title), stringResource(R.string.objection_footer)) {
            FormPicker(
                stringResource(R.string.objection_who), objector, listOf(PartyRole.TENANT, PartyRole.LANDLORD), { stringResource(it.label) }
            ) { objector = it }
            FormField(stringResource(R.string.objection_placeholder), objection, { objection = it }, minLines = 3)
        }
        MaketButton(
            stringResource(R.string.action_object),
            {
                repository.recordApproval(report.id, objectorName, "disputed", objection, ReportRepository.FACE_TO_FACE, "local-device")
                state.back()
            },
            tone = ButtonTone.DANGER,
            enabled = objectorName.isNotBlank() && objection.trim().length >= 3
        )
    }
}

private val emailShape = Regex("^[^\\s@]+@[^\\s@]+\\.[^\\s@]{2,}$")
fun isEmail(text: String) = emailShape.matches(text.trim())

/** Says what went wrong in the person's language; technical text never reaches the screen. */
fun Throwable.asUiText(): UiText = (this as? UserFacingException)?.reason ?: UiText(R.string.error_server, 0)

@Composable
fun ShareLinkScreen(state: AppState, report: InspectionReport) {
    val context = LocalContext.current
    val container = state.container
    val scope = rememberCoroutineScope()
    var party by remember { mutableStateOf(report.parties.firstOrNull { it.role != PartyRole.TENANT } ?: report.parties.firstOrNull()) }
    var recipient by rememberSaveable { mutableStateOf(party?.contactHint?.takeIf(::isEmail).orEmpty()) }
    var shareUrl by rememberSaveable { mutableStateOf<String?>(null) }
    var message by remember { mutableStateOf<UiText?>(null) }
    var isWorking by remember { mutableStateOf(false) }
    var isOutdated by remember { mutableStateOf(false) }
    val isSignedIn = remember(state.stack.size) { container.server.currentSession() != null }
    val shareText = stringResource(
        R.string.share_message, stringResource(report.kind.label), report.propertyLabel,
        report.manifestSha256.ifEmpty { report.computeManifestSha256() }.take(12), shareUrl.orEmpty()
    )

    fun send(text: String) {
        val intent = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        context.startActivity(Intent.createChooser(intent, null))
    }

    fun work(block: suspend () -> Unit) {
        isWorking = true
        isOutdated = false
        message = null
        scope.launch {
            block()
            isWorking = false
        }
    }

    Page(stringResource(R.string.share_link_title), state::back) {
        when {
            report.isDemo -> FormSection(stringResource(R.string.share_link_title), stringResource(R.string.share_demo_footer)) {
                FormLink(stringResource(R.string.action_share_demo), Icons.Rounded.Share) { send("${container.server.baseUrl}/onay/demo") }
            }
            !isSignedIn -> FormSection(stringResource(R.string.share_sign_in_title), stringResource(R.string.share_sign_in_footer)) {
                FormLink(stringResource(R.string.action_sign_in), Icons.Rounded.AccountCircle) { state.open(Screen.Settings) }
            }
            else -> {
                FormSection(stringResource(R.string.share_recipient_title), stringResource(R.string.share_link_footer)) {
                    party?.takeIf { report.parties.size > 1 }?.let { selected ->
                        FormPicker(
                            stringResource(R.string.field_recipient_party), selected, report.parties,
                            { it.name.ifBlank { stringResource(it.role.label) } }
                        ) {
                            party = it
                            recipient = it.contactHint.takeIf(::isEmail).orEmpty()
                        }
                    }
                    FormField(
                        stringResource(R.string.field_recipient_email), recipient, { recipient = it },
                        keyboard = KeyboardOptions(keyboardType = KeyboardType.Email, autoCorrectEnabled = false)
                    )
                    FormBlock {
                        MaketButton(
                            stringResource(if (isWorking) R.string.share_working else R.string.action_create_link),
                            {
                                if (!state.canExport(report)) {
                                    state.open(Screen.Paywall)
                                } else {
                                    work {
                                        container.server
                                            .syncAndCreateShareLink(report, container.repository, container.uploads, container.mediaDir, recipient, party?.id)
                                            .onSuccess {
                                                shareUrl = it
                                                message = UiText(R.string.share_link_ready)
                                            }
                                            .onFailure { message = it.asUiText() }
                                    }
                                }
                            },
                            icon = Icons.Rounded.AddLink,
                            enabled = !isWorking && (recipient.isBlank() || isEmail(recipient)),
                            isWorking = isWorking
                        )
                        shareUrl?.let { url ->
                            MaketButton(stringResource(R.string.action_share_link), { send(shareText) }, tone = ButtonTone.INK, icon = Icons.Rounded.Share)
                            SelectionContainer { Text(url, style = KK.type.hash) }
                        }
                    }
                }
                FormSection(stringResource(R.string.share_status_title)) {
                    FormLink(stringResource(R.string.action_refresh_status), Icons.Rounded.Refresh, enabled = !isWorking) {
                        work {
                            container.server.refreshReportStatus(report.id, container.repository)
                                .onSuccess { message = UiText(R.string.share_status_now, UiText(it.status.label)) }
                                .onFailure {
                                    message = it.asUiText()
                                    isOutdated = it is OutdatedApprovalException
                                }
                        }
                    }
                }
            }
        }
        message?.let {
            MaketCard {
                Text(it.text(context), style = KK.type.callout)
                if (isOutdated) {
                    MaketButton(stringResource(R.string.action_new_version, report.version + 1), {
                        container.repository.createNewVersion(report.id)?.let(state::select)
                        state.back()
                    }, tone = ButtonTone.INK)
                }
            }
        }
    }
}
