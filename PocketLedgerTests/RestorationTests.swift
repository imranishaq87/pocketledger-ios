import LedgerDomain
import Testing
@testable import PocketLedger

@Suite struct RestorationTests {
    @Test func theFilterSurvivesARoundTrip() throws {
        let filter = TransactionFilter(
            text: "tea",
            type: .expense,
            categoryID: try CategoryID(food),
            from: try LedgerDate(iso8601: "2026-01-02"),
            through: try LedgerDate(iso8601: "2026-03-04")
        )
        #expect(StoredFilter.decode(StoredFilter.encode(filter)) == filter)
    }

    @Test func invalidStoredValuesAreIgnored() async throws {
        #expect(StoredFilter.decode("not json") == nil)
        #expect(StoredFilter.decode(#"{"text":"a","type":"GIFT","from":"2026-13-01"}"#)
            == TransactionFilter(text: "a"))

        let dependencies = try await makeDependencies()
        let home = HomeViewModel(dependencies: dependencies, format: english)
        let budgets = BudgetsViewModel(dependencies: dependencies, format: english)
        for key in [0, 202_613, -1] {
            home.restore(monthKey: key)
            budgets.restore(monthKey: key)
        }
        #expect(home.monthTitle == "December 2026")
        #expect(budgets.monthTitle == "December 2026")
        home.restore(monthKey: 202_401)
        budgets.restore(monthKey: 202_402)
        #expect(home.monthTitle == "January 2024")
        #expect(budgets.monthTitle == "February 2024")
    }
}
