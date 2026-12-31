import Foundation
import KiraKanitCore
import PDFKit
import XCTest
@testable import KiraKanit

@MainActor
final class KiraKanitAppTests: XCTestCase {
    func testDemoReportMatchesDesignArtboardCounts() {
        let store = KiraKanitStore(storageURL: nil, loadDemoIfEmpty: true)
        guard let report = store.activeReport else {
            return XCTFail("Expected demo report")
        }
        XCTAssertEqual(report.propertyLabel, "Kadıköy daire")
        XCTAssertEqual(report.totalRoomCount, 9)
        XCTAssertEqual(report.completedRoomCount, 7)
        XCTAssertEqual(report.status, .sent)
        XCTAssertNotNil(report.manifestSha256)
        XCTAssertEqual(report.manifestSha256?.count, 64)
    }

    func testStorePersistenceRoundTrip() throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("kirakanit-test-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tmp) }

        let store1 = KiraKanitStore(storageURL: tmp, loadDemoIfEmpty: true)
        store1.save()

        let store2 = KiraKanitStore(storageURL: tmp, loadDemoIfEmpty: false)
        XCTAssertEqual(store2.reports.count, 1)
        XCTAssertEqual(store2.activeReport?.propertyLabel, "Kadıköy daire")
    }

    func testFaz2NineRoomGuidedCaptureUpdatesSha256AndManifest() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("kk-faz2-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let store = KiraKanitStore(storageURL: tmpDir.appendingPathComponent("store.json"), loadDemoIfEmpty: false)
        let report = store.createPropertyReport(
            label: "Beşiktaş Daire",
            addressText: "Sinanpaşa Mah. No:8",
            city: "İstanbul",
            floorUnit: "Kat 2 · Daire 4",
            keyCount: 3,
            parties: [
                PartyMember(name: "Deniz Kaya", role: .tenant, contactHint: "deniz@ornek.tr"),
                PartyMember(name: "Kemal Aydın", role: .landlord, contactHint: "kemal@ornek.tr")
            ],
            fixtures: ["Kombi", "Klima"]
        )
        XCTAssertEqual(report.rooms.count, 9)

        let custom = store.addCustomRoom(reportId: report.id, name: "Kiler")
        XCTAssertNotNil(custom)
        XCTAssertEqual(store.activeReport?.rooms.count, 10)

        // Capture all 6 guided steps across 9 default rooms (54 photos total)
        let start = Date()
        for room in report.rooms {
            for (idx, step) in CaptureStep.standardSteps.enumerated() {
                let bytes = Data("photo-\(room.name)-\(step.key)-\(idx)".utf8)
                let rec = store.addCapturedMedia(reportId: report.id, roomId: room.id, stepKey: step.key, rawBytes: bytes)
                XCTAssertNotNil(rec)
                XCTAssertEqual(rec?.sha256, IntegrityEngine.sha256Hex(data: bytes))
            }
        }
        let elapsed = Date().timeIntervalSince(start)
        XCTAssertLessThan(elapsed, 10.0)
        XCTAssertEqual(store.activeReport?.completedRoomCount, 9)
        XCTAssertEqual(store.activeReport?.manifestSha256?.count, 64)
    }

    func testFaz3DamageAnnotationAndMeterOcrExtraction() {
        let store = KiraKanitStore(storageURL: nil, loadDemoIfEmpty: true)
        guard let report = store.activeReport,
              let mutfak = report.rooms.first(where: { $0.name == "Mutfak" }),
              let firstMedia = mutfak.media.first else {
            return XCTFail("Expected Mutfak media")
        }

        let circle = NormalizedCircle(centerX: 0.72, centerY: 0.28, radius: 0.11)
        let added = store.addDamage(
            reportId: report.id,
            roomId: mutfak.id,
            mediaId: firstMedia.id,
            circle: circle,
            note: "Davlumbaz lambası çalışmıyor",
            severity: .notWorking,
            existedAtMoveIn: false
        )
        XCTAssertNotNil(added)
        XCTAssertEqual(added?.circle, circle)

        // Verify normalized projection consistency across phone & iPhone Duo inner screen
        let phone = circle.project(width: 390, height: 520)
        let duo = circle.project(width: 1180, height: 844)
        XCTAssertEqual(phone.x / 390, duo.x / 1180, accuracy: 0.0001)
        XCTAssertEqual(phone.y / 520, duo.y / 844, accuracy: 0.0001)

        // Verify Meter OCR parser
        let parsed = MeterOcrExtractor.extractReading(from: ["ELEKTRİK SAYACI", "T1: 14820.4 kWh", "Seri 92"])
        XCTAssertEqual(parsed, "14820.4")
        store.updateMeter(reportId: report.id, kind: .electric, value: parsed ?? "", ocrConfirmed: true)
        XCTAssertEqual(store.activeReport?.meters.first(where: { $0.kind == .electric })?.value, "14820.4")
    }

