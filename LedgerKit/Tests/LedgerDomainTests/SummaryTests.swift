import Testing
@testable import LedgerDomain

private func lookup(_ rows: [Category]) -> [CategoryID: Category] {
    rows.reduce(into: [:]) { $0[$1.id] = $1 }
}

@Suite struct MonthSummaryTests {
    private func march() throws -> YearMonth { try YearMonth(year: 2026, month: 3) }

    @Test func currenciesStaySeparateAndOtherMonthsAreIgnored() throws {
        let rows = try [
            transaction("a", 1_000, "USD", type: .income, category: "salary", date: "2026-03-02"),
            transaction("b", 400, "USD", date: "2026-03-03"),
            transaction("c", 200, "EUR", date: "2026-03-04"),
            transaction("d", 9_999, "USD", date: "2026-04-01")
        ]
        let summary = try MonthSummary.make(month: march(), transactions: rows, categories: [:])

        #expect(summary.totals.map(\.currency.code) == ["EUR", "USD"])
        #expect(summary.totals.map(\.income.minorUnits) == [0, 1_000])
        #expect(summary.totals.map(\.expense.minorUnits) == [200, 400])
        #expect(summary.totals.map(\.balance.minorUnits) == [-200, 600])
        #expect(summary.recent.map(\.id.rawValue) == ["c", "b", "a"])
    }

    @Test func spendingIsOrderedByCurrencyThenAmountThenName() throws {
        let categories = try lookup([category("z", name: "Apples"), category("y", name: "Bananas")])
        let rows = try [
            transaction("1", 100, category: "y"),
            transaction("2", 60, category: "z"),
            transaction("3", 40, category: "z"),
            transaction("4", 25, category: "x"),
            transaction("5", 5, "EUR", category: "x")
        ]
        let summary = try MonthSummary.make(month: march(), transactions: rows, categories: categories)

        #expect(summary.spending.map(\.categoryID.rawValue) == ["x", "z", "y", "x"])
        #expect(summary.spending.map(\.spent.minorUnits) == [5, 100, 100, 25])
        #expect(summary.spending.map(\.shareOfLargest) == [1, 1, 1, 0.25])
    }

    @Test func recentIsLimitedToFive() throws {
        let rows = try (1...7).map { try transaction("\($0)", date: "2026-03-0\($0)") }
        let summary = try MonthSummary.make(month: march(), transactions: rows, categories: [:])
        #expect(summary.recent.map(\.id.rawValue) == ["7", "6", "5", "4", "3"])
    }

    @Test func overflowIsATypedError() throws {
        let rows = try [transaction("a", .max), transaction("b", 1)]
        #expect(throws: LedgerError.amountOverflow) {
            try MonthSummary.make(month: march(), transactions: rows, categories: [:])
        }
    }
}

@Suite struct TransactionFilterTests {
    private func rows() throws -> [Transaction] {
        try [
            transaction("a", date: "2026-03-01", details: "Café crème"),
            transaction("b", type: .income, category: "salary", date: "2026-03-02", details: "Pay")
        ]
    }

    private func found(_ filter: TransactionFilter) throws -> [String] {
        let categories = try lookup([category("food"), category("salary", type: .income)])
        return filter.apply(to: try rows(), categories: categories).map(\.id.rawValue)
    }

    @Test func emptyFilterReturnsEverythingNewestFirst() throws {
        #expect(try found(TransactionFilter()) == ["b", "a"])
        #expect(!TransactionFilter(text: "  ").isActive)
    }

    @Test(arguments: ["CAFE", "crème", " food ", "Foo"])
    func textMatchesDescriptionOrCategoryIgnoringCaseAndAccents(text: String) throws {
        #expect(try found(TransactionFilter(text: text)) == ["a"])
    }

    @Test func allPartsMustMatch() throws {
        let march = try LedgerDate(iso8601: "2026-03-01")
        let food = try CategoryID("food")
        let all = TransactionFilter(text: "food", type: .expense, categoryID: food, from: march, through: march)
        #expect(try found(all) == ["a"])
        #expect(try found(TransactionFilter(text: "food", type: .income)).isEmpty)
    }

    @Test func datesAreInclusiveAndAReversedRangeMatchesNothing() throws {
        let first = try LedgerDate(iso8601: "2026-03-01")
        let second = try LedgerDate(iso8601: "2026-03-02")
        #expect(try found(TransactionFilter(from: second)) == ["b"])
        #expect(try found(TransactionFilter(through: first)) == ["a"])
        #expect(try found(TransactionFilter(from: second, through: first)).isEmpty)
    }
}
