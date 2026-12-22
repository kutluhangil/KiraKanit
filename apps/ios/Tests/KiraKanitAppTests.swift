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
}
