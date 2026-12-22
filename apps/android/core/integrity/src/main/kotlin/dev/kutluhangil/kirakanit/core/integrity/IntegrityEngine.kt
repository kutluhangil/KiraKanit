package dev.kutluhangil.kirakanit.core.integrity

import kotlinx.serialization.Serializable
import java.security.MessageDigest
import java.util.Locale
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

enum class ReportKind(val wireValue: String, val labelTr: String) {
    MOVE_IN("move_in", "Giriş Tutanağı"),
    MOVE_OUT("move_out", "Çıkış Tutanağı");

    companion object {
        fun fromWire(value: String): ReportKind =
            entries.firstOrNull { it.wireValue == value } ?: MOVE_IN
    }
}

enum class ReportStatus(val wireValue: String, val labelTr: String) {
    DRAFT("draft", "Taslak"),
    SENT("sent", "Onay bekleniyor"),
    APPROVED("approved", "Onaylandı"),
    DISPUTED("disputed", "İtiraz var"),
    LOCKED("locked", "Kilitli")
}

enum class PartyRole(val wireValue: String, val labelTr: String) {
    TENANT("tenant", "Kiracı"),
    LANDLORD("landlord", "Ev sahibi"),
    AGENT("agent", "Emlakçı")
}

enum class DamageSeverity(val wireValue: String, val labelTr: String) {
    SCRATCH("scratch", "Çizik"),
    BROKEN("broken", "Kırık"),
    STAIN("stain", "Leke"),
    MISSING("missing", "Eksik"),
    NOT_WORKING("not_working", "Çalışmıyor")
}

enum class MeterKind(val wireValue: String, val labelTr: String, val unit: String) {
    ELECTRIC("electric", "Elektrik", "kWh"),
    WATER("water", "Su", "m³"),
    GAS("gas", "Doğalgaz", "m³")
}

@Serializable
data class CaptureStep(
    val key: String,
    val titleTr: String,
    val guidanceTr: String
) {
    companion object {
        val standardSteps: List<CaptureStep> = listOf(
            CaptureStep("wide", "Geniş açı", "Kapı eşiğinden tüm odayı tek kareye alın."),
            CaptureStep("walls", "Duvarlar", "Boya, sıva ve priz çevresini net çekin."),
            CaptureStep("floor", "Zemin", "Parke, fayans ve süpürgelikleri gösterin."),
            CaptureStep("ceiling", "Tavan", "Nem, boya kabarması ve aydınlatma noktaları."),
            CaptureStep("doors_windows", "Kapı / Pencere", "Kilit, kol, cam ve fitil durumunu çekin."),
            CaptureStep("appliances", "Beyaz eşya / Demirbaş", "Varsa kombi, klima, ankastre ve dolap içleri.")
        )
    }
}

@Serializable
data class NormalizedCircle(
    val centerX: Double,
    val centerY: Double,
    val radius: Double
) {
    val clampedCenterX: Double get() = min(max(centerX, 0.0), 1.0)
    val clampedCenterY: Double get() = min(max(centerY, 0.0), 1.0)
    val clampedRadius: Double get() = min(max(radius, 0.02), 0.5)

    fun project(width: Double, height: Double): Triple<Double, Double, Double> {
        val minDim = min(width, height)
        return Triple(clampedCenterX * width, clampedCenterY * height, clampedRadius * minDim)
    }
}

@Serializable
data class ManifestEntry(
    val mediaId: String,
    val roomId: String,
    val roomSort: Int,
    val stepKey: String,
    val sha256: String,
    val capturedAtIsoUtc: String
)

data class ClockDriftResult(
    val absDriftSeconds: Long,
    val warning: Boolean
)

object IntegrityEngine {
    val turkishLocale: Locale = Locale.forLanguageTag("tr-TR")

    fun sha256Hex(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        val sb = StringBuilder(digest.size * 2)
        for (b in digest) {
            sb.append(String.format("%02x", b))
        }
        return sb.toString()
    }

    fun buildCanonicalManifest(reportId: String, entries: List<ManifestEntry>): String {
        val sorted = entries.sortedWith(
            compareBy<ManifestEntry> { it.roomSort }
                .thenBy { it.roomId }
                .thenBy { it.stepKey }
                .thenBy { it.mediaId }
        )
        val lines = ArrayList<String>(sorted.size + 2)
        lines.add("v1")
        lines.add(reportId)
        for (e in sorted) {
            lines.add("${e.roomSort}|${e.roomId}|${e.stepKey}|${e.mediaId}|${e.sha256.lowercase(Locale.ROOT)}|${e.capturedAtIsoUtc}")
        }
        return lines.joinToString("\n")
    }

    fun computeManifestSha256(reportId: String, entries: List<ManifestEntry>): String =
        sha256Hex(buildCanonicalManifest(reportId, entries).toByteArray(Charsets.UTF_8))

    fun evaluateClockDrift(
        deviceEpochSeconds: Long,
        serverEpochSeconds: Long,
        toleranceSeconds: Long = 300L
    ): ClockDriftResult {
        val drift = abs(serverEpochSeconds - deviceEpochSeconds)
        return ClockDriftResult(absDriftSeconds = drift, warning = drift > toleranceSeconds)
    }

    fun extractIpPrefix(ip: String): String {
        val trimmed = ip.trim()
        val ipv4 = trimmed.split(".")
        if (ipv4.size == 4 && ipv4.all { part ->
                val v = part.toIntOrNull()
                v != null && v in 0..255 && v.toString() == part
            }
        ) {
            return "${ipv4[0]}.${ipv4[1]}"
        }
        if (trimmed.contains(":")) {
            val parts = trimmed.split(":").filter { it.isNotEmpty() }
            val hexRegex = Regex("^[0-9a-fA-F]{1,4}$")
            if (parts.size >= 2 && parts.all { hexRegex.matches(it) }) {
                return "${parts[0].lowercase(Locale.ROOT)}:${parts[1].lowercase(Locale.ROOT)}"
            }
        }
        return "unknown"
    }

    fun turkishUppercased(text: String): String = text.uppercase(turkishLocale)

    fun turkishLowercased(text: String): String = text.lowercase(turkishLocale)

    fun buildPdfFilename(city: String, dateIso: String, kind: ReportKind, version: Int): String {
        val map = mapOf(
            'ç' to 'c', 'Ç' to 'C', 'ğ' to 'g', 'Ğ' to 'G', 'ı' to 'i', 'İ' to 'I',
            'ö' to 'o', 'Ö' to 'O', 'ş' to 's', 'Ş' to 'S', 'ü' to 'u', 'Ü' to 'U',
            'â' to 'a', 'Â' to 'A', 'î' to 'i', 'Î' to 'I', 'û' to 'u', 'Û' to 'U'
        )
        val mapped = buildString(city.length) {
            for (ch in city) append(map[ch] ?: ch)
        }
        val slug = mapped
            .replace(Regex("[^A-Za-z0-9]+"), "-")
            .trim('-')
            .ifEmpty { "Mulk" }
        val kindLabel = if (kind == ReportKind.MOVE_OUT) "cikis" else "giris"
        return "KiraKanit_${slug}_${dateIso}_${kindLabel}_v${version}.pdf"
    }
}
