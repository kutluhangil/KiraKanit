package dev.kutluhangil.kirakanit.data

import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.core.integrity.DamageSeverity
import dev.kutluhangil.kirakanit.core.integrity.IntegrityEngine
import dev.kutluhangil.kirakanit.core.integrity.ManifestEntry
import dev.kutluhangil.kirakanit.core.integrity.MeterKind
import dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle
import dev.kutluhangil.kirakanit.core.integrity.PartyRole
import dev.kutluhangil.kirakanit.core.integrity.ReportKind
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.time.Instant

@Serializable
enum class ApartmentType(val labelTr: String, val defaultRooms: List<String>) {
    STUDIO("1+0", listOf("Salon / Yaşam", "Mutfak", "Banyo", "Antre", "Sayaçlar")),
    ONE_PLUS_ONE("1+1", listOf("Salon", "Mutfak", "Banyo", "Yatak 1", "Balkon", "Antre", "Sayaçlar")),
    TWO_PLUS_ONE("2+1", listOf("Salon", "Mutfak", "Banyo", "Yatak 1", "Yatak 2", "Balkon", "Antre", "WC", "Sayaçlar")),
    THREE_PLUS_ONE("3+1", listOf("Salon", "Mutfak", "Banyo", "Yatak 1", "Yatak 2", "Yatak 3", "Balkon", "Antre", "WC", "Sayaçlar")),
    DUPLEX("Dubleks", listOf("Salon", "Mutfak", "Banyo", "Üst Banyo", "Yatak 1", "Yatak 2", "Yatak 3", "Teras / Balkon", "Antre", "Sayaçlar"))
}

@Serializable
enum class PaintCondition(val labelTr: String) {
    FRESHLY_PAINTED("Yeni boyalı"),
    CLEAN_MINOR_WEAR("Temiz (hafif izli)"),
    UNPAINTED("Boyasız teslim"),
    TENANT_WILL_PAINT("Kiracı boyayacak")
}

@Serializable
data class KeyInventory(
    val doorKeys: Int = 2,
    val lockChanged: Boolean = false,
    val buildingTags: Int = 2,
    val garageRemotes: Int = 0,
    val mailboxKeys: Int = 1,
    val siteCards: Int = 0
) {
    val totalCount: Int get() = doorKeys + buildingTags + garageRemotes + mailboxKeys + siteCards
}

@Serializable
data class DepositInfo(
    val amount: String = "",
    val currency: String = "TL",
    val paymentMethod: String = "IBAN / Havale",
    val refundNote: String = ""
)

@Serializable
data class SystemChecklist(
    val combiStatus: String = "Çalışıyor",
    val dampnessStatus: String = "Rutubet / küf yok",
    val windowsStatus: String = "Pimapen ve kilitler sağlam",
    val plumbingStatus: String = "Musluk / sifon kaçağı yok"
)

@Serializable
data class MoveOutHandover(
    val keysReturnedAt: String = "",
    val receivedBy: String = "",
    val tbk335Statement: String = ""
)

@Serializable
data class TurkeyHandoverDetails(
    val apartmentType: ApartmentType = ApartmentType.TWO_PLUS_ONE,
    val furnished: Boolean = false,
    val paintCondition: PaintCondition = PaintCondition.CLEAN_MINOR_WEAR,
    val paintNote: String = "",
    val keys: KeyInventory = KeyInventory(),
    val deposit: DepositInfo = DepositInfo(),
    val duesCleared: Boolean = true,
    val duesNote: String = "",
    val systems: SystemChecklist = SystemChecklist(),
    val handover: MoveOutHandover = MoveOutHandover()
) {
    fun pdfSummaryLines(): List<String> = buildList {
        val furn = if (furnished) "Eşyalı" else "Boş"
        val pTail = if (paintNote.isBlank()) "" else " ($paintNote)"
        add("Daire: ${apartmentType.labelTr} · $furn · Boya: ${paintCondition.labelTr}$pTail")
        val lockStr = if (keys.lockChanged) " (kilit değiştirildi)" else ""
        add("Anahtar/Kart: Kapı ${keys.doorKeys}$lockStr, Tag ${keys.buildingTags}, Kumanda ${keys.garageRemotes}, Posta ${keys.mailboxKeys}, Site ${keys.siteCards}")
        if (deposit.amount.isNotBlank()) {
            val rTail = if (deposit.refundNote.isBlank()) "" else " · Not: ${deposit.refundNote}"
            add("Depozito: ${deposit.amount} ${deposit.currency} (${deposit.paymentMethod})$rTail")
        }
        val duesStr = if (duesCleared) "Geçmiş dönem aidat/fatura borcu yoktur" else "Devredilen borç: ${duesNote.ifBlank { "Belirtilmedi" }}"
        add("Aidat/Fatura: $duesStr")
        add("Kontroller: Kombi: ${systems.combiStatus} · Nem: ${systems.dampnessStatus}")
        add("Tesisat/Doğrama: ${systems.plumbingStatus} · ${systems.windowsStatus}")
        if (handover.tbk335Statement.isNotBlank() || handover.receivedBy.isNotBlank()) {
            val who = if (handover.receivedBy.isBlank()) "" else "Teslim alan: ${handover.receivedBy} · "
            val whenStr = if (handover.keysReturnedAt.isBlank()) "" else "${handover.keysReturnedAt} · "
            add("TBK md. 335 Tahliye Şerhi: $who$whenStr${handover.tbk335Statement}")
        }
    }
}

