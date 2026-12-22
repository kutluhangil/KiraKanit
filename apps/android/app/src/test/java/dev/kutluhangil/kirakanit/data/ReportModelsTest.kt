package dev.kutluhangil.kirakanit.data

import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.core.integrity.IntegrityEngine
import dev.kutluhangil.kirakanit.core.integrity.PartyRole
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Test

class ReportModelsTest {
    @Test
    fun demoReportMatchesDesignArtboardCounts() {
        val report = InspectionReport.demoReport()
        assertEquals("Kadıköy daire", report.propertyLabel)
        assertEquals(9, report.totalRoomCount)
        assertEquals(7, report.completedRoomCount)
        assertEquals(ReportStatus.SENT, report.status)
        assertEquals(64, report.manifestSha256.length)
    }

    @Test
    fun faz2PropertyCreationCustomRoomAndGuidedCaptureComputesSha256() {
        val repo = ReportRepository(emptyList())
        val created = repo.createPropertyReport(
            label = "Beşiktaş Daire",
            addressText = "Sinanpaşa Mah. No:8",
            city = "İstanbul",
            floorUnit = "Kat 2 · Daire 4",
            keyCount = 3,
            parties = listOf(PartyMember("p1", "Deniz Kaya", PartyRole.TENANT))
        )
        assertEquals(9, created.rooms.size)

        val withKiler = repo.addCustomRoom(created.id, "Kiler")
        assertNotNull(withKiler)
        assertEquals(10, withKiler!!.rooms.size)

        var latest = withKiler!!
        for (room in created.rooms) {
            for (step in CaptureStep.standardSteps) {
                val payload = "android-${room.name}-${step.key}".toByteArray(Charsets.UTF_8)
                val result = repo.addCapturedMedia(created.id, room.id, step.key, payload)
                assertNotNull(result)
                assertEquals(IntegrityEngine.sha256Hex(payload), result!!.second.sha256)
                latest = result.first
            }
        }
        assertEquals(9, latest.completedRoomCount)
        assertEquals(64, latest.manifestSha256.length)
    }

    @Test
    fun faz3DamageAnnotationAndMeterOcrWorkConsistently() {
        val repo = ReportRepository()
        val demo = repo.reports.first()
        val mutfak = demo.rooms.first { it.name == "Mutfak" }
        val mediaId = mutfak.media.first().id

        val updated = repo.addDamage(
            reportId = demo.id,
            roomId = mutfak.id,
            mediaId = mediaId,
            circle = dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle(0.72, 0.28, 0.11),
            note = "Davlumbaz lambası çalışmıyor",
            severity = dev.kutluhangil.kirakanit.core.integrity.DamageSeverity.NOT_WORKING
        )
        assertNotNull(updated)
        assertEquals(2, updated!!.rooms.first { it.name == "Mutfak" }.damages.size)

        val parsed = dev.kutluhangil.kirakanit.core.integrity.MeterOcrParser.extractReading(
            listOf("DOĞALGAZ SAYACI", "001402,5 m3", "No 41")
        )
        assertEquals("001402,5", parsed)

        val withMeter = repo.updateMeter(demo.id, dev.kutluhangil.kirakanit.core.integrity.MeterKind.GAS, parsed!!, true)
        assertEquals("001402,5", withMeter!!.meters.first { it.kind == dev.kutluhangil.kirakanit.core.integrity.MeterKind.GAS }.value)
    }
}
