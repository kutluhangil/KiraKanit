package dev.kutluhangil.kirakanit.ui

import androidx.annotation.StringRes
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.integrity.PartyRole
import dev.kutluhangil.kirakanit.core.integrity.ReportKind
import dev.kutluhangil.kirakanit.data.ApartmentType
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.KeyInventory
import dev.kutluhangil.kirakanit.data.PaintCondition
import dev.kutluhangil.kirakanit.data.PartyMember
import dev.kutluhangil.kirakanit.data.TurkeyHandoverDetails
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer
import java.util.UUID

private val Sentences = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences)
private val Words = KeyboardOptions(capitalization = KeyboardCapitalization.Words)
private val Email = KeyboardOptions(keyboardType = KeyboardType.Email, autoCorrectEnabled = false)

@Composable
fun PropertyFormScreen(state: AppState) {
    var name by rememberSaveable { mutableStateOf("") }
    var city by rememberSaveable { mutableStateOf("İstanbul") }
    var address by rememberSaveable { mutableStateOf("") }
    var unit by rememberSaveable { mutableStateOf("") }
    var details by rememberSaved(TurkeyHandoverDetails.serializer()) { TurkeyHandoverDetails() }
    var parties by rememberSaved(ListSerializer(PartyMember.serializer())) {
        listOf(PartyRole.TENANT, PartyRole.LANDLORD, PartyRole.AGENT).map { PartyMember(UUID.randomUUID().toString(), "", it) }
    }
    var fixtures by rememberSaved(ListSerializer(String.serializer())) { InspectionReport.defaultFixtures(false) }
    var newFixture by rememberSaveable { mutableStateOf("") }

    fun setFurnished(isFurnished: Boolean) {
        val old = InspectionReport.defaultFixtures(details.furnished)
        val defaults = InspectionReport.defaultFixtures(isFurnished)
        fixtures = defaults + fixtures.filter { it !in old && it !in defaults }
        details = details.copy(furnished = isFurnished)
    }

    fun addFixture() {
        val text = newFixture.trim()
        if (text.isNotEmpty() && text !in fixtures) fixtures = fixtures + text
        newFixture = ""
    }

    fun create() {
        val created = state.container.repository.createPropertyReport(
            label = name,
            addressText = address,
            city = city,
            floorUnit = unit,
            keyCount = details.keys.totalCount,
            parties = parties.filter { it.name.isNotBlank() }.map { it.copy(name = it.name.trim(), contactHint = it.contactHint.trim()) },
            fixtures = fixtures,
            turkeyDetails = details
        )
        state.select(created)
        state.tab = AppTab.REPORT
        state.back()
    }

    Page(
        stringResource(R.string.new_report_title), state::back, R.string.action_cancel,
        actionLabel = stringResource(R.string.action_create), actionEnabled = name.isNotBlank(), onAction = ::create
    ) {
        FormSection(stringResource(R.string.section_home)) {
            FormField(stringResource(R.string.field_home_name), name, { name = it }, keyboard = Sentences)
            FormPicker(
                stringResource(R.string.field_home_type), details.apartmentType, ApartmentType.entries, { Choices.label(it.labelTr) }
            ) { details = details.copy(apartmentType = it) }
            FormToggle(stringResource(R.string.field_furnished), details.furnished, onChange = ::setFurnished)
            FormField(stringResource(R.string.field_city), city, { city = it }, keyboard = Words)
            FormField(stringResource(R.string.field_address), address, { address = it }, minLines = 2, keyboard = Sentences)
            FormField(stringResource(R.string.field_unit), unit, { unit = it }, keyboard = Sentences)
        }
        FormSection(stringResource(R.string.section_parties), stringResource(R.string.section_parties_footer)) {
            parties.forEachIndexed { index, party ->
                val role = stringResource(party.role.label)
                fun change(value: PartyMember) {
                    parties = parties.toMutableList().also { it[index] = value }
                }
                FormField(stringResource(R.string.field_role_name, role), party.name, { change(party.copy(name = it)) }, keyboard = Words)
                if (party.role != PartyRole.AGENT) {
                    FormField(stringResource(R.string.field_role_email, role), party.contactHint, { change(party.copy(contactHint = it)) }, keyboard = Email)
                }
            }
        }
        HandoverFields(details) { details = it }
        FormSection(stringResource(R.string.fixtures_title)) {
            FormField(
                stringResource(R.string.field_fixture), newFixture, { newFixture = it },
                keyboard = Sentences.copy(imeAction = ImeAction.Done), onDone = ::addFixture
            )
            if (newFixture.isNotBlank()) FormLink(stringResource(R.string.action_add), Icons.Rounded.Add, onClick = ::addFixture)
            fixtures.forEach { item ->
                FormRow {
                    Text(item, Modifier.weight(1f), style = KK.type.body)
                    IconButton({ fixtures = fixtures - item }) {
                        Icon(Icons.Rounded.Close, "${stringResource(R.string.action_delete)}: $item", tint = KK.colors.muted)
                    }
                }
            }
        }
    }
}

