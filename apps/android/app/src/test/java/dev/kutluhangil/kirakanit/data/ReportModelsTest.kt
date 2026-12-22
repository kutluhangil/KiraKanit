package dev.kutluhangil.kirakanit.data

import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import org.junit.Assert.assertEquals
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
}