@Serializable
data class PartyMember(
    val id: String,
    val name: String,
    val role: PartyRole,
    val contactHint: String = ""
)

@Serializable
data class DamageRecord(
    val id: String,
    val mediaId: String,
    val circle: NormalizedCircle = NormalizedCircle(0.5, 0.5, 0.14),
    val note: String,
    val severity: DamageSeverity,
    val existedAtMoveIn: Boolean = false
)

@Serializable
data class MediaRecord(
    val id: String,
    val roomId: String,
    val stepKey: String,
    val kind: String = "photo",
    val sha256: String,
    val capturedAtIsoUtc: String = "2026-03-03T07:42:00Z",
    val receivedAtServerIsoUtc: String? = null,
    val uploaded: Boolean = false
)

@Serializable
data class ApprovalRecord(
    val id: String,
    val partyName: String,
    val decision: String,
    val note: String? = null,
    val verifiedEmail: String,
    val ipPrefix: String,
    val manifestSha256: String,
    val decidedAtIsoUtc: String
)

@Serializable
data class RoomRecord(
    val id: String,
    val name: String,
    val sort: Int,
    val isMetersArea: Boolean = false,
    val media: List<MediaRecord> = emptyList(),
    val damages: List<DamageRecord> = emptyList()
) {
    val isCompleted: Boolean get() = media.isNotEmpty()
    val photoCount: Int get() = media.size
    val noteCount: Int get() = damages.size
}

@Serializable
data class MeterReading(
    val kind: MeterKind,
    val value: String = "",
    val subscriberNo: String = "",
    val ocrConfirmed: Boolean = false,
    val mediaId: String? = null
)

