import XCTest

/// Walks through every main screen of the sample report and keeps a picture of each one.
@MainActor
final class KiraKanitUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(language: String = "tr", arguments: [String] = ["--ui-testing-demo"]) {
        app = XCUIApplication()
        app.launchArguments = arguments + ["-AppleLanguages", "(\(language))", "-AppleLocale", language == "tr" ? "tr_TR" : "en_US"]
        app.launch()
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

    /// Waits until the sheet is gone; a tap during the closing animation would be lost.
    private func close(_ label: String, sheet: String) {
        tap(button(label))
        XCTAssertTrue(app.navigationBars[sheet].waitForNonExistence(timeout: 5))
    }

    /// The phone shows tabs as buttons, the wide layout as sidebar rows.
    private func open(tab: String) {
        let sidebarRow = app.cells.containing(.staticText, identifier: tab).firstMatch
        tap(button(tab).waitForExistence(timeout: 3) ? button(tab) : sidebarRow)
    }

    private func button(_ label: String) -> XCUIElement {
        app.buttons[label].firstMatch
    }

    func testTurkishTour() {
        launch()
        XCTAssertTrue(app.staticTexts["Giriş tutanağı, 7/9 alan çekildi"].waitForExistence(timeout: 10))
        sleep(2)
        snap("tr-1-tutanak")
        tap(button("Yeni tutanak"))
        XCTAssertTrue(app.navigationBars["Yeni giriş tutanağı"].waitForExistence(timeout: 5))
        close("Vazgeç", sheet: "Yeni giriş tutanağı")
        tap(button("Kadıköy daire, tutanak değiştir"))
        tap(button("Bu tutanağı sil"))
        XCTAssertTrue(app.staticTexts["Tutanak silinsin mi?"].waitForExistence(timeout: 5))
        tap(button("Vazgeç"))

        open(tab: "Odalar")
        XCTAssertTrue(app.staticTexts["Hasar ve sayaçlar"].waitForExistence(timeout: 5))
        sleep(1)
        snap("tr-2-odalar")
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hasar ve sayaçlar'")).firstMatch)
        XCTAssertTrue(app.navigationBars["Hasar ve sayaçlar"].waitForExistence(timeout: 5))
        snap("tr-3-hasar-sayac")
        close("Kapat", sheet: "Hasar ve sayaçlar")
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Teslim ve depozito'")).firstMatch)
        XCTAssertTrue(app.navigationBars["Teslim ve depozito"].waitForExistence(timeout: 5))
        snap("tr-4-teslim")
        close("Vazgeç", sheet: "Teslim ve depozito")
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Oda ekle'")).firstMatch)
        XCTAssertTrue(app.textFields["Oda adı"].waitForExistence(timeout: 5))
        app.typeText("Kiler")
        snap("tr-12-oda-ekle")
        tap(button("Ekle"))
        XCTAssertTrue(app.textFields["Oda adı"].waitForNonExistence(timeout: 5))
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Mutfak'")).firstMatch)
        XCTAssertTrue(app.navigationBars["Mutfak"].waitForExistence(timeout: 5))
        sleep(1)
        snap("tr-5-oda")
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Tezgâh sol'")).firstMatch)
        XCTAssertTrue(app.navigationBars["Hasar notunu düzenle"].waitForExistence(timeout: 5))
        close("Vazgeç", sheet: "Hasar notunu düzenle")
        close("Kapat", sheet: "Mutfak")

    }

