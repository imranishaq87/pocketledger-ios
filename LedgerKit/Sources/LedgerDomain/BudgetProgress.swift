/// How much of one budget has been spent, counting only its category, month and currency.
public struct BudgetProgress: Hashable, Sendable {
    public let budget: Budget
    public let spent: Money
    /// Negative when more than the budget has been spent.
    public let remaining: Money
    /// Truncated. `nil` only when something is spent against a zero budget.
    public let percentUsed: Int?
    public let isOverBudget: Bool

    public static func make(budget: Budget, transactions: [Transaction]) throws(LedgerError) -> BudgetProgress {
        var spent = Money(minorUnits: 0, currency: budget.amount.currency)
        for row in transactions
        where row.type == .expense
            && row.categoryID == budget.categoryID
            && row.amount.currency == budget.amount.currency
            && budget.month.contains(row.date) {
            spent = try spent.adding(row.amount)
        }

        let limit = budget.amount.minorUnits
        let percent: Int? = if limit == 0 {
            spent.minorUnits == 0 ? 0 : nil
        } else {
            // 128 bits, so that multiplying by 100 cannot overflow.
            Int(clamping: Int128(spent.minorUnits) * 100 / Int128(limit))
        }

        return BudgetProgress(
            budget: budget,
            spent: spent,
            remaining: try budget.amount.subtracting(spent),
            percentUsed: percent,
            isOverBudget: spent.minorUnits > limit
        )
    }
}