@Serializable
data class InspectionReport(
    val id: String,
    val propertyId: String = "00000000-0000-0000-0000-000000000000",
    val propertyLabel: String,
    val addressText: String,
    val city: String = "İstanbul",
    val floorUnit: String = "",
    val kind: ReportKind = ReportKind.MOVE_IN,
    val basedOnReportId: String? = null,
    val version: Int = 1,
    val status: ReportStatus = ReportStatus.DRAFT,
    val dateDisplay: String = "3 Mart 2026",
    val parties: List<PartyMember> = emptyList(),
    val rooms: List<RoomRecord> = emptyList(),
    val meters: List<MeterReading> = MeterKind.entries.map { MeterReading(it) },
    val fixtures: List<String> = emptyList(),
    val keyCount: Int = 2,
    val approvals: List<ApprovalRecord> = emptyList(),
    val turkeyDetails: TurkeyHandoverDetails = TurkeyHandoverDetails(),
    val manifestSha256: String = "",
    val createdAtIsoUtc: String = "",
    val lockedAtIsoUtc: String? = null,
    /** Fingerprint of everything the other party could see when the link was sent. */
    val sentContent: String? = null
) {
    /** The sample report, its move-out and every new version of them. Never sent to the server. */
    val isDemo: Boolean get() = id.startsWith(DEMO_PREFIX)
    val isLocked: Boolean get() = status == ReportStatus.LOCKED
    val createdAt: Instant? get() = runCatching { Instant.parse(createdAtIsoUtc) }.getOrNull()
    val allDamages: List<DamageRecord> get() = rooms.flatMap { it.damages }
    val completedRoomCount: Int get() = rooms.count { it.isCompleted }
    val totalRoomCount: Int get() = rooms.size

    /** Covers notes, meters and handover details too; the manifest covers only photos and videos. */
    fun contentFingerprint(): String {
        val bare = copy(
            status = ReportStatus.DRAFT, manifestSha256 = "", lockedAtIsoUtc = null, approvals = emptyList(), sentContent = null,
            rooms = rooms.map { room -> room.copy(media = room.media.map { it.copy(uploaded = false, receivedAtServerIsoUtc = null) }) }
        )
        return IntegrityEngine.sha256Hex(Json.encodeToString(bare).toByteArray())
    }

    fun computeManifestSha256(): String {
        val entries = rooms.flatMap { room ->
            room.media.map { media ->
                ManifestEntry(
                    mediaId = media.id,
                    roomId = room.id,
                    roomSort = room.sort,
                    stepKey = media.stepKey,
                    sha256 = media.sha256,
                    capturedAtIsoUtc = media.capturedAtIsoUtc
                )
            }
        }
        return IntegrityEngine.computeManifestSha256(id, entries)
    }

    companion object {
        const val DEMO_PREFIX = "demo-kadikoy-"
        const val DEMO_ID = "demo-kadikoy-giris"
        const val DEMO_MOVE_OUT_ID = "demo-kadikoy-cikis"

        /** The rooms of the sample home with every room finished, for the welcome and purchase screens. */
        fun showcaseRooms(): List<RoomRecord> = demoReport().rooms.map { room ->
            if (room.isCompleted) room
            else room.copy(media = listOf(MediaRecord(id = "demo-${room.id}", roomId = room.id, stepKey = "wide", sha256 = "")))
        }

        fun defaultFixtures(furnished: Boolean): List<String> =
            if (furnished) listOf(
                "Kombi (çalışıyor)",
                "Ankastre ocak ve davlumbaz",
                "Buzdolabı",
                "Çamaşır makinesi",
                "Bulaşık makinesi",
                "Koltuk takımı ve yemek masası",
                "Yatak ve gardırop",
                "Perdeler ve aydınlatmalar"
            ) else listOf("Kombi (çalışıyor)", "Ankastre ocak ve davlumbaz", "Perdeler")

        /** [text] turns a string resource into the language of the phone; the screens that draw only the model leave it out. */
        fun demoReport(text: (Int) -> String = { "" }): InspectionReport {
            fun makeMedia(roomId: String, count: Int): List<MediaRecord> =
                (0 until count).map { idx ->
                    val step = CaptureStep.standardSteps[idx % CaptureStep.standardSteps.size]
                    val hash = IntegrityEngine.sha256Hex("$roomId-$idx".toByteArray(Charsets.UTF_8))
                    MediaRecord(
                        id = "demo-$roomId-$idx",
                        roomId = roomId,
                        stepKey = step.key,
                        sha256 = hash,
                        uploaded = true
                    )
                }

            val rooms = listOf(
                RoomRecord(
                    id = "r-salon",
                    name = "Salon",
                    sort = 1,
                    media = makeMedia("r-salon", 14),
                    damages = listOf(
                        DamageRecord("d-1", "demo-r-salon-1", NormalizedCircle(0.34, 0.58, 0.12), text(R.string.demo_note_floor), DamageSeverity.SCRATCH, true),
                        DamageRecord("d-2", "demo-r-salon-2", NormalizedCircle(0.65, 0.42, 0.10), text(R.string.demo_note_wall), DamageSeverity.STAIN, true)
                    )
                ),
                RoomRecord(
                    id = "r-mutfak",
                    name = "Mutfak",
                    sort = 2,
                    media = makeMedia("r-mutfak", 11),
                    damages = listOf(
                        DamageRecord("d-3", "demo-r-mutfak-0", NormalizedCircle(0.28, 0.48, 0.14), text(R.string.demo_note_worktop), DamageSeverity.SCRATCH, true)
                    )
                ),
                RoomRecord(id = "r-banyo", name = "Banyo", sort = 3),
                RoomRecord(id = "r-yatak1", name = "Yatak 1", sort = 4, media = makeMedia("r-yatak1", 6)),
                RoomRecord(id = "r-yatak2", name = "Yatak 2", sort = 5, media = makeMedia("r-yatak2", 5)),
                RoomRecord(id = "r-balkon", name = "Balkon", sort = 6, media = makeMedia("r-balkon", 4)),
                RoomRecord(id = "r-antre", name = "Antre", sort = 7, media = makeMedia("r-antre", 4)),
                RoomRecord(id = "r-wc", name = "WC", sort = 8, media = makeMedia("r-wc", 3)),
                RoomRecord(id = "r-sayac", name = "Sayaçlar", sort = 9, isMetersArea = true)
            )
            val base = InspectionReport(
                id = DEMO_ID,
                propertyLabel = "Kadıköy daire",
                addressText = "Caferağa Mah. Moda Cad. No:14/6 Kadıköy",
                city = "İstanbul",
                floorUnit = "Kat 3 · Daire 6",
                kind = ReportKind.MOVE_IN,
                version = 1,
                status = ReportStatus.SENT,
                dateDisplay = "3 Mart 2026",
                createdAtIsoUtc = "2026-03-03T07:42:00Z",
                parties = listOf(
                    PartyMember("p-1", "Ayşe Yılmaz", PartyRole.TENANT, "ayse@ornek.tr"),
                    PartyMember("p-2", "Mehmet Özdemir", PartyRole.LANDLORD, "mehmet@ornek.tr")
                ),
                rooms = rooms,
                meters = listOf(
                    MeterReading(MeterKind.ELECTRIC, "14820", "CK-4019283", true),
                    MeterReading(MeterKind.WATER, "", "ISKI-881204", false),
                    MeterReading(MeterKind.GAS, "", "IGDAS-552019", false)
                ),
                fixtures = listOf("Kombi (çalışıyor)", "Ankastre ocak ve davlumbaz", "Salon perdeleri"),
                keyCount = 7,
                turkeyDetails = TurkeyHandoverDetails(
                    apartmentType = ApartmentType.TWO_PLUS_ONE,
                    furnished = false,
                    paintCondition = PaintCondition.FRESHLY_PAINTED,
                    paintNote = "İç cephe silinebilir beyaz",
                    keys = KeyInventory(doorKeys = 3, buildingTags = 2, garageRemotes = 1, mailboxKeys = 1),
                    deposit = DepositInfo(amount = "40.000", currency = "TL", paymentMethod = "IBAN / Havale")
                )
            )
            return base.copy(manifestSha256 = base.computeManifestSha256())
        }
    }
}