    func testTurkishApprovalTour() {
        launch()
        XCTAssertTrue(app.staticTexts["Kadıköy daire"].firstMatch.waitForExistence(timeout: 10) || app.buttons["Kadıköy daire, tutanak değiştir"].exists)
        sleep(2)
        snap("tr-13-genis")
        open(tab: "Karşılaştır")
        tap(button("Çıkış tutanağı başlat"))
        tap(button("Salon"))
        sleep(3)
        snap("tr-6-karsilastir")

        open(tab: "Onay")
        XCTAssertTrue(app.staticTexts["Çatıyı birlikte kapatın"].waitForExistence(timeout: 5))
        sleep(1)
        snap("tr-7-onay")
        tap(button("PDF tutanağı aç"))
        XCTAssertTrue(app.navigationBars["PDF tutanak"].waitForExistence(timeout: 15))
        sleep(3)
        snap("tr-8-pdf")
        close("Kapat", sheet: "PDF tutanak")
        tap(button("Onay bağlantısı gönder"))
        XCTAssertTrue(app.navigationBars["Onay bağlantısı"].waitForExistence(timeout: 5))
        snap("tr-9-baglanti")
        close("Kapat", sheet: "Onay bağlantısı")
        tap(button("Yüz yüze onayla ve kilitle"))
        XCTAssertTrue(app.navigationBars["Yüz yüze onay"].waitForExistence(timeout: 5))
        snap("tr-10-yuzyuze")
        for toggle in app.switches.allElementsBoundByIndex where toggle.frame.width > 150 {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        }
        tap(button("Onayla ve kilitle"))
        XCTAssertTrue(app.staticTexts["Çatı kapandı"].waitForExistence(timeout: 5))
        app.swipeDown()
        sleep(2)
        snap("tr-11-kilitli")
    }

    func testEnglishTour() {
        launch(language: "en")
        XCTAssertTrue(app.staticTexts["Move-in report, 7 of 9 areas captured"].waitForExistence(timeout: 10))
        sleep(2)
        snap("en-1-report")
        open(tab: "Rooms")
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bathroom'")).firstMatch)
        XCTAssertTrue(app.buttons["Take photo"].waitForExistence(timeout: 5))
        sleep(1)
        snap("en-2-capture")
        tap(button("Take photo"))
        tap(button("Mark damage on the last photo"))
        XCTAssertTrue(app.navigationBars["Mark damage"].waitForExistence(timeout: 5))
        sleep(1)
        snap("en-3-damage")
        close("Cancel", sheet: "Mark damage")
        open(tab: "Report")
        XCTAssertTrue(app.staticTexts["Move-in report, 8 of 9 areas captured"].waitForExistence(timeout: 5))
        tap(button("New report"))
        XCTAssertTrue(app.navigationBars["New move-in report"].waitForExistence(timeout: 5))
        snap("en-4-new")
        close("Cancel", sheet: "New move-in report")
        tap(button("Settings"))
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        sleep(1)
        snap("en-5-settings")
        tap(button("Delete records on this device"))
        XCTAssertTrue(app.staticTexts["Delete the records?"].waitForExistence(timeout: 5))
        tap(button("Cancel"))
        tap(button("Report Pack"))
        XCTAssertTrue(app.staticTexts["Build the whole home"].waitForExistence(timeout: 5))
        sleep(2)
        snap("en-6-paywall")
    }

    func testFirstRunCreatesAReport() {
        launch(language: "en", arguments: ["--ui-testing-empty"])
        XCTAssertTrue(app.buttons["Start a move-in report"].waitForExistence(timeout: 10))
        sleep(2)
        snap("en-7-welcome")
        tap(button("Start a move-in report"))
        tap(app.textFields["Short name (e.g. Kadıköy flat)"])
        app.typeText("Test home")
        tap(button("Create"))
        XCTAssertTrue(app.staticTexts["Move-in report, 0 of 9 areas captured"].waitForExistence(timeout: 5))
        sleep(1)
        snap("en-8-first")
    }

    func testDarkTourWithLargeText() {
        launch(arguments: ["--ui-testing-demo", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = .light }
        XCTAssertTrue(app.staticTexts["Giriş tutanağı, 7/9 alan çekildi"].waitForExistence(timeout: 10))
        sleep(2)
        snap("tr-14-koyu-tutanak")
        open(tab: "Odalar")
        sleep(1)
        snap("tr-15-koyu-odalar")
        open(tab: "Karşılaştır")
        sleep(1)
        snap("tr-16-koyu-karsilastir")
        open(tab: "Onay")
        sleep(1)
        snap("tr-17-koyu-onay")
    }
}
