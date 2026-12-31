package dev.kutluhangil.kirakanit.data

import dev.kutluhangil.kirakanit.core.integrity.DamageSeverity
import dev.kutluhangil.kirakanit.core.integrity.MeterKind
import dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle
import dev.kutluhangil.kirakanit.core.integrity.PartyRole
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.time.Instant
import java.time.temporal.ChronoUnit
import java.util.zip.ZipFile

class ReportRepositoryTest {
    @get:Rule val folder = TemporaryFolder()

    private val store get() = File(folder.root, "store.json")
    private val media get() = File(folder.root, "media")

    private fun repository() = ReportRepository(emptyList(), storageFile = store, mediaDir = media)

    private fun ReportRepository.newHome() = createPropertyReport(
        "Üsküdar Daire", "Kuzguncuk", "İstanbul",
        parties = listOf(PartyMember("p1", "Deniz Kaya", PartyRole.TENANT), PartyMember("p2", "İnci Işık", PartyRole.LANDLORD))
    )

    private fun ReportRepository.byId(id: String) = reports.first { it.id == id }

    private fun photo(text: String) = text.toByteArray()

    @Test
    fun jointApprovalRecordsBothPeopleAndLocks() {
        val repo = repository()
        val home = repo.newHome()
        repo.addCapturedMedia(home.id, home.rooms.first().id, "wide", photo("a"))
        val approved = requireNotNull(repo.recordJointApproval(home.id, listOf(" Deniz Kaya ", "İnci Işık")))
        assertTrue(approved.isLocked)
        assertEquals(listOf("Deniz Kaya", "İnci Işık"), approved.approvals.map { it.partyName })
        assertEquals(1, approved.approvals.map { it.decidedAtIsoUtc }.toSet().size)
        assertNull("kilitli tutanağa fotoğraf eklenemez", repo.addCapturedMedia(home.id, home.rooms.first().id, "wide", photo("b")))
        assertTrue(repository().byId(home.id).isLocked)
    }

    private val remoteApproval = ApprovalRecord("a1", "İnci Işık", "approved", null, "inci@ornek.tr", "10.0", "00", "2026-12-31T10:00:00Z")

    @Test
    fun lockedReportIgnoresAnOlderRemoteStatus() {
        val repo = repository()
        val home = repo.newHome()
        repo.addCapturedMedia(home.id, home.rooms.first().id, "wide", photo("a"))
        repo.recordJointApproval(home.id, listOf("Deniz Kaya", "İnci Işık"))
        repo.applyRemoteStatus(home.id, ReportStatus.SENT, listOf(remoteApproval))
        assertTrue(repo.byId(home.id).isLocked)
        assertEquals(2, repo.byId(home.id).approvals.size)
    }

    @Test
    fun remoteApprovalLocksOnlyTheContentThatWasSent() {
        val repo = repository()
        val home = repo.newHome()
        repo.markReportSent(home.id, "00", home.contentFingerprint())
        assertTrue(repo.isAsSent(home.id))
        repo.updateMeter(home.id, MeterKind.WATER, "42")
        assertFalse(repo.isAsSent(home.id))
        repo.applyRemoteStatus(home.id, ReportStatus.LOCKED, listOf(remoteApproval))
        assertFalse(repo.byId(home.id).isLocked)

        repo.markReportSent(home.id, "00", repo.byId(home.id).contentFingerprint())
        val reopened = repository()
        assertTrue(reopened.isAsSent(home.id))
        reopened.applyRemoteStatus(home.id, ReportStatus.LOCKED, listOf(remoteApproval))
        assertTrue(reopened.byId(home.id).isLocked)
    }

    @Test
    fun oneNameIsNotAJointApproval() {
        val repo = repository()
        val home = repo.newHome()
        repo.recordJointApproval(home.id, listOf("Deniz Kaya", "  "))
        assertFalse(repo.byId(home.id).isLocked)
    }

    @Test
    fun objectionKeepsTheReportOpen() {
        val repo = repository()
        val home = repo.newHome()
        repo.recordApproval(home.id, "İnci Işık", "disputed", "Parke çiziği eksik", ReportRepository.FACE_TO_FACE, "local-device")
        assertFalse(repo.byId(home.id).isLocked)
        assertEquals("Parke çiziği eksik", repo.byId(home.id).approvals.single().note)
    }

    @Test
    fun deletingAReportRemovesOnlyItsOwnFiles() {
        val repo = repository()
        val first = repo.newHome()
        val second = repo.newHome()
        val gone = repo.addCapturedMedia(first.id, first.rooms.first().id, "wide", photo("a"))!!.second
        val kept = repo.addCapturedMedia(second.id, second.rooms.first().id, "wide", photo("b"))!!.second
        repo.deleteReport(first.id)
        assertFalse(File(media, "${gone.id}.jpg").exists())
        assertNotNull(repo.mediaFileFor(kept))
        assertEquals(listOf(second.id), repository().reports.map { it.id })
    }

