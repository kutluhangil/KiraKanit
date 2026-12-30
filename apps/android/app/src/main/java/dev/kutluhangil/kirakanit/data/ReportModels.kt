package dev.kutluhangil.kirakanit.data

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
    val ocrConfirmed: Boolean = false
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
    val manifestSha256: String = ""
) {
    val completedRoomCount: Int get() = rooms.count { it.isCompleted }
    val totalRoomCount: Int get() = rooms.size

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
        fun demoReport(): InspectionReport {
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
                        DamageRecord("d-1", "demo-r-salon-1", NormalizedCircle(0.34, 0.58, 0.12), "Pencere yanı parkede yüzeysel çizik", DamageSeverity.SCRATCH, true),
                        DamageRecord("d-2", "demo-r-salon-2", NormalizedCircle(0.65, 0.42, 0.10), "Klima alt duvarında boya lekesi", DamageSeverity.STAIN, true)
                    )
                ),
                RoomRecord(
                    id = "r-mutfak",
                    name = "Mutfak",
                    sort = 2,
                    media = makeMedia("r-mutfak", 11),
                    damages = listOf(
                        DamageRecord("d-3", "demo-r-mutfak-0", NormalizedCircle(0.28, 0.48, 0.14), "Tezgâh sol köşede ince çizik", DamageSeverity.SCRATCH, true)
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
                id = "demo-kadikoy-giris",
                propertyLabel = "Kadıköy daire",
                addressText = "Caferağa Mah. Moda Cad. No:14/6 Kadıköy",
                city = "İstanbul",
                floorUnit = "Kat 3 · Daire 6",
                kind = ReportKind.MOVE_IN,
                version = 1,
                status = ReportStatus.SENT,
                dateDisplay = "3 Mart 2026",
                parties = listOf(
                    PartyMember("p-1", "Ayşe Yılmaz", PartyRole.TENANT, "ayse@ornek.tr"),
                    PartyMember("p-2", "Mehmet Özdemir", PartyRole.LANDLORD, "mehmet@ornek.tr")
                ),
                rooms = rooms,
                meters = listOf(
                    MeterReading(MeterKind.ELECTRIC, "14820", true),
                    MeterReading(MeterKind.WATER, "", false),
                    MeterReading(MeterKind.GAS, "", false)
                ),
                fixtures = listOf("Kombi (çalışıyor)", "Ankastre ocak ve davlumbaz", "Salon perdeleri"),
                keyCount = 3
            )
            return base.copy(manifestSha256 = base.computeManifestSha256())
        }
    }
}
