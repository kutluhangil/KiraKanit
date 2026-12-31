import XCTest

/// Takes the App Store and website pictures: the sample home from first photo to closed roof.
@MainActor
final class StoreScreenshots: XCTestCase {
    private var app = XCUIApplication()

    private struct Words {
        let language: String
        let progress, rooms, balcony, compare, approval, report: String
        let shutter, markDamage, damageTitle, cancel, close: String
        let inPerson, inPersonTitle, lock, locked: String
        let pdf, pdfTitle, startMoveOut, living: String
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testTurkish() {
        tour(Words(
            language: "tr",
            progress: "Giriş tutanağı, 7/9 alan çekildi", rooms: "Odalar", balcony: "Banyo", compare: "Karşılaştır", approval: "Onay", report: "Tutanak",
            shutter: "Fotoğraf çek", markDamage: "Son fotoğrafta hasar işaretle", damageTitle: "Hasar işaretle", cancel: "Vazgeç", close: "Kapat",
            inPerson: "Yüz yüze onayla ve kilitle", inPersonTitle: "Yüz yüze onay", lock: "Onayla ve kilitle", locked: "Çatı kapandı",
            pdf: "PDF tutanağı aç", pdfTitle: "PDF tutanak", startMoveOut: "Çıkış tutanağı başlat", living: "Salon"
        ))
    }

    func testEnglish() {
        tour(Words(
            language: "en",
            progress: "Move-in report, 7 of 9 areas captured", rooms: "Rooms", balcony: "Bathroom", compare: "Compare", approval: "Approval", report: "Report",
            shutter: "Take photo", markDamage: "Mark damage on the last photo", damageTitle: "Mark damage", cancel: "Cancel", close: "Close",
            inPerson: "Approve in person and lock", inPersonTitle: "In-person approval", lock: "Approve and lock", locked: "The roof is on",
            pdf: "Open the PDF report", pdfTitle: "PDF report", startMoveOut: "Start a move-out report", living: "Living room"
        ))
    }

    private func tour(_ words: Words) {
        app.launchArguments = [
            "--ui-testing-demo", "-AppleLanguages", "(\(words.language))", "-AppleLocale", words.language == "tr" ? "tr_TR" : "en_US"
        ]
        app.launch()
        XCTAssertTrue(app.staticTexts[words.progress].waitForExistence(timeout: 10))
        sleep(2)
        snap("\(words.language)-1-report")

        open(tab: words.rooms)
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", words.balcony)).firstMatch)
        XCTAssertTrue(button(words.shutter).waitForExistence(timeout: 5))
        sleep(1)
        snap("\(words.language)-2-capture")
        tap(button(words.shutter))
        tap(button(words.markDamage))
        XCTAssertTrue(app.navigationBars[words.damageTitle].waitForExistence(timeout: 5))
        sleep(1)
        snap("\(words.language)-3-damage")
        tap(button(words.cancel))
        XCTAssertTrue(app.navigationBars[words.damageTitle].waitForNonExistence(timeout: 5))

        open(tab: words.approval)
        tap(button(words.inPerson))
        XCTAssertTrue(app.navigationBars[words.inPersonTitle].waitForExistence(timeout: 5))
        for toggle in app.switches.allElementsBoundByIndex where toggle.frame.width > 150 {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        }
        tap(button(words.lock))
        XCTAssertTrue(app.staticTexts[words.locked].waitForExistence(timeout: 5))
        app.swipeDown()
        sleep(2)
        snap("\(words.language)-4-locked")
        tap(button(words.pdf))
        XCTAssertTrue(app.navigationBars[words.pdfTitle].waitForExistence(timeout: 15))
        sleep(3)
        snap("\(words.language)-6-pdf")
        tap(button(words.close))
        XCTAssertTrue(app.navigationBars[words.pdfTitle].waitForNonExistence(timeout: 5))

        open(tab: words.compare)
        tap(button(words.startMoveOut))
        tap(button(words.living))
        sleep(3)
        snap("\(words.language)-5-compare")
    }

    private func snap(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 6), "\(element) not found", file: file, line: line)
        for _ in 0..<6 where !element.isHittable { app.swipeUp() }
        element.tap()
    }

    /// The phone shows tabs as buttons, the wide layout as sidebar rows.
    private func open(tab: String) {
        let sidebarRow = app.cells.containing(.staticText, identifier: tab).firstMatch
        tap(button(tab).waitForExistence(timeout: 3) ? button(tab) : sidebarRow)
    }

    private func button(_ label: String) -> XCUIElement {
        app.buttons[label].firstMatch
    }
}