    @Test
    fun damagedStoreIsKeptAsideAndReported() {
        store.writeText("{ yarım")
        val repo = repository()
        val problem = repo.problem.value
        assertTrue(problem is StoreProblem.Recovered)
        assertEquals("{ yarım", File(folder.root, (problem as StoreProblem.Recovered).backupName).readText())
        repo.dismissProblem()
        assertNull(repo.problem.value)
    }

    @Test
    fun failedWriteIsReported() {
        File(folder.root, "dosya").writeText("x")
        val repo = ReportRepository(emptyList(), storageFile = File(folder.root, "dosya/store.json"), mediaDir = media)
        repo.newHome()
        assertEquals(StoreProblem.NotSaved, repo.problem.value)
    }

    @Test
    fun videoKeepsItsFileAndFingerprint() {
        val repo = repository()
        val home = repo.newHome()
        val source = folder.newFile("video.mp4").apply { writeText("video") }
        val (_, record) = requireNotNull(repo.addCapturedVideoFile(home.id, home.rooms.first().id, "walls", source, "ab".repeat(32)))
        assertEquals("video", record.kind)
        assertEquals("ab".repeat(32), record.sha256)
        assertEquals("video", repo.mediaFileFor(record)!!.readText())
    }

    @Test
    fun moveOutIsCreatedOnceAndUsesMoveInPhotosAsGuide() {
        val repo = repository()
        val home = repo.newHome()
        val room = home.rooms.first()
        val shot = repo.addCapturedMedia(home.id, room.id, "wide", photo("a"))!!.second
        repo.addDamage(home.id, room.id, shot.id, NormalizedCircle(0.5, 0.5, 0.1), "Çizik", DamageSeverity.SCRATCH, false)
        val moveOut = requireNotNull(repo.createMoveOutReport(home.id))
        assertEquals(moveOut.id, repo.createMoveOutReport(home.id)?.id)
        assertTrue(moveOut.allDamages.all { it.existedAtMoveIn })
        assertEquals("a", repo.ghostOverlayFile(moveOut.id, room.name, "wide")?.readText())
        assertEquals(home.id, repo.pairedMoveIn(moveOut)?.id)
    }

    @Test
    fun retentionAsksOnlyForOldMoveOuts() {
        val repo = repository()
        val home = repo.newHome()
        val moveOut = requireNotNull(repo.createMoveOutReport(home.id))
        val later = Instant.now().plus(4 * 366L, ChronoUnit.DAYS)
        assertTrue(repo.reportsPastRetention(3).isEmpty())
        assertEquals(listOf(moveOut.id), repo.reportsPastRetention(3, later).map { it.id })
        assertTrue("0 = hiç sorma", repo.reportsPastRetention(0, later).isEmpty())
        repo.deleteReportPair(moveOut.id)
        assertTrue(repo.reports.isEmpty())
    }

    @Test
    fun meterPhotoStaysLinkedWhenTheNumberChanges() {
        val repo = repository()
        val home = repo.newHome()
        repo.updateMeter(home.id, MeterKind.WATER, "120", false, "A1", "foto-1")
        repo.updateMeter(home.id, MeterKind.WATER, "125", true, "A1")
        val meter = repo.byId(home.id).meters.first { it.kind == MeterKind.WATER }
        assertEquals("125", meter.value)
        assertEquals("foto-1", meter.mediaId)
    }

    @Test
    fun newVersionLeavesTheLockedOneAlone() {
        val repo = repository()
        val home = repo.newHome()
        val shot = repo.addCapturedMedia(home.id, home.rooms.first().id, "wide", photo("a"))!!.second
        repo.recordJointApproval(home.id, listOf("Deniz Kaya", "İnci Işık"))
        val next = requireNotNull(repo.createNewVersion(home.id))
        val copy = next.rooms.first().media.single()
        assertEquals(2, next.version)
        assertNotEquals(shot.id, copy.id)
        repo.deleteMedia(next.id, next.rooms.first().id, copy.id)
        assertEquals("a", repo.mediaFileFor(shot)!!.readText())
        assertNotEquals(ReportStatus.APPROVED, repo.byId(next.id).status)
    }

    @Test
    fun archiveHoldsReportsAndPhotos() {
        val repo = repository()
        val home = repo.newHome()
        val shot = repo.addCapturedMedia(home.id, home.rooms.first().id, "wide", photo("a"))!!.second
        val target = File(folder.root, "arsiv.zip")
        repo.exportArchive(target)
        val names = ZipFile(target).use { zip -> zip.entries().asSequence().map { it.name }.toList() }
        assertTrue(names.any { it.endsWith("${shot.id}.jpg") })
        assertTrue(names.any { it.endsWith(".json") })
    }

    @Test
    fun uploadQueueSurvivesRestartAndForgetsDeletedReports() {
        val file = File(folder.root, "queue.json")
        val repo = repository()
        val home = repo.newHome()
        val shot = repo.addCapturedMedia(home.id, home.rooms.first().id, "wide", photo("a"))!!.second
        UploadQueueManager(file).enqueue(home.id, shot)
        val restarted = UploadQueueManager(file)
        assertEquals(1, restarted.pending.value)
        restarted.removeJobsForReport(home.id)
        assertEquals(0, UploadQueueManager(file).pending.value)
    }
}
