#if DEBUG
import LedgerDomain

/// A believable month of records for accessibility audits and screenshots. Debug builds only.
enum SampleData {
    private struct Row {
        let minorUnits: Int64
        let code: String
        let category: String
        let daysAgo: Int
        let details: String
    }

    private static let rows = [
        Row(minorUnits: 420_000, code: "USD", category: "cat_income_salary", daysAgo: 6, details: "December salary"),
        Row(minorUnits: 8_645, code: "USD", category: "cat_expense_food", daysAgo: 0, details: "Groceries"),
        Row(minorUnits: 1_250, code: "USD", category: "cat_expense_transport", daysAgo: 0, details: "Metro card"),
        Row(minorUnits: 12_900, code: "USD", category: "cat_expense_bills", daysAgo: 1, details: "Electricity"),
        Row(minorUnits: 3_480, code: "USD", category: "cat_expense_food", daysAgo: 2, details: "Dinner with family"),
        Row(minorUnits: 2_200, code: "USD", category: "cat_expense_other", daysAgo: 4, details: ""),
        Row(minorUnits: 350_000, code: "PKR", category: "cat_expense_food", daysAgo: 3, details: "Eid sweets")
    ]

    static func load(into dependencies: AppDependencies) async throws(LedgerError) {
        let today = dependencies.clock.today()
        for row in rows {
            let income = row.category.hasPrefix("cat_income")
            try await dependencies.transactionService.create(TransactionDraft(
                minorUnits: row.minorUnits,
                currencyCode: row.code,
                type: income ? .income : .expense,
                categoryID: try CategoryID(row.category),
                details: row.details,
                date: day(today, minus: row.daysAgo)
            ))
        }
        let month = YearMonth(containing: today)
        for (category, amount) in [("cat_expense_food", 40_000), ("cat_expense_bills", 10_000)] as [(String, Int64)] {
            try await dependencies.budgetService.create(BudgetDraft(
                categoryID: try CategoryID(category), month: month, minorUnits: amount, currencyCode: "USD"
            ))
        }
    }

    // Stays inside the current month, so that Home shows every row.
    private static func day(_ today: LedgerDate, minus days: Int) -> LedgerDate {
        (try? LedgerDate(year: today.year, month: today.month, day: max(1, today.day - days))) ?? today
    }
}
#endif
