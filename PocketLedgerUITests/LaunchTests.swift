import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testLaunchShowsTheFiveTabsStartingOnHome() {
        let app = XCUIApplication()
        app.launchArguments = ["-ledger-in-memory", "-ApplePersistenceIgnoreState", "YES"]
        app.launch()

        let tabs = app.tabBars.buttons
        XCTAssertTrue(tabs["Home"].waitForExistence(timeout: 30))
        XCTAssertTrue(tabs["Home"].isSelected)
        let expected = ["Home", "Activity", "Budgets", "Categories", "Settings"]
        XCTAssertEqual(tabs.allElementsBoundByIndex.map(\.label), expected)

        tabs["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10))
    }
}
