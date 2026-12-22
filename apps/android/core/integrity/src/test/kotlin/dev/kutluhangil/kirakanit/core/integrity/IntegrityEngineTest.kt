package dev.kutluhangil.kirakanit.core.integrity

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.util.Base64

@Serializable
private data class IntegrityVectorsFile(
    val version: Int,
    val mediaHashVectors: List<MediaHashVector>,
    val manifestVectors: List<ManifestVector>,
    val clockDriftVectors: List<ClockDriftVector>,
    val ipPrefixVectors: List<IpPrefixVector>,
    val turkishCaseVectors: List<TurkishCaseVector>,
    val pdfFilenameVectors: List<PdfFilenameVector>
) {
    @Serializable
    data class MediaHashVector(
        val id: String,
        val payloadBase64: String,
        val expectedSha256: String
    )

    @Serializable
    data class ManifestVector(
        val id: String,
        val reportId: String,
        val entries: List<ManifestEntry>,
        val expectedCanonical: String,
        val expectedManifestSha256: String
    )

    @Serializable
    data class ClockDriftVector(
        val id: String,
        val deviceEpochSeconds: Long,
        val serverEpochSeconds: Long,
        val toleranceSeconds: Long,
        val expectedWarning: Boolean,
        val expectedAbsDriftSeconds: Long
    )

    @Serializable
    data class IpPrefixVector(val input: String, val expected: String)

    @Serializable
    data class TurkishCaseVector(
        val input: String,
        val expectedUpper: String? = null,
        val expectedLower: String? = null
    )

    @Serializable
    data class PdfFilenameVector(
        val city: String,
        val dateIso: String,
        val kind: String,
        val version: Int,
        val expected: String
    )
}

class IntegrityEngineTest {
    private val json = Json { ignoreUnknownKeys = true }

    private fun loadVectors(): IntegrityVectorsFile {
        // Resolve shared/fixtures/integrity/vectors.json from apps/android/core/integrity
        var dir = File(System.getProperty("user.dir") ?: ".")
        while (dir.parentFile != null) {
            val candidate = File(dir, "shared/fixtures/integrity/vectors.json")
            if (candidate.exists()) {
                return json.decodeFromString(candidate.readText(Charsets.UTF_8))
            }
            dir = dir.parentFile
        }
        error("Could not locate shared/fixtures/integrity/vectors.json")
    }

    @Test
    fun sharedIntegrityVectorsMatchAcrossPlatforms() {
        val vectors = loadVectors()

        for (v in vectors.mediaHashVectors) {
            val bytes = Base64.getDecoder().decode(v.payloadBase64)
            assertEquals("mediaHash ${v.id}", v.expectedSha256, IntegrityEngine.sha256Hex(bytes))
        }

        for (v in vectors.manifestVectors) {
            val canonical = IntegrityEngine.buildCanonicalManifest(v.reportId, v.entries)
            assertEquals("canonical ${v.id}", v.expectedCanonical, canonical)
            val hash = IntegrityEngine.computeManifestSha256(v.reportId, v.entries)
            assertEquals("manifestHash ${v.id}", v.expectedManifestSha256, hash)
        }

        for (v in vectors.clockDriftVectors) {
            val res = IntegrityEngine.evaluateClockDrift(
                v.deviceEpochSeconds,
                v.serverEpochSeconds,
                v.toleranceSeconds
            )
            assertEquals("drift warning ${v.id}", v.expectedWarning, res.warning)
            assertEquals("drift seconds ${v.id}", v.expectedAbsDriftSeconds, res.absDriftSeconds)
        }

        for (v in vectors.ipPrefixVectors) {
            assertEquals("ipPrefix ${v.input}", v.expected, IntegrityEngine.extractIpPrefix(v.input))
        }

        for (v in vectors.turkishCaseVectors) {
            v.expectedUpper?.let {
                assertEquals("trUpper ${v.input}", it, IntegrityEngine.turkishUppercased(v.input))
            }
            v.expectedLower?.let {
                assertEquals("trLower ${v.input}", it, IntegrityEngine.turkishLowercased(v.input))
            }
        }

        for (v in vectors.pdfFilenameVectors) {
            val kind = ReportKind.fromWire(v.kind)
            assertEquals(
                "pdfFilename ${v.city}",
                v.expected,
                IntegrityEngine.buildPdfFilename(v.city, v.dateIso, kind, v.version)
            )
        }
    }

    @Test
    fun normalizedCircleProjectsConsistentlyAcrossScreens() {
        val circle = NormalizedCircle(0.4, 0.6, 0.1)
        val compact = circle.project(412.0, 560.0)
        val fold = circle.project(1180.0, 844.0)
        assertEquals(compact.first / 412.0, fold.first / 1180.0, 0.0001)
        assertEquals(compact.second / 560.0, fold.second / 844.0, 0.0001)
        assertEquals(compact.third / 412.0, fold.third / 844.0, 0.0001)
        assertTrue(compact.third > 0.0)
    }
}
