package dev.kutluhangil.kirakanit.ui

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.FolderZip
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.ShoppingBag
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.data.KiraKanitServerClient
import dev.kutluhangil.kirakanit.data.UiText
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File

private const val SUPPORT = "destek@kutluhangil.dev"

fun Context.openLink(url: String) {
    // A device without a browser or mail app simply stays where it is.
    runCatching { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))) }
}

fun Context.shareFile(file: File, mimeType: String) {
    val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
    val intent = Intent(Intent.ACTION_SEND).setType(mimeType).putExtra(Intent.EXTRA_STREAM, uri).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    intent.clipData = android.content.ClipData.newRawUri(file.name, uri)
    startActivity(Intent.createChooser(intent, null))
}

@Composable
fun SettingsPage(state: AppState) = Page(stringResource(R.string.tab_settings), state::back) { SettingsContent(state) }

@Composable
fun SettingsTab(state: AppState) {
    Box(Modifier.fillMaxSize().imePadding().verticalScroll(rememberScrollState()), contentAlignment = Alignment.TopCenter) {
        Column(Modifier.widthIn(max = 640.dp).padding(ScreenPadding), verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.lg)) {
            ScreenHeading(stringResource(R.string.tab_settings))
            SettingsContent(state)
        }
    }
}

private enum class Ask { SIGN_OUT, DELETE }

@Composable
private fun SettingsContent(state: AppState) {
    val context = LocalContext.current
    val container = state.container
    val scope = rememberCoroutineScope()
    var session by remember { mutableStateOf(container.server.currentSession()) }
    var ask by rememberSaveable { mutableStateOf<Ask?>(null) }
    var message by remember { mutableStateOf<UiText?>(null) }
    var isBusy by remember { mutableStateOf(false) }

    fun work(block: suspend () -> Unit) {
        isBusy = true
        message = null
        scope.launch {
            block()
            session = container.server.currentSession()
            isBusy = false
        }
    }

    FormSection(stringResource(R.string.settings_account), if (session == null) stringResource(R.string.settings_account_footer) else null) {
        val account = session
        if (account != null) {
            val pending by container.uploads.pending.collectAsState()
            var wifiOnly by remember { mutableStateOf(container.settings.wifiOnly) }
            FormValue(stringResource(R.string.account_signed_in), account.email)
            FormValue(stringResource(R.string.account_pending), pending.toString())
            FormToggle(stringResource(R.string.account_wifi_only), wifiOnly) {
                wifiOnly = it
                container.setWifiOnly(it)
            }
            FormLink(stringResource(R.string.action_sign_out), isDanger = true, enabled = !isBusy) { ask = Ask.SIGN_OUT }
        } else {
            SignIn(container.server, isBusy, ::work, { message = it }) { container.scheduleUploads() }
        }
        message?.let { FormRow { Muted(it.text(context), style = KK.type.callout) } }
    }
    PurchaseSection(state)
    DataSection(state, isSignedIn = session != null) { ask = Ask.DELETE }
    FormSection(stringResource(R.string.settings_about), stringResource(R.string.legal_boundary)) {
        FormLink(stringResource(R.string.link_privacy)) { context.openLink("${container.server.baseUrl}/gizlilik") }
        FormLink(stringResource(R.string.link_terms)) { context.openLink("${container.server.baseUrl}/kosullar") }
        FormLink(stringResource(R.string.link_support)) { context.openLink("mailto:$SUPPORT") }
        FormValue(
            stringResource(R.string.settings_version),
            remember { context.packageManager.getPackageInfo(context.packageName, 0).versionName.orEmpty() }
        )
    }

    when (ask) {
        Ask.SIGN_OUT -> DeleteDialog(R.string.sign_out_title, R.string.sign_out_message, R.string.action_sign_out, { ask = null }) {
            work {
                container.server.signOutRemote()
                container.clearDevice()
                message = UiText(R.string.auth_signed_out)
            }
        }
        Ask.DELETE -> {
            val isSignedIn = session != null
            DeleteDialog(
                if (isSignedIn) R.string.delete_account_title else R.string.delete_local_title,
                if (isSignedIn) R.string.delete_account_message else R.string.delete_local_message,
                onDismiss = { ask = null }
            ) {
                work {
                    // Local reports go only after the server copy is really gone.
                    container.server.deleteCloudAccount()
                        .onSuccess {
                            container.clearDevice()
                            if (isSignedIn) message = UiText(R.string.auth_account_deleted)
                        }
                        .onFailure { message = UiText(R.string.error_account_delete, it.asUiText().text(context)) }
                }
            }
        }
        null -> Unit
    }
}

