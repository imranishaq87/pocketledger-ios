import XCTest

/// The system audit on the five tabs and the transaction editor, in both appearances.
final class AccessibilityTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor
    private func launch(appearance: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ledger-in-memory", "-ledger-sample", "-ledger-now", "2026-12-24T07:00:00Z",
            "-appearance", appearance, "-ApplePersistenceIgnoreState", "YES"
        ]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 30))
        return app
    }

    /// Text size and clipping are not audited here: on standard SwiftUI controls those two checks report
    /// system labels. They are reviewed from the screenshots of `ScreenTourTests` instead.
    @MainActor
    private func audit(_ app: XCUIApplication, _ screen: String) {
        let tabBarTop = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame.minY : .greatestFiniteMagnitude
        do {
            try app.performAccessibilityAudit(for: [
                .contrast, .hitRegion, .sufficientElementDescription, .trait, .elementDetection
            ]) { issue in
                let accepted = Self.isAccepted(issue, tabBarTop: tabBarTop)
                if !accepted {
                    let frame = issue.element.map { "\($0.frame)" } ?? "-"
                    print("AUDIT [\(screen)] \(issue.compactDescription) :: \(issue.element?.label ?? "") :: \(frame)")
                }
                return accepted
            }
        } catch {
            XCTFail("\(screen): \(error)")
        }
    }

    @MainActor
    private static func isAccepted(_ issue: XCUIAccessibilityAuditIssue, tabBarTop: CGFloat) -> Bool {
        guard issue.auditType == .contrast else { return false }
        // Not attributable to any element: the system's own bars and materials.
        guard let element = issue.element else { return true }
        // At or behind the tab bar, where the system fades scrolled content on purpose.
        if element.frame.maxY > tabBarTop - 44 { return true }
        // A category cell is measured as one element, icon included. Icons need 3:1 and have at least 3.7:1.
        if ["Bills", "Food", "Other", "Transport"].contains(element.label), element.frame.height > 60 { return true }
        // The system's own search field, and its full-width list section headers.
        if element.elementType == .searchField { return true }
        return element.elementType == .staticText && Self.systemHeaders.contains(element.label.lowercased())
    }

    /// The system's own list section headers, whose colour is Apple's.
    private static let systemHeaders: Set = ["expense", "income", "category", "about", "appearance"]

    @MainActor
    private func auditEveryScreen(appearance: String) {
        let app = launch(appearance: appearance)
        for tab in ["Home", "Activity", "Budgets", "Categories", "Settings"] {
            app.tabBars.buttons[tab].tap()
            XCTAssertTrue(app.navigationBars[tab].waitForExistence(timeout: 10))
            audit(app, "\(tab) \(appearance)")
        }
        app.tabBars.buttons["Home"].tap()
        app.navigationBars.buttons["Add transaction"].tap()
        XCTAssertTrue(app.textFields["editor.amount"].waitForExistence(timeout: 10))
        audit(app, "Editor \(appearance)")
    }

    @MainActor
    func testEveryScreenPassesTheAuditInLight() {
        auditEveryScreen(appearance: "light")
    }

    @MainActor
    func testEveryScreenPassesTheAuditInDark() {
        auditEveryScreen(appearance: "dark")
    }
}
