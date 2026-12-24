import Testing
@testable import LedgerDomain

private func progress(_ limit: Int64, spending: [Int64]) throws -> BudgetProgress {
    let budget = try Budget(
        id: BudgetID("b"),
        categoryID: CategoryID("food"),
        month: YearMonth(year: 2026, month: 3),
        amount: Money(minorUnits: limit, currency: Currency(code: "USD"))
    )
    let rows = try spending.enumerated().map { try transaction("\($0.offset)", $0.element) }
    return try BudgetProgress.make(budget: budget, transactions: rows)
}

@Suite struct BudgetProgressTests {
    @Test func onlyExpensesOfTheSameCategoryMonthAndCurrencyCount() throws {
        let budget = try Budget(
            id: BudgetID("b"),
            categoryID: CategoryID("food"),
            month: YearMonth(year: 2026, month: 3),
            amount: Money(minorUnits: 1_000, currency: Currency(code: "USD"))
        )
        let rows = try [
            transaction("a", 400, date: "2026-03-03"),
            transaction("b", 50, "EUR"),
            transaction("c", 20, type: .income),
            transaction("d", 70, category: "bills"),
            transaction("e", 90, date: "2026-04-01")
        ]
        let result = try BudgetProgress.make(budget: budget, transactions: rows)
        #expect(result.spent.minorUnits == 400)
        #expect(result.remaining.minorUnits == 600)
        #expect(result.percentUsed == 40)
        #expect(!result.isOverBudget)
    }

    @Test(arguments: [
        (Int64(1_000), [Int64(1_000)], Int?.some(100), false),
        (1_000, [1_001], 100, true),
        (3, [2], 66, false),
        (0, [], 0, false),
        (0, [100], nil, true),
        (Int64.max, [Int64.max], 100, false),
        (1, [Int64.max], Int.max, true)
    ])
    func percentAndOverBudget(limit: Int64, spending: [Int64], percent: Int?, isOver: Bool) throws {
        let result = try progress(limit, spending: spending)
        #expect(result.percentUsed == percent)
        #expect(result.isOverBudget == isOver)
    }

    @Test func overflowingSpendingIsATypedError() {
        #expect(throws: LedgerError.amountOverflow) { try progress(1, spending: [.max, 1]) }
    }
}
