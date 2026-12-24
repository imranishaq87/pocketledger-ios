import Foundation

public struct Budget: Hashable, Sendable {
    public let id: BudgetID
    public let categoryID: CategoryID
    public let month: YearMonth
    /// Zero is allowed.
    public let amount: Money

    public init(id: BudgetID, categoryID: CategoryID, month: YearMonth, amount: Money) throws(LedgerError) {
        guard amount.minorUnits >= 0 else { throw .budgetNegative }
        self.id = id
        self.categoryID = categoryID
        self.month = month
        self.amount = amount
    }

    /// Expense categories only, and one budget per category and month whatever the currency.
    public func checkPlacement(in category: Category, slotIsTaken: Bool) throws(LedgerError) {
        guard category.id == categoryID else { throw .categoryNotFound }
        guard category.type == .expense else { throw .budgetRequiresExpenseCategory }
        guard !slotIsTaken else { throw .duplicateBudget(month) }
    }

    /// By category name, then identifier.
    public static func listed(_ budgets: [Budget], categories: [CategoryID: Category]) -> [Budget] {
        budgets.sorted { lhs, rhs in
            let left = categories[lhs.categoryID]?.name ?? ""
            let right = categories[rhs.categoryID]?.name ?? ""
            let order = left.localizedCaseInsensitiveCompare(right)
            return order == .orderedSame ? lhs.id < rhs.id : order == .orderedAscending
        }
    }
}