/** The handover fields shared by the new-report form and the later editor. */
@Composable
private fun HandoverFields(details: TurkeyHandoverDetails, enabled: Boolean = true, showsRefundNote: Boolean = false, onChange: (TurkeyHandoverDetails) -> Unit) {
    FormSection(stringResource(R.string.section_paint), stringResource(R.string.section_paint_footer)) {
        FormPicker(
            stringResource(R.string.field_paint), details.paintCondition, PaintCondition.entries, { Choices.label(it.labelTr) }, enabled
        ) { onChange(details.copy(paintCondition = it)) }
        FormField(stringResource(R.string.field_paint_note), details.paintNote, { onChange(details.copy(paintNote = it)) }, enabled = enabled, keyboard = Sentences)
    }

    val keys = details.keys
    @Composable
    fun count(@StringRes title: Int, value: Int, max: Int = 10, change: KeyInventory.(Int) -> KeyInventory) =
        FormStepper(title, value, max, enabled) { onChange(details.copy(keys = keys.change(it))) }
    FormSection(stringResource(R.string.section_keys)) {
        count(R.string.field_door_keys, keys.doorKeys, 15) { copy(doorKeys = it) }
        count(R.string.field_building_tags, keys.buildingTags) { copy(buildingTags = it) }
        count(R.string.field_remotes, keys.garageRemotes) { copy(garageRemotes = it) }
        count(R.string.field_mailbox_keys, keys.mailboxKeys) { copy(mailboxKeys = it) }
        count(R.string.field_site_cards, keys.siteCards) { copy(siteCards = it) }
        FormToggle(stringResource(R.string.field_lock_changed), keys.lockChanged, enabled) { onChange(details.copy(keys = keys.copy(lockChanged = it))) }
    }

    val deposit = details.deposit
    FormSection(stringResource(R.string.section_deposit), stringResource(R.string.section_deposit_footer)) {
        FormField(
            stringResource(R.string.field_deposit), deposit.amount, { onChange(details.copy(deposit = deposit.copy(amount = it))) },
            enabled = enabled, keyboard = KeyboardOptions(keyboardType = KeyboardType.Decimal)
        )
        FormPicker(stringResource(R.string.field_currency), deposit.currency, Choices.currencies, { Choices.label(it) }, enabled) {
            onChange(details.copy(deposit = deposit.copy(currency = it)))
        }
        FormPicker(stringResource(R.string.field_payment), deposit.paymentMethod, Choices.paymentMethods, { Choices.label(it) }, enabled) {
            onChange(details.copy(deposit = deposit.copy(paymentMethod = it)))
        }
        if (showsRefundNote) {
            FormField(
                stringResource(R.string.field_refund_note), deposit.refundNote, { onChange(details.copy(deposit = deposit.copy(refundNote = it))) },
                enabled = enabled, minLines = 2, keyboard = Sentences
            )
        }
        FormToggle(stringResource(R.string.field_dues_cleared), details.duesCleared, enabled) { onChange(details.copy(duesCleared = it)) }
        if (!details.duesCleared) {
            FormField(stringResource(R.string.field_dues_note), details.duesNote, { onChange(details.copy(duesNote = it)) }, enabled = enabled, keyboard = Sentences)
        }
    }

    val systems = details.systems
    FormSection(stringResource(R.string.section_systems)) {
        FormPicker(stringResource(R.string.field_boiler), systems.combiStatus, Choices.systemStatuses, { Choices.label(it) }, enabled) {
            onChange(details.copy(systems = systems.copy(combiStatus = it)))
        }
        FormField(stringResource(R.string.field_damp), systems.dampnessStatus, { onChange(details.copy(systems = systems.copy(dampnessStatus = it))) }, enabled = enabled)
        FormField(stringResource(R.string.field_windows), systems.windowsStatus, { onChange(details.copy(systems = systems.copy(windowsStatus = it))) }, enabled = enabled)
        FormField(stringResource(R.string.field_plumbing), systems.plumbingStatus, { onChange(details.copy(systems = systems.copy(plumbingStatus = it))) }, enabled = enabled)
    }
}

/** Printed in the Turkish PDF, so it stays Turkish in every interface language. */
private const val SAMPLE_STATEMENT =
    "Taşınmaz bu tarih itibarıyla tahliye edilip anahtarlar teslim alınmıştır; TBK md. 335 uyarınca bildirilen eksikler hasar listesiyle sınırlıdır."

@Composable
fun HandoverScreen(state: AppState, report: InspectionReport) {
    var details by rememberSaved(TurkeyHandoverDetails.serializer(), report.id) { report.turkeyDetails }
    val isLocked = report.isLocked
    Page(
        stringResource(R.string.details_title), state::back, if (isLocked) R.string.action_close else R.string.action_cancel,
        actionLabel = if (isLocked) null else stringResource(R.string.action_save),
        onAction = {
            state.container.repository.updateTurkeyDetails(report.id, details)
            state.back()
        }
    ) {
        if (isLocked) MaketCard { Text(stringResource(R.string.locked_notice, report.version + 1), style = KK.type.body) }
        if (report.kind == ReportKind.MOVE_OUT) {
            val handover = details.handover
            FormSection(stringResource(R.string.handover_title), stringResource(R.string.handover_footer)) {
                FormField(stringResource(R.string.field_returned_at), handover.keysReturnedAt, { details = details.copy(handover = handover.copy(keysReturnedAt = it)) }, enabled = !isLocked)
                FormField(stringResource(R.string.field_received_by), handover.receivedBy, { details = details.copy(handover = handover.copy(receivedBy = it)) }, enabled = !isLocked, keyboard = Words)
                FormField(
                    stringResource(R.string.field_statement), handover.tbk335Statement,
                    { details = details.copy(handover = handover.copy(tbk335Statement = it)) },
                    enabled = !isLocked, minLines = 3, keyboard = Sentences
                )
                if (handover.tbk335Statement.isEmpty() && !isLocked) {
                    FormLink(stringResource(R.string.action_use_sample)) { details = details.copy(handover = handover.copy(tbk335Statement = SAMPLE_STATEMENT)) }
                }
            }
        }
        HandoverFields(details, enabled = !isLocked, showsRefundNote = true) { details = it }
    }
}
