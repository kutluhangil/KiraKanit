package dev.kutluhangil.kirakanit.ui

import androidx.annotation.StringRes
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Bolt
import androidx.compose.material.icons.rounded.LocalFireDepartment
import androidx.compose.material.icons.rounded.WaterDrop
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.res.stringResource
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.ModelRoom
import dev.kutluhangil.kirakanit.core.integrity.DamageSeverity
import dev.kutluhangil.kirakanit.core.integrity.MeterKind
import dev.kutluhangil.kirakanit.core.integrity.PartyRole
import dev.kutluhangil.kirakanit.core.integrity.ReportKind
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.RoomRecord
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle

// What the person reads for values that are stored in Turkish inside the report.
// The PDF keeps the Turkish originals (`labelTr`), because the document is used in Türkiye.

val ReportKind.label: Int @StringRes get() = if (this == ReportKind.MOVE_IN) R.string.report_kind_move_in else R.string.report_kind_move_out

val ReportStatus.label: Int
    @StringRes get() = when (this) {
        ReportStatus.DRAFT -> R.string.status_draft
        ReportStatus.SENT -> R.string.status_sent
        ReportStatus.APPROVED -> R.string.status_approved
        ReportStatus.DISPUTED -> R.string.status_disputed
        ReportStatus.LOCKED -> R.string.status_locked
    }

val PartyRole.label: Int
    @StringRes get() = when (this) {
        PartyRole.TENANT -> R.string.role_tenant
        PartyRole.LANDLORD -> R.string.role_landlord
        PartyRole.AGENT -> R.string.role_agent
    }

val DamageSeverity.label: Int
    @StringRes get() = when (this) {
        DamageSeverity.SCRATCH -> R.string.severity_scratch
        DamageSeverity.BROKEN -> R.string.severity_broken
        DamageSeverity.STAIN -> R.string.severity_stain
        DamageSeverity.MISSING -> R.string.severity_missing
        DamageSeverity.NOT_WORKING -> R.string.severity_not_working
    }

val MeterKind.label: Int
    @StringRes get() = when (this) {
        MeterKind.ELECTRIC -> R.string.meter_electric
        MeterKind.WATER -> R.string.meter_water
        MeterKind.GAS -> R.string.meter_gas
    }

val MeterKind.icon: ImageVector
    get() = when (this) {
        MeterKind.ELECTRIC -> Icons.Rounded.Bolt
        MeterKind.WATER -> Icons.Rounded.WaterDrop
        MeterKind.GAS -> Icons.Rounded.LocalFireDepartment
    }

class StepText(@param:StringRes val title: Int, @param:StringRes val hint: Int)

private val stepTexts = mapOf(
    "wide" to StepText(R.string.step_wide, R.string.step_wide_hint),
    "walls" to StepText(R.string.step_walls, R.string.step_walls_hint),
    "floor" to StepText(R.string.step_floor, R.string.step_floor_hint),
    "ceiling" to StepText(R.string.step_ceiling, R.string.step_ceiling_hint),
    "doors_windows" to StepText(R.string.step_doors, R.string.step_doors_hint),
    "appliances" to StepText(R.string.step_appliances, R.string.step_appliances_hint)
)

fun stepText(key: String): StepText = stepTexts[key] ?: stepTexts.getValue("wide")

private val roomTexts = mapOf(
    "Salon" to R.string.room_living,
    "Salon / Yaşam" to R.string.room_living_studio,
    "Mutfak" to R.string.room_kitchen,
    "Banyo" to R.string.room_bath,
    "Üst Banyo" to R.string.room_bath_upper,
    "Balkon" to R.string.room_balcony,
    "Teras / Balkon" to R.string.room_terrace,
    "Antre" to R.string.room_hall,
    "WC" to R.string.room_wc,
    "Sayaçlar" to R.string.room_meters
)
private val bedroom = Regex("Yatak ([1-9])")

@Composable
fun roomLabel(stored: String): String {
    roomTexts[stored]?.let { return stringResource(it) }
    val number = bedroom.matchEntire(stored)?.groupValues?.get(1) ?: return stored
    return stringResource(R.string.room_bed, number)
}

@Composable
fun modelRooms(rooms: List<RoomRecord>): List<ModelRoom> = rooms.map { ModelRoom(it.id, it.name, roomLabel(it.name), it.isCompleted) }

@Composable
fun roomSummary(room: RoomRecord): String = when {
    !room.isCompleted -> stringResource(if (room.isMetersArea) R.string.meters_subtitle else R.string.room_not_captured)
    room.noteCount > 0 -> stringResource(R.string.room_summary_notes, room.photoCount, room.noteCount)
    else -> stringResource(R.string.room_summary, room.photoCount)
}

/** Fixed choices that are saved as Turkish text in the report. */
object Choices {
    val currencies = listOf("TL", "USD", "EUR", "Gram Altın")
    val paymentMethods = listOf("IBAN / Havale", "Vadeli Hesap (TBK 342)", "Elden")
    val systemStatuses = listOf("Çalışıyor", "Sorunlu / Bakım Gerekli", "Yok")

    private val texts = mapOf(
        "Yeni boyalı" to R.string.paint_fresh,
        "Temiz (hafif izli)" to R.string.paint_clean,
        "Boyasız teslim" to R.string.paint_none,
        "Kiracı boyayacak" to R.string.paint_tenant,
        "Dubleks" to R.string.home_duplex,
        "Gram Altın" to R.string.currency_gold,
        "IBAN / Havale" to R.string.pay_transfer,
        "Vadeli Hesap (TBK 342)" to R.string.pay_deposit,
        "Elden" to R.string.pay_cash,
        "Çalışıyor" to R.string.system_works,
        "Sorunlu / Bakım Gerekli" to R.string.system_faulty,
        "Yok" to R.string.system_absent
    )

    @Composable
    fun label(stored: String): String = texts[stored]?.let { stringResource(it) } ?: stored
}

fun Instant.longDate(): String = DateTimeFormatter.ofLocalizedDate(FormatStyle.LONG).withZone(ZoneId.systemDefault()).format(this)

fun String.asLongDateTime(): String = runCatching {
    DateTimeFormatter.ofLocalizedDateTime(FormatStyle.LONG, FormatStyle.SHORT).withZone(ZoneId.systemDefault()).format(Instant.parse(this))
}.getOrDefault(this)

val InspectionReport.dateText: String get() = createdAt?.longDate() ?: dateDisplay
