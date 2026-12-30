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

        val withKiler = requireNotNull(repo.addCustomRoom(created.id, "Kiler"))
        assertEquals(10, withKiler.rooms.size)

        var latest = withKiler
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

    @Test
    fun faz4UploadQueueResumesAfterNetworkDisconnect() {
        val stateFile = java.io.File.createTempFile("kk-upload-queue-", ".json")
        stateFile.deleteOnExit()
        val m1 = MediaRecord("m1", "r1", "wide", sha256 = IntegrityEngine.sha256Hex("1".toByteArray()))
        val m2 = MediaRecord("m2", "r1", "walls", sha256 = IntegrityEngine.sha256Hex("2".toByteArray()))

        val q1 = UploadQueueManager(stateFile)
        q1.enqueue("rep-1", m1)
        q1.enqueue("rep-1", m2)

        q1.processQueue { job ->
            if (job.mediaId == "m2") Result.failure(IllegalStateException("offline"))
            else Result.success("2026-03-03T07:42:00Z")
        }
        assertEquals(1, q1.pendingCount)
        assertEquals(UploadJobState.COMPLETED, q1.jobs[0].state)
        assertEquals(UploadJobState.FAILED, q1.jobs[1].state)

        val q2 = UploadQueueManager(stateFile)
        q2.processQueue { Result.success("2026-03-03T07:45:00Z") }
        assertEquals(0, q2.pendingCount)
        assertEquals(1, q2.jobs[0].attemptCount)
        assertEquals(2, q2.jobs[1].attemptCount)
        assertEquals(UploadJobState.COMPLETED, q2.jobs[1].state)
    }

    @Test
    fun faz5ApprovedVersionLocksAndChangeOpensNewVersion() {
        val repo = ReportRepository()
        val v1 = repo.reports.first()
        val locked = repo.recordApproval(
            reportId = v1.id,
            partyName = "Mehmet Özdemir",
            decision = "approved",
            verifiedEmail = "mehmet@ornek.tr",
            ipAddress = "88.241.17.92"
        )
        assertNotNull(locked)
        assertEquals(ReportStatus.LOCKED, locked!!.status)
        assertEquals(1, locked.approvals.size)
        assertEquals("88.241", locked.approvals.first().ipPrefix)
        assertEquals("mehmet@ornek.tr", locked.approvals.first().verifiedEmail)
        // Mutating locked report must fail
        assertEquals(null, repo.addCustomRoom(v1.id, "Depo"))

        val v2 = repo.createNewVersion(v1.id)
        assertNotNull(v2)
        assertEquals(2, v2!!.version)
        assertEquals(ReportStatus.DRAFT, v2.status)
        assertNotNull(repo.addCustomRoom(v2.id, "Depo"))
    }

    @Test
    fun faz6MoveOutCarriesMoveInDamagesWithExistedFlag() {
        val repo = ReportRepository()
        val moveIn = repo.reports.first()
        val moveOut = repo.createMoveOutReport(moveIn.id)
        assertNotNull(moveOut)
        assertEquals(dev.kutluhangil.kirakanit.core.integrity.ReportKind.MOVE_OUT, moveOut!!.kind)
        assertEquals(moveIn.id, moveOut.basedOnReportId)

        val mutfakOut = moveOut.rooms.first { it.name == "Mutfak" }
        assertEquals(1, mutfakOut.damages.size)
        assertEquals(true, mutfakOut.damages.first().existedAtMoveIn)
    }

    @Test
    fun faz7EntitlementAndPdfFilenameFollowPlan() {
        val demo = InspectionReport.demoReport()
        val filename = dev.kutluhangil.kirakanit.pdf.AndroidPdfReportExporter.exportFilename(demo, "2026-03-03")
        assertEquals("KiraKanit_Istanbul_2026-03-03_giris_v1.pdf", filename)

        val free = EntitlementState()
        assertEquals(true, free.isFreeRoomCaptureAllowed(1))
        assertEquals(false, free.isFreeRoomCaptureAllowed(2))
        assertEquals(false, free.canExportOrShare(isDemoReport = false))

        val paid = free.copy(unlockedReportPack = true)
        assertEquals(true, paid.canExportOrShare(isDemoReport = false))
    }

    @Test
    fun blok3AndroidRepositoryPersistsReportsAndMediaToDisk() {
        val tmpDir = kotlin.io.path.createTempDirectory("kk-android-persist").toFile()
        try {
            val storeFile = java.io.File(tmpDir, "store.json")
            val mediaDir = java.io.File(tmpDir, "media")
            val repo1 = ReportRepository(emptyList(), storageFile = storeFile, mediaDir = mediaDir)
            val created = repo1.createPropertyReport("Üsküdar Daire", "Kuzguncuk", "İstanbul")
            val payload = "real-jpeg-bytes".toByteArray(Charsets.UTF_8)
            val captured = repo1.addCapturedMedia(created.id, created.rooms.first().id, "wide", payload)
            assertNotNull(captured)
            assertEquals(true, java.io.File(mediaDir, "${captured!!.second.id}.jpg").exists())

            val repo2 = ReportRepository(emptyList(), storageFile = storeFile, mediaDir = mediaDir)
            assertEquals(1, repo2.reports.size)
            assertEquals("Üsküdar Daire", repo2.reports.first().propertyLabel)
            assertEquals(1, repo2.reports.first().completedRoomCount)
        } finally {
            tmpDir.deleteRecursively()
        }
    }

    @Test
    fun turkeyDetailsGhostOverlayMediaDeletionAndRemoteStatusSyncWork() {
        val tmpDir = kotlin.io.path.createTempDirectory("kk-android-tr").toFile()
        try {
            val storeFile = java.io.File(tmpDir, "store.json")
            val mediaDir = java.io.File(tmpDir, "media")
            val repo = ReportRepository(emptyList(), storageFile = storeFile, mediaDir = mediaDir)
            val tr = TurkeyHandoverDetails(
                apartmentType = ApartmentType.ONE_PLUS_ONE,
                furnished = true,
                paintCondition = PaintCondition.FRESHLY_PAINTED,
                paintNote = "Beyaz",
                keys = KeyInventory(doorKeys = 3, lockChanged = true, buildingTags = 2, garageRemotes = 1, mailboxKeys = 1, siteCards = 1),
                deposit = DepositInfo(amount = "35.000", currency = "TL", paymentMethod = "IBAN / Havale"),
                duesCleared = true
            )
            val moveIn = repo.createPropertyReport(
                label = "Moda 1+1",
                addressText = "Caferağa",
                city = "İstanbul",
                turkeyDetails = tr
            )
            assertEquals(ApartmentType.ONE_PLUS_ONE.defaultRooms.size, moveIn.rooms.size)
            assertEquals(8, moveIn.keyCount)
            assertEquals(true, moveIn.fixtures.contains("Buzdolabı"))
            assertEquals(true, moveIn.turkeyDetails.pdfSummaryLines().any { it.contains("35.000 TL") })

            val salon = moveIn.rooms.first { it.name == "Salon" }
            val payload = "photo-bytes".toByteArray(Charsets.UTF_8)
            val (_, media) = repo.addCapturedMedia(moveIn.id, salon.id, "wide", payload)!!
            repo.addDamage(
                moveIn.id,
                salon.id,
                media.id,
                dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle(0.4, 0.5, 0.12),
                "Çizik",
                dev.kutluhangil.kirakanit.core.integrity.DamageSeverity.SCRATCH
            )
            val withMeter = repo.updateMeter(moveIn.id, dev.kutluhangil.kirakanit.core.integrity.MeterKind.WATER, "218", true, "ISKI-999")
            assertEquals("ISKI-999", withMeter!!.meters.first { it.kind == dev.kutluhangil.kirakanit.core.integrity.MeterKind.WATER }.subscriberNo)

            val moveOut = repo.createMoveOutReport(moveIn.id)!!
            val ghostFile = repo.ghostOverlayFile(moveOut.id, "Salon", "wide")
            assertNotNull(ghostFile)
            assertEquals(true, ghostFile!!.exists())

            val afterDelete = repo.deleteMedia(moveIn.id, salon.id, media.id)!!
            assertEquals(0, afterDelete.rooms.first { it.id == salon.id }.media.size)
            assertEquals(0, afterDelete.rooms.first { it.id == salon.id }.damages.size)

            val synced = repo.applyRemoteStatus(
                moveIn.id,
                ReportStatus.LOCKED,
                listOf(ApprovalRecord("a1", "ev@ornek.tr", "approved", null, "ev@ornek.tr", "88.241", afterDelete.manifestSha256, "2026-12-31T00:00:00Z"))
            )
            assertEquals(ReportStatus.LOCKED, synced!!.status)
            assertEquals(1, synced.approvals.size)
        } finally {
            tmpDir.deleteRecursively()
        }
    }
}
