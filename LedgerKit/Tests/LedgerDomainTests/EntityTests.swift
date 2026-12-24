import Testing
@testable import LedgerDomain

@Suite struct TransactionRuleTests {
    @Test(arguments: [Int64(0), -1])
    func nonPositiveAmountsAreRejected(amount: Int64) {
        #expect(throws: LedgerError.transactionAmountNotPositive) { try transaction("a", amount) }
    }

    @Test(arguments: [String(repeating: "a", count: 280), String(repeating: "😀", count: 140), "two\nlines", ""])
    func descriptionsUpToTheLimitAreAccepted(details: String) throws {
        #expect(try transaction("a", details: details).details == details)
    }

    @Test(arguments: [String(repeating: "a", count: 281), String(repeating: "😀", count: 141), " padded", "padded\n"])
    func longOrUntrimmedDescriptionsAreRejected(details: String) {
        #expect(throws: LedgerError.descriptionTooLong) { try transaction("a", details: details) }
    }

    @Test func theCategoryMustMatch() throws {
        let row = try transaction("a")
        try row.checkCompatible(with: category("food"))
        let income = try category("food", type: .income)
        let other = try category("bills")
        #expect(throws: LedgerError.categoryTypeMismatch) { try row.checkCompatible(with: income) }
        #expect(throws: LedgerError.categoryNotFound) { try row.checkCompatible(with: other) }
    }

    @Test func rowsAreOrderedByDateThenCreationThenIdentifier() throws {
        let rows = try [
            transaction("b", date: "2026-03-01", createdAt: 1),
            transaction("c", date: "2026-03-02"),
            transaction("a", date: "2026-03-01", createdAt: 1),
            transaction("d", date: "2026-03-01", createdAt: 2)
        ]
        #expect(rows.sorted(by: Transaction.isListedBefore).map(\.id.rawValue) == ["c", "d", "a", "b"])
    }
}

@Suite struct CategoryRuleTests {
    @Test(arguments: ["", " Food", "Food ", String(repeating: "a", count: 41)])
    func invalidNamesAreRejected(name: String) {
        #expect(throws: LedgerError.invalidCategoryName) { try category("x", name: name) }
    }

    @Test(arguments: ["", "Tag", "a-b", String(repeating: "a", count: 33)])
    func invalidKeysAreRejected(key: String) throws {
        #expect(throws: LedgerError.invalidCategoryKey) {
            try Category(
                id: CategoryID("x"), name: "X", type: .expense, iconKey: key, colorKey: "gray", isBuiltIn: false
            )
        }
    }

    @Test func builtInsCannotBeDeletedOrRetyped() throws {
        let food = try category("food", builtIn: true)
        let income = try category("food", type: .income, builtIn: true)
        let renamed = try category("food", name: "Meals", builtIn: true)
        #expect(throws: LedgerError.builtInCategoryDeletion) { try food.checkDeletion(transactions: 0, budgets: 0) }
        #expect(throws: LedgerError.builtInCategoryTypeChange) {
            try food.checkUpdate(to: income, transactions: 0, budgets: 0)
        }
        try food.checkUpdate(to: renamed, transactions: 3, budgets: 1)
    }

    @Test(arguments: [(2, 0), (0, 1), (2, 1)])
    func referencesBlockDeletionAndTypeChange(transactions: Int, budgets: Int) throws {
        let custom = try category("pets")
        let income = try category("pets", type: .income)
        #expect(throws: LedgerError.categoryInUse(transactions: transactions, budgets: budgets)) {
            try custom.checkDeletion(transactions: transactions, budgets: budgets)
        }
        #expect(throws: LedgerError.categoryTypeChangeInUse(transactions: transactions, budgets: budgets)) {
            try custom.checkUpdate(to: income, transactions: transactions, budgets: budgets)
        }
    }

    @Test func listOrderIsExpenseFirstThenNameIgnoringCase() throws {
        let rows = try [
            category("1", name: "Salary", type: .income),
            category("2", name: "transport"),
            category("3", name: "Bills")
        ]
        #expect(rows.sorted(by: Category.isListedBefore).map(\.name) == ["Bills", "transport", "Salary"])
    }
}

@Suite struct BudgetRuleTests {
    private func budget(_ id: String, _ categoryID: String, _ amount: Int64 = 0) throws -> Budget {
        try Budget(
            id: BudgetID(id),
            categoryID: CategoryID(categoryID),
            month: YearMonth(year: 2026, month: 3),
            amount: Money(minorUnits: amount, currency: Currency(code: "USD"))
        )
    }

    @Test func zeroIsAllowedButNegativeIsNot() throws {
        #expect(try budget("a", "food").amount.minorUnits == 0)
        #expect(throws: LedgerError.budgetNegative) { try budget("a", "food", -1) }
    }

    @Test func placementNeedsAFreeSlotInAnExpenseCategory() throws {
        let row = try budget("a", "food")
        let food = try category("food")
        let income = try category("food", type: .income)
        let other = try category("bills")
        try row.checkPlacement(in: food, slotIsTaken: false)
        #expect(throws: LedgerError.duplicateBudget(row.month)) { try row.checkPlacement(in: food, slotIsTaken: true) }
        #expect(throws: LedgerError.budgetRequiresExpenseCategory) {
            try row.checkPlacement(in: income, slotIsTaken: false)
        }
        #expect(throws: LedgerError.categoryNotFound) { try row.checkPlacement(in: other, slotIsTaken: false) }
    }

    @Test func budgetsAreListedByCategoryName() throws {
        let categories = try [category("t"), category("b")].reduce(into: [:]) { $0[$1.id] = $1 }
        let rows = try [budget("1", "t"), budget("2", "b")]
        #expect(Budget.listed(rows, categories: categories).map(\.id.rawValue) == ["2", "1"])
    }
}
