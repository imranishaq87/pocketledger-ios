import XCTest

/// Pictures of every screen for review on a given device. Skipped unless asked for:
/// `TEST_RUNNER_SCREEN_TOUR=1 xcodebuild test -only-testing:PocketLedgerUITests/ScreenTourTests …`
final class ScreenTourTests: XCTestCase {
    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SCREEN_TOUR"] != nil, "Set TEST_RUNNER_SCREEN_TOUR")
        continueAfterFailure = false
    }

    @MainActor
    func testPortrait() {
        tour(name: "portrait", orientation: .portrait, appearance: "light", textSize: nil)
    }

    @MainActor
    func testDark() {
        tour(name: "dark", orientation: .portrait, appearance: "dark", textSize: nil)
    }

    @MainActor
    func testLandscape() {
        tour(name: "landscape", orientation: .landscapeLeft, appearance: "light", textSize: nil)
    }

    @MainActor
    func testLargestText() {
        tour(
            name: "largest",
            orientation: .portrait,
            appearance: "light",
            textSize: "UICTContentSizeCategoryAccessibilityXXXL"
        )
    }

    @MainActor
    private func tour(name: String, orientation: UIDeviceOrientation, appearance: String, textSize: String?) {
        XCUIDevice.shared.orientation = orientation
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchArguments = [
            "-ledger-in-memory", "-ledger-sample", "-ledger-now", "2026-12-24T07:00:00Z",
            "-appearance", appearance, "-ApplePersistenceIgnoreState", "YES"
        ]
        if let textSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", textSize]
        }
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 30))

        for tab in ["Home", "Activity", "Budgets", "Categories", "Settings"] {
            app.tabBars.buttons[tab].tap()
            XCTAssertTrue(app.navigationBars[tab].waitForExistence(timeout: 10))
            shoot(app, "\(name)-\(tab.lowercased())")
        }
        app.tabBars.buttons["Home"].tap()
        app.navigationBars.buttons["Add transaction"].tap()
        let amount = app.textFields["editor.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 10))
        amount.tap()
        amount.typeText("42.50")
        XCTAssertTrue(app.navigationBars.buttons["Save"].isHittable, "Save is hidden")
        XCTAssertTrue(amount.isHittable, "the focused field is hidden")
        shoot(app, "\(name)-editor")
    }

    @MainActor
    private func shoot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