@Composable
private fun SignIn(
    server: KiraKanitServerClient,
    isBusy: Boolean,
    work: (suspend () -> Unit) -> Unit,
    say: (UiText) -> Unit,
    onSignedIn: () -> Unit
) {
    var email by rememberSaveable { mutableStateOf("") }
    var code by rememberSaveable { mutableStateOf("") }
    var isRequested by rememberSaveable { mutableStateOf(false) }

    fun requestCode() = work {
        server.sendEmailOtp(email)
            .onSuccess {
                isRequested = true
                say(UiText(R.string.auth_code_sent))
            }
            .onFailure { say(it.asUiText()) }
    }

    FormField(
        stringResource(R.string.field_email), email, { email = it }, enabled = !isRequested,
        keyboard = KeyboardOptions(keyboardType = KeyboardType.Email, autoCorrectEnabled = false)
    )
    if (!isRequested) {
        FormBlock {
            MaketButton(stringResource(R.string.action_send_code), ::requestCode, tone = ButtonTone.INK, enabled = !isBusy && isEmail(email), isWorking = isBusy)
        }
        return
    }
    FormField(
        stringResource(R.string.field_code), code, { code = it.filter(Char::isDigit).take(6) },
        keyboard = KeyboardOptions(keyboardType = KeyboardType.NumberPassword)
    )
    FormBlock {
        MaketButton(stringResource(R.string.action_verify_code), {
            work {
                server.verifyEmailOtp(email, code)
                    .onSuccess {
                        say(UiText(R.string.auth_signed_in, it.email))
                        onSignedIn()
                    }
                    .onFailure { say(it.asUiText()) }
            }
        }, enabled = !isBusy && code.length == 6, isWorking = isBusy)
    }
    FormLink(stringResource(R.string.action_resend_code), enabled = !isBusy, onClick = ::requestCode)
    FormLink(stringResource(R.string.action_change_email)) {
        isRequested = false
        code = ""
    }
}

@Composable
private fun PurchaseSection(state: AppState) {
    val context = LocalContext.current
    val billing = state.container.billing
    val entitlement by billing.entitlement.collectAsState()
    val message by billing.message.collectAsState()
    FormSection(stringResource(R.string.settings_purchase)) {
        FormLink(
            stringResource(if (entitlement.unlockedReportPack) R.string.paywall_active else R.string.action_see_pack), Icons.Rounded.ShoppingBag
        ) { state.open(Screen.Paywall) }
        FormLink(stringResource(R.string.action_restore), Icons.Rounded.Refresh, onClick = billing::restore)
        message?.let { FormRow { Muted(it.text(context), style = KK.type.callout) } }
    }
}

@Composable
private fun DataSection(state: AppState, isSignedIn: Boolean, onDelete: () -> Unit) {
    val context = LocalContext.current
    val container = state.container
    val scope = rememberCoroutineScope()
    var years by remember { mutableStateOf(container.settings.retentionYears) }
    var isExporting by remember { mutableStateOf(false) }
    var hasFailed by remember { mutableStateOf(false) }

    FormSection(stringResource(R.string.settings_data), stringResource(R.string.settings_data_footer)) {
        FormPicker(
            stringResource(R.string.settings_retention), years, listOf(1, 2, 3, 5, 10, 0),
            { if (it == 0) stringResource(R.string.retention_never) else stringResource(R.string.retention_years, it) }
        ) {
            years = it
            container.settings.retentionYears = it
        }
        FormLink(
            stringResource(if (isExporting) R.string.export_working else R.string.settings_export), Icons.Rounded.FolderZip,
            enabled = !isExporting && state.reports.isNotEmpty()
        ) {
            isExporting = true
            hasFailed = false
            scope.launch {
                val target = File(context.cacheDir, "KiraKanit.zip")
                val isDone = withContext(Dispatchers.IO) { runCatching { container.repository.exportArchive(target) }.isSuccess }
                isExporting = false
                if (isDone) context.shareFile(target, "application/zip") else hasFailed = true
            }
        }
        if (hasFailed) FormRow { Text(stringResource(R.string.error_export), color = KK.colors.pendingText, style = KK.type.callout) }
        FormLink(stringResource(if (isSignedIn) R.string.action_delete_account else R.string.action_delete_local), isDanger = true, onClick = onDelete)
    }
}
