import XCTest

@MainActor
final class KiraKanitUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testCoreNavigationAndSheetsRenderCleanly() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing-demo"]
        app.launch()

        // Core demo property and progress card appear cleanly
        XCTAssertTrue(app.staticTexts["Kadıköy daire"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["7/9 alan çekildi"].exists)

        // Open Damages & Meters sheet
        let metersButton = app.buttons["Hasar & Sayaç"]
        if metersButton.waitForExistence(timeout: 3) {
            metersButton.tap()
            XCTAssertTrue(app.navigationBars["Hasar ve Sayaçlar"].waitForExistence(timeout: 5))
            app.buttons["Kapat"].tap()
        }

        // Open Dual Approval & Lock sheet
        let shareButton = app.buttons["Karşı tarafa gönder"]
        if shareButton.waitForExistence(timeout: 3) {
            shareButton.tap()
            XCTAssertTrue(app.navigationBars["Çift Onay ve Kilit"].waitForExistence(timeout: 5))
            app.buttons["Kapat"].tap()
        }

        // Open New Property Form
        let addButton = app.buttons["Yeni mülk ekle"]
        if addButton.waitForExistence(timeout: 3) {
            addButton.tap()
            XCTAssertTrue(app.navigationBars["Yeni Giriş Tutanağı"].waitForExistence(timeout: 5))
            app.buttons["Vazgeç"].tap()
        }
    }
}
