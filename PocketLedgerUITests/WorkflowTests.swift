import XCTest

/// The journeys a user takes, against an empty in-memory ledger with a fixed date.
final class WorkflowTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(restoring: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ledger-in-memory", "-ledger-now", "2026-12-24T07:00:00Z"]
        if !restoring {
            app.launchArguments += ["-ApplePersistenceIgnoreState", "YES"]
        }
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 30))
        return app
    }

    @MainActor
    private func tap(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(element) never appeared")
        element.tap()
    }

    @MainActor
    private func addTransaction(_ app: XCUIApplication, amount: String, currency: String? = nil, note: String) {
        tap(app.navigationBars.buttons["Add transaction"])
        let field = app.textFields["editor.amount"]
        tap(field)
        field.typeText(amount)
        if let currency {
            tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Currency'")).firstMatch)
            let search = app.searchFields.firstMatch
            tap(search)
            search.typeText(currency)
            tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", currency)).firstMatch)
        }
        // The keyboard's Done bar covers part of the form, as it does for a person.
        tap(app.buttons["Done"].firstMatch)
        tap(app.buttons["Food"])
        XCTAssertTrue(app.buttons["Food"].isSelected, "Food was tapped but is not selected")
        let description = app.textFields["Description (optional)"].firstMatch
        let fallback = app.textViews.firstMatch
        let target = description.exists ? description : fallback
        tap(target)
        target.typeText(note)
        tap(app.navigationBars.buttons["Save"])
    }

    @MainActor
    private func row(_ app: XCUIApplication, _ title: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(title), ")).firstMatch
    }

    @MainActor
    func testCreateEditAndDeleteATransaction() {
        let app = launch()
        tap(app.tabBars.buttons["Activity"])
        addTransaction(app, amount: "12.50", note: "Lunch")

        tap(row(app, "Lunch"))
        let field = app.textFields["editor.amount"]
        // The first tap focuses the field; the second, right of the digits, puts the cursor after them.
        tap(field)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5) + "20")
        tap(app.navigationBars.buttons["Save"])
        let changed = app.buttons.matching(NSPredicate(format: "label CONTAINS '20.00'")).firstMatch
        XCTAssertTrue(changed.waitForExistence(timeout: 10))

        tap(row(app, "Lunch"))
        app.swipeUp()
        tap(app.buttons["Delete transaction"])
        tap(app.buttons["Delete"])
        XCTAssertTrue(app.staticTexts["No transactions yet"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testCurrenciesStaySeparateAndSearchNarrowsActivity() {
        let app = launch()
        addTransaction(app, amount: "10", note: "Coffee")
        addTransaction(app, amount: "500", currency: "PKR", note: "Tea")
        for code in ["PKR", "USD"] {
            let card = app.descendants(matching: .any).matching(
                NSPredicate(format: "label CONTAINS %@ AND label BEGINSWITH 'Balance'", code)
            ).firstMatch
            XCTAssertTrue(card.waitForExistence(timeout: 10), "no card for \(code)")
        }

        tap(app.tabBars.buttons["Activity"])
        let search = app.searchFields.firstMatch
        tap(search)
        search.typeText("Tea")
        XCTAssertTrue(row(app, "Tea").waitForExistence(timeout: 10))
        XCTAssertFalse(row(app, "Coffee").exists)
        search.typeText("zzz")
        XCTAssertTrue(app.staticTexts["No matching transactions"].waitForExistence(timeout: 10))
        tap(app.buttons["Clear filters"])
        XCTAssertTrue(row(app, "Coffee").waitForExistence(timeout: 10))
    }

    @MainActor
    func testACustomCategoryInUseIsKeptUntilUnused() {
        let app = launch()
        tap(app.tabBars.buttons["Categories"])
        tap(app.navigationBars.buttons["Add category"])
        let name = app.textFields["Name"]
        tap(name)
        name.typeText("Pets")
        tap(app.navigationBars.buttons["Save"])
        let pets = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Pets'")).firstMatch
        XCTAssertTrue(pets.waitForExistence(timeout: 10))

        tap(app.tabBars.buttons["Budgets"])
        tap(app.navigationBars.buttons["Add budget"])
        tap(app.buttons["Pets"])
        let amount = app.textFields["form.amount"]
        tap(amount)
        amount.typeText("5")
        tap(app.navigationBars.buttons["Save"])

        tap(app.tabBars.buttons["Categories"])
        tap(pets)
        app.swipeUp()
        tap(app.buttons["Delete category"])
        tap(app.buttons["Delete"])
        let error = app.descendants(matching: .any)["form.error"].firstMatch
        XCTAssertTrue(error.waitForExistence(timeout: 10))
        // The form is scrolled to its end; the error must be on screen all the same.
        XCTAssertTrue(app.windows.firstMatch.frame.contains(error.frame), "error at \(error.frame)")
        tap(app.navigationBars.buttons["Cancel"])

        tap(app.tabBars.buttons["Budgets"])
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Pets'")).firstMatch)
        app.swipeUp()
        tap(app.buttons["Delete budget"])
        tap(app.buttons["Delete"])

        tap(app.tabBars.buttons["Categories"])
        tap(pets)
        app.swipeUp()
        tap(app.buttons["Delete category"])
        tap(app.buttons["Delete"])
        XCTAssertTrue(pets.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testABudgetGoesOver() {
        let app = launch()
        tap(app.tabBars.buttons["Budgets"])
        tap(app.navigationBars.buttons["Add budget"])
        tap(app.buttons["Food"])
        let amount = app.textFields["form.amount"]
        tap(amount)
        amount.typeText("10")
        tap(app.navigationBars.buttons["Save"])

        tap(app.tabBars.buttons["Home"])
        addTransaction(app, amount: "15", note: "Dinner")

        tap(app.tabBars.buttons["Budgets"])
        let over = app.buttons.matching(NSPredicate(format: "value BEGINSWITH 'Over budget'")).firstMatch
        XCTAssertTrue(over.waitForExistence(timeout: 10))
    }

    @MainActor
    func testTheThemeAndTabSurviveARelaunch() {
        var app = launch()
        tap(app.tabBars.buttons["Settings"])
        tap(app.buttons["Dark"])
        XCTAssertTrue(app.buttons["Dark"].isSelected)

        // Backgrounding first lets the system save the scene's state.
        XCUIDevice.shared.press(.home)
        _ = app.wait(for: .runningBackground, timeout: 10)
        app.terminate()
        app = launch(restoring: true)

        XCTAssertTrue(app.tabBars.buttons["Settings"].isSelected)
        XCTAssertTrue(app.buttons["Dark"].isSelected)
        tap(app.buttons["System"])
        tap(app.tabBars.buttons["Home"])
    }

    @MainActor
    func testTheExportSheetOpensAndCancels() {
        let app = launch()
        tap(app.tabBars.buttons["Activity"])
        tap(app.navigationBars.buttons["Export"])
        tap(app.buttons["Export all"])
        // Swiping the sheet away cancels on every iOS version; the picker's buttons differ between them.
        let picker = app.navigationBars["FullDocumentManagerViewControllerNavigationBar"]
        XCTAssertTrue(picker.waitForExistence(timeout: 30))
        // The picker is another process and can ignore a swipe while it is still settling.
        for _ in 0..<3 where picker.exists {
            picker.swipeDown(velocity: .fast)
            _ = picker.waitForNonExistence(timeout: 5)
        }
        XCTAssertFalse(picker.exists, "the picker did not close")
        XCTAssertTrue(app.navigationBars["Activity"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Exported'")).firstMatch.exists)
    }
}
