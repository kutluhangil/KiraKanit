import Foundation
import KiraKanitCore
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
}