    func testFaz4UploadQueueResumesAfterDisconnect() async throws {
        let stateFile = FileManager.default.temporaryDirectory.appendingPathComponent("upload-queue-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: stateFile) }

        let m1 = MediaRecord(id: "m1", roomId: "r1", stepKey: "wide", localFilename: "m1.jpg", sha256: IntegrityEngine.sha256Hex(data: Data("1".utf8)))
        let m2 = MediaRecord(id: "m2", roomId: "r1", stepKey: "walls", localFilename: "m2.jpg", sha256: IntegrityEngine.sha256Hex(data: Data("2".utf8)))

        let queue1 = UploadQueueManager(stateURL: stateFile)
        queue1.enqueue(reportId: "rep-1", media: m1)
        queue1.enqueue(reportId: "rep-1", media: m2)

        // First attempt: m1 succeeds, m2 fails due to simulated network drop
        struct FlakyTransport: MediaUploadTransport {
            let failMediaId: String?
            func upload(job: UploadJob) async throws -> Date {
                if job.mediaId == failMediaId {
                    throw URLError(.networkConnectionLost)
                }
                return Date()
            }
        }

        await queue1.processQueue(using: FlakyTransport(failMediaId: "m2"))
        XCTAssertEqual(queue1.pendingCount, 1)
        XCTAssertEqual(queue1.jobs[0].state, .completed)
        XCTAssertEqual(queue1.jobs[1].state, .failed)

        // Reload queue from disk after app restart / reconnect and resume
        let queue2 = UploadQueueManager(stateURL: stateFile)
        await queue2.processQueue(using: FlakyTransport(failMediaId: nil))
        XCTAssertEqual(queue2.pendingCount, 0)
        XCTAssertEqual(queue2.jobs[0].attemptCount, 1, "Already completed media must not re-upload")
        XCTAssertEqual(queue2.jobs[1].attemptCount, 2, "Failed media retries and succeeds")
        XCTAssertEqual(queue2.jobs[1].state, .completed)
    }

    func testFaz5LockedReportCannotBeMutatedAndOpensNewVersion() {
        let store = KiraKanitStore(storageURL: nil, loadDemoIfEmpty: true)
        guard let report = store.activeReport, let firstRoom = report.rooms.first else {
            return XCTFail("Expected demo report")
        }

        let approval = store.recordApproval(
            reportId: report.id,
            partyName: "Mehmet Özdemir",
            decision: "approved",
            verifiedEmail: "MEHMET@ornek.tr",
            ipAddress: "88.241.17.92"
        )
        XCTAssertNotNil(approval)
        XCTAssertEqual(approval?.ipPrefix, "88.241")
        XCTAssertEqual(approval?.verifiedEmail, "mehmet@ornek.tr")
        XCTAssertEqual(store.activeReport?.status, .locked)

        // Mutations on a locked report MUST be rejected
        XCTAssertNil(store.addCustomRoom(reportId: report.id, name: "Depo"))
        XCTAssertNil(store.addCapturedMedia(reportId: report.id, roomId: firstRoom.id, stepKey: "wide", rawBytes: Data("x".utf8)))

        // Opening a new version preserves v1 locked and creates editable v2 draft
        let v2 = store.createNewVersion(fromReportId: report.id)
        XCTAssertNotNil(v2)
        XCTAssertEqual(v2?.version, 2)
        XCTAssertEqual(v2?.status, .draft)
        XCTAssertEqual(store.reports.count, 2)
        XCTAssertEqual(store.reports.first(where: { $0.id == report.id })?.status, .locked)
        XCTAssertNotNil(store.addCustomRoom(reportId: v2!.id, name: "Depo"))
    }

    func testFaz6MoveOutCarriesMoveInDamagesWithExistedBadge() {
        let store = KiraKanitStore(storageURL: nil, loadDemoIfEmpty: true)
        guard let moveIn = store.activeReport else { return XCTFail("Expected demo report") }
        let moveOut = store.createMoveOutReport(fromMoveInId: moveIn.id)
        XCTAssertNotNil(moveOut)
        XCTAssertEqual(moveOut?.kind, .moveOut)
        XCTAssertEqual(moveOut?.basedOnReportId, moveIn.id)

        let mutfakOut = moveOut?.rooms.first(where: { $0.name == "Mutfak" })
        XCTAssertEqual(mutfakOut?.damages.count, 1)
        XCTAssertEqual(mutfakOut?.damages.first?.existedAtMoveIn, true, "Move-in damage must carry existedAtMoveIn = true")
    }

    func testFaz7PdfExportScreenReaderReadableAndEntitlementRules() throws {
        let store = KiraKanitStore(storageURL: nil, loadDemoIfEmpty: true)
        guard let report = store.activeReport else { return XCTFail("Expected demo report") }

        let built = ReportPdfBuilder.buildPdf(for: report, store: store)
        XCTAssertTrue(built.filename.hasPrefix("KiraKanit_Istanbul_"))
        XCTAssertTrue(built.filename.hasSuffix("_giris_v1.pdf"))

        let doc = try XCTUnwrap(PDFDocument(data: built.data))
        let text = doc.string ?? ""
        XCTAssertTrue(text.contains("Kadıköy daire"), "Screen reader text must include property label")
        XCTAssertTrue(text.contains(report.manifestSha256 ?? ""), "Screen reader text must include manifest SHA-256")
        XCTAssertTrue(text.contains("Hukuki Sınır"), "Screen reader text must include legal boundary notice")

        let purchases = PurchaseManager()
        XCTAssertTrue(purchases.isFreeRoomCaptureAllowed(currentCompletedRooms: 1))
        XCTAssertFalse(purchases.isFreeRoomCaptureAllowed(currentCompletedRooms: 2))
        XCTAssertFalse(purchases.canExportOrShare(isDemoReport: false))
        purchases.applyEntitlement(productId: KiraKanitProductId.reportPack)
        XCTAssertTrue(purchases.canExportOrShare(isDemoReport: false))
    }

    func testTurkeyFeaturesRoomGalleryGhostOverlayAndPdfVerificationUrl() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("kk-tr-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let store = KiraKanitStore(storageURL: tmpDir.appendingPathComponent("store.json"), loadDemoIfEmpty: false)
        let tr = TurkeyHandoverDetails(
            apartmentType: .onePlusOne,
            furnished: true,
            paintCondition: .freshlyPainted,
            paintNote: "Silinebilir beyaz",
            keys: KeyInventory(doorKeys: 3, lockChanged: true, buildingTags: 2, garageRemotes: 1, mailboxKeys: 1, siteCards: 1),
            deposit: DepositInfo(amount: "35.000", currency: "TL", paymentMethod: "IBAN / Havale"),
            duesCleared: true
        )
        let moveIn = store.createPropertyReport(
            label: "Moda 1+1",
            addressText: "Caferağa Mah.",
            city: "İstanbul",
            floorUnit: "Kat 1",
            keyCount: tr.keys.totalCount,
            parties: [PartyMember(name: "Ali", role: .tenant)],
            fixtures: InspectionReport.defaultFixtures(furnished: true),
            turkeyDetails: tr
        )
        XCTAssertEqual(moveIn.rooms.count, ApartmentType.onePlusOne.defaultRoomNames.count)
        XCTAssertEqual(moveIn.keyCount, 8)
        XCTAssertTrue(moveIn.fixtures.contains("Buzdolabı"))

        let salon = try XCTUnwrap(moveIn.rooms.first(where: { $0.name == "Salon" }))
        let jpeg = PdfReportGenerator.makeSyntheticJpeg(width: 400, height: 300, seed: 42, quality: 0.7)
        let media = try XCTUnwrap(store.addCapturedMedia(reportId: moveIn.id, roomId: salon.id, stepKey: "wide", rawBytes: jpeg))
        let dmg = try XCTUnwrap(store.addDamage(reportId: moveIn.id, roomId: salon.id, mediaId: media.id, circle: NormalizedCircle(centerX: 0.4, centerY: 0.5, radius: 0.12), note: "Çizik", severity: .scratch))

        store.updateDamage(reportId: moveIn.id, roomId: salon.id, damageId: dmg.id, note: "Derin çizik", severity: .broken, existedAtMoveIn: true)
        XCTAssertEqual(store.activeReport?.rooms.first(where: { $0.id == salon.id })?.damages.first?.note, "Derin çizik")

        store.updateMeter(reportId: moveIn.id, kind: .water, value: "218", subscriberNo: "ISKI-999", ocrConfirmed: true)
        XCTAssertEqual(store.activeReport?.meters.first(where: { $0.kind == .water })?.subscriberNo, "ISKI-999")

        // Verify PDF includes Turkey summary, subscriber no, wet-signature block, and verification URL
        let built = ReportPdfBuilder.buildPdf(for: try XCTUnwrap(store.activeReport), store: store)
        let doc = try XCTUnwrap(PDFDocument(data: built.data))
        let text = doc.string ?? ""
        XCTAssertTrue(text.contains("ISKI-999"))
        XCTAssertTrue(text.contains("35.000 TL"))
        XCTAssertTrue(text.contains("/dogrula/"))
        XCTAssertTrue(text.contains("Islak İmza"))

        // Move-out report provides 30% ghost overlay bytes from move-in for matching room & step
        let moveOut = try XCTUnwrap(store.createMoveOutReport(fromMoveInId: moveIn.id))
        let ghost = store.ghostOverlayData(forMoveOutReportId: moveOut.id, roomName: "Salon", stepKey: "wide")
        XCTAssertEqual(ghost, jpeg)

        // Delete media cleans up associated damages in draft
        store.deleteMedia(reportId: moveIn.id, roomId: salon.id, mediaId: media.id)
        let updatedMoveIn = try XCTUnwrap(store.reports.first(where: { $0.id == moveIn.id }))
        XCTAssertTrue(updatedMoveIn.rooms.first(where: { $0.id == salon.id })?.media.isEmpty ?? false)
        XCTAssertTrue(updatedMoveIn.rooms.first(where: { $0.id == salon.id })?.damages.isEmpty ?? false)
    }

    func testProductionEdgeCasesCorruptJsonVersionIsolationAndUploadRecovery() async throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("kk-edge-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        // 1. Corrupt JSON must be backed up and NOT silently replaced with fake demo data
        let corruptURL = tmpDir.appendingPathComponent("store-corrupt.json")
        try Data("{corrupt-json".utf8).write(to: corruptURL)
        let recoveredStore = KiraKanitStore(storageURL: corruptURL, loadDemoIfEmpty: true)
        XCTAssertTrue(recoveredStore.reports.isEmpty)
        XCTAssertNotNil(recoveredStore.recoveryErrorMessage)
        let dirItems = try FileManager.default.contentsOfDirectory(atPath: tmpDir.path)
        XCTAssertTrue(dirItems.contains(where: { $0.hasPrefix("kirakanit-store-corrupt-") }))

        // 2. deleteAllLocalData() must NOT resurrect fake demo report on relaunch
        let cleanURL = tmpDir.appendingPathComponent("store-clean.json")
        let s1 = KiraKanitStore(storageURL: cleanURL, loadDemoIfEmpty: true)
        s1.deleteAllLocalData()
        let s2 = KiraKanitStore(storageURL: cleanURL, loadDemoIfEmpty: true)
        XCTAssertTrue(s2.reports.isEmpty, "Deleting all data must not resurrect demo report")

        // 3. createNewVersion must clone with NEW IDs and separate media files so deleting in v2 preserves locked v1
        let vStore = KiraKanitStore(storageURL: tmpDir.appendingPathComponent("store-ver.json"), loadDemoIfEmpty: false)
        let v1 = vStore.createPropertyReport(
            label: "Şişli Daire",
            addressText: "Halaskargazi",
            city: "İstanbul",
            floorUnit: "Kat 4",
            keyCount: 2,
            parties: [PartyMember(name: "Ayşe", role: .tenant)],
            fixtures: ["Kombi"]
        )
        let v1Salon = try XCTUnwrap(v1.rooms.first(where: { $0.name == "Salon" }))
        let jpeg = PdfReportGenerator.makeSyntheticJpeg(width: 400, height: 300, seed: 77, quality: 0.7)
        let v1Media = try XCTUnwrap(vStore.addCapturedMedia(reportId: v1.id, roomId: v1Salon.id, stepKey: "wide", rawBytes: jpeg))
        vStore.recordApproval(reportId: v1.id, partyName: "Ev Sahibi", decision: "approved", verifiedEmail: "ev@ornek.tr", ipAddress: "88.241.1.1")

        let v2 = try XCTUnwrap(vStore.createNewVersion(fromReportId: v1.id))
        let v2Salon = try XCTUnwrap(v2.rooms.first(where: { $0.name == "Salon" }))
        let v2Media = try XCTUnwrap(v2Salon.media.first)
        XCTAssertNotEqual(v2Salon.id, v1Salon.id)
        XCTAssertNotEqual(v2Media.id, v1Media.id)
        XCTAssertNotEqual(v2Media.localFilename, v1Media.localFilename)

        vStore.deleteMedia(reportId: v2.id, roomId: v2Salon.id, mediaId: v2Media.id)
        XCTAssertNotNil(vStore.loadMediaData(filename: v1Media.localFilename), "Deleting media in v2 must NOT remove locked v1's file")

        // 4. UploadQueueManager recovers stuck .uploading jobs after crash & survives clearAll mid-flight
        let qURL = tmpDir.appendingPathComponent("queue.json")
        let stuckJob = UploadJob(reportId: "r1", mediaId: "m1", localFilename: "m1.jpg", sha256: String(repeating: "a", count: 64), state: .uploading)
        try JSONEncoder().encode([stuckJob]).write(to: qURL)
        let recoveredQueue = UploadQueueManager(stateURL: qURL)
        XCTAssertEqual(recoveredQueue.jobs.first?.state, .pending, "Stuck .uploading job must reset to .pending on init")

        struct SlowTransport: MediaUploadTransport {
            func upload(job: UploadJob) async throws -> Date {
                try await Task.sleep(nanoseconds: 50_000_000)
                return Date()
            }
        }
        let task = Task { await recoveredQueue.processQueue(using: SlowTransport()) }
        try await Task.sleep(nanoseconds: 10_000_000)
        recoveredQueue.clearAll() // Must NOT crash with index out of range when processQueue resumes
        await task.value
        XCTAssertTrue(recoveredQueue.jobs.isEmpty)

        // 5. Email validation edge cases
        XCTAssertFalse(EmailValidation.isValid("@"))
        XCTAssertFalse(EmailValidation.isValid("a@b"))
        XCTAssertFalse(EmailValidation.isValid("test user@example.com"))
        XCTAssertTrue(EmailValidation.isValid("kiraci@kutluhangil.dev"))
    }

    func testDemoMoveOutShowsNewDamageAndStaysDemo() throws {
        let store = KiraKanitStore(storageURL: nil, loadDemoIfEmpty: true)
        let moveIn = try XCTUnwrap(store.activeReport)
        let moveOut = try XCTUnwrap(store.createMoveOutReport(fromMoveInId: moveIn.id))
        XCTAssertTrue(moveOut.isDemo)
        let salon = try XCTUnwrap(store.activeReport?.rooms.first { $0.name == "Salon" })
        XCTAssertEqual(salon.damages.filter { !$0.existedAtMoveIn }.count, 1)
        XCTAssertEqual(store.pairedMoveInReport(for: moveOut)?.id, moveIn.id)
        let next = try XCTUnwrap(store.createNewVersion(fromReportId: moveIn.id))
        XCTAssertTrue(next.isDemo, "A new version of the sample must not become a real report")
    }

    func testJointApprovalNeedsBothNames() {
        let store = KiraKanitStore(storageURL: nil, loadDemoIfEmpty: true)
        XCTAssertFalse(store.recordJointApproval(reportId: InspectionReport.demoId, partyNames: ["Ayşe Yılmaz", " "]))
        XCTAssertNotEqual(store.activeReport?.status, .locked)
        XCTAssertTrue(store.recordJointApproval(reportId: InspectionReport.demoId, partyNames: ["Ayşe Yılmaz", "Mehmet Özdemir"]))
        XCTAssertEqual(store.activeReport?.status, .locked)
        XCTAssertEqual(Set(store.activeReport?.approvals.map(\.manifestSha256) ?? []).count, 1)
    }

    func testPhotoThatCannotBeWrittenLeavesNoRecord() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = KiraKanitStore(storageURL: folder.appendingPathComponent("store.json"), loadDemoIfEmpty: true)
        let report = try XCTUnwrap(store.activeReport)
        let room = try XCTUnwrap(report.rooms.first { !$0.isCompleted })
        let media = store.mediaDirectoryURL
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: media.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: media.path) }
        XCTAssertNil(store.addCapturedMedia(reportId: report.id, roomId: room.id, stepKey: "wide", rawBytes: Data("x".utf8)))
        XCTAssertEqual(store.activeReport?.rooms.first { $0.id == room.id }?.media.count, 0)
    }

    func testDeletingMeterPhotoClearsItsLink() throws {
        let store = KiraKanitStore(storageURL: nil, loadDemoIfEmpty: true)
        let report = try XCTUnwrap(store.activeReport)
        let room = try XCTUnwrap(report.rooms.first(where: \.isMetersArea))
        let media = try XCTUnwrap(store.addCapturedMedia(reportId: report.id, roomId: room.id, stepKey: "wide", rawBytes: Data("meter".utf8)))
        store.updateMeter(reportId: report.id, kind: .water, value: "42", mediaId: media.id, ocrConfirmed: true)
        XCTAssertEqual(store.activeReport?.meters.first { $0.kind == .water }?.mediaId, media.id)
        store.deleteMedia(reportId: report.id, roomId: room.id, mediaId: media.id)
        XCTAssertNil(store.activeReport?.meters.first { $0.kind == .water }?.mediaId)
    }

    func testRetentionAsksOnlyAfterTheChosenYears() throws {
        let store = KiraKanitStore(storageURL: nil, loadDemoIfEmpty: false)
        store.createPropertyReport(label: "Ev", addressText: "", city: "", floorUnit: "", keyCount: 1, parties: [], fixtures: [], turkeyDetails: TurkeyHandoverDetails())
        let moveIn = try XCTUnwrap(store.activeReport)
        let moveOut = try XCTUnwrap(store.createMoveOutReport(fromMoveInId: moveIn.id))
        let later = try XCTUnwrap(Calendar.current.date(byAdding: .day, value: 3 * 366 + 1, to: Date()))
        XCTAssertTrue(store.reportsPastRetention(years: 3).isEmpty)
        XCTAssertEqual(store.reportsPastRetention(years: 3, now: later).map(\.id), [moveOut.id])
        XCTAssertTrue(store.reportsPastRetention(years: 0, now: later).isEmpty)
        store.deleteReportPair(moveOutId: moveOut.id)
        XCTAssertTrue(store.reports.isEmpty)
    }

    func testExportArchiveIsAZip() throws {
        let store = KiraKanitStore(storageURL: nil, loadDemoIfEmpty: true)
        let url = try store.exportArchive()
        XCTAssertEqual(try Data(contentsOf: url).prefix(2), Data("PK".utf8))
    }

    private func remoteApproval() -> ApprovalRecord {
        ApprovalRecord(partyName: "İnci Işık", decision: "approved", verifiedEmail: "inci@ornek.tr", ipPrefix: "10.0", manifestSha256: "00")
    }

    func testRemoteApprovalLocksOnlyTheContentThatWasSent() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("kk-sent-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let store = KiraKanitStore(storageURL: file, loadDemoIfEmpty: false)
        store.createPropertyReport(label: "Ev", addressText: "", city: "", floorUnit: "", keyCount: 1, parties: [], fixtures: [], turkeyDetails: TurkeyHandoverDetails())
        let id = try XCTUnwrap(store.activeReport?.id)
        store.markReportSent(reportId: id, manifestSha256: "00", sentContent: try XCTUnwrap(store.activeReport).contentFingerprint())
        store.updateMeter(reportId: id, kind: .water, value: "42", mediaId: nil, ocrConfirmed: true)
        XCTAssertFalse(store.applyRemoteStatus(reportId: id, status: .locked, lockedAt: Date(), approvals: [remoteApproval()]))
        XCTAssertNotEqual(store.activeReport?.status, .locked)

        store.markReportSent(reportId: id, manifestSha256: "00", sentContent: try XCTUnwrap(store.activeReport).contentFingerprint())
        let reopened = KiraKanitStore(storageURL: file, loadDemoIfEmpty: false)
        XCTAssertTrue(reopened.applyRemoteStatus(reportId: id, status: .locked, lockedAt: Date(), approvals: [remoteApproval()]))
        XCTAssertEqual(reopened.reports.first?.status, .locked)

        XCTAssertTrue(reopened.applyRemoteStatus(reportId: id, status: .sent, lockedAt: nil, approvals: []))
        XCTAssertEqual(reopened.reports.first?.status, .locked)
        XCTAssertEqual(reopened.reports.first?.approvals.count, 1)
    }
}
