import LedgerDomain

/// The rows inside `Fixtures/ledger-v1.store`, which was written by schema version 1.0.0.
/// The fixture is never regenerated: it stands for data already on people's devices.
enum FixtureRows {
    static func transactions() throws -> [LedgerDomain.Transaction] {
        try [
            LedgerDomain.Transaction(
                id: TransactionID("t2"),
                amount: Money(minorUnits: Int64.max, currency: Currency(code: "JPY")),
                type: .income,
                categoryID: CategoryID("cat_income_salary"),
                details: "",
                date: LedgerDate(iso8601: "2026-03-02"),
                createdAt: Timestamp(millisecondsSince1970: 2),
                updatedAt: Timestamp(millisecondsSince1970: 3)
            ),
            LedgerDomain.Transaction(
                id: TransactionID("t1"),
                amount: Money(minorUnits: 1299, currency: Currency(code: "USD")),
                type: .expense,
                categoryID: CategoryID("custom"),
                details: "Lunch, \"café\"\n😀",
                date: LedgerDate(iso8601: "2024-02-29"),
                createdAt: Timestamp(millisecondsSince1970: 1),
                updatedAt: Timestamp(millisecondsSince1970: 2)
            )
        ]
    }

    static func customCategory() throws -> LedgerDomain.Category {
        try LedgerDomain.Category(
            id: CategoryID("custom"), name: "Pets", type: .expense, iconKey: "tag", colorKey: "purple",
            isBuiltIn: false
        )
    }

    static func budget() throws -> Budget {
        try Budget(
            id: BudgetID("b1"),
            categoryID: CategoryID("custom"),
            month: YearMonth(year: 2024, month: 2),
            amount: Money(minorUnits: 12_345, currency: Currency(code: "KWD"))
        )
    }
}
