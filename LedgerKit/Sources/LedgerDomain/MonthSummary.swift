import Foundation

public struct CurrencyTotals: Hashable, Sendable {
    public let income: Money
    public let expense: Money
    public let balance: Money
    public var currency: Currency { income.currency }
}

public struct CategorySpend: Hashable, Sendable {
    public let categoryID: CategoryID
    public let spent: Money
    /// Spent divided by the largest category spend in the same currency. For drawing only.
    public let shareOfLargest: Double
}

/// One month, with every currency kept apart.
public struct MonthSummary: Hashable, Sendable {
    public static let recentLimit = 5

    public let month: YearMonth
    /// Sorted by currency code.
    public let totals: [CurrencyTotals]
    /// Sorted by currency, then amount descending, category name and identifier.
    public let spending: [CategorySpend]
    public let recent: [Transaction]

    private struct SpendKey: Hashable {
        let categoryID: CategoryID
        let currency: Currency
    }

    public static func make(
        month: YearMonth,
        transactions: [Transaction],
        categories: [CategoryID: Category]
    ) throws(LedgerError) -> MonthSummary {
        let rows = transactions.filter { month.contains($0.date) }
        var income: [Currency: Money] = [:]
        var expense: [Currency: Money] = [:]
        var byCategory: [SpendKey: Money] = [:]
        for row in rows {
            let currency = row.amount.currency
            switch row.type {
            case .income:
                income[currency] = try income[currency]?.adding(row.amount) ?? row.amount
            case .expense:
                expense[currency] = try expense[currency]?.adding(row.amount) ?? row.amount
                let key = SpendKey(categoryID: row.categoryID, currency: currency)
                byCategory[key] = try byCategory[key]?.adding(row.amount) ?? row.amount
            }
        }

        var totals: [CurrencyTotals] = []
        for currency in Set(rows.map(\.amount.currency)).sorted(by: { $0.code < $1.code }) {
            let zero = Money(minorUnits: 0, currency: currency)
            let earned = income[currency] ?? zero
            let spent = expense[currency] ?? zero
            totals.append(CurrencyTotals(income: earned, expense: spent, balance: try earned.subtracting(spent)))
        }

        return MonthSummary(
            month: month,
            totals: totals,
            spending: spending(byCategory, categories: categories),
            recent: Array(rows.sorted(by: Transaction.isListedBefore).prefix(recentLimit))
        )
    }

    private static func spending(
        _ amounts: [SpendKey: Money],
        categories: [CategoryID: Category]
    ) -> [CategorySpend] {
        var largest: [Currency: Int64] = [:]
        for (key, amount) in amounts {
            largest[key.currency] = max(largest[key.currency] ?? 0, amount.minorUnits)
        }
        let rows = amounts.map { key, amount in
            let top = largest[key.currency] ?? amount.minorUnits
            return CategorySpend(
                categoryID: key.categoryID,
                spent: amount,
                shareOfLargest: top > 0 ? Double(amount.minorUnits) / Double(top) : 0
            )
        }
        return rows.sorted { lhs, rhs in
            if lhs.spent.currency != rhs.spent.currency { return lhs.spent.currency.code < rhs.spent.currency.code }
            if lhs.spent.minorUnits != rhs.spent.minorUnits { return lhs.spent.minorUnits > rhs.spent.minorUnits }
            let left = categories[lhs.categoryID]?.name ?? ""
            let right = categories[rhs.categoryID]?.name ?? ""
            let order = left.localizedCaseInsensitiveCompare(right)
            return order == .orderedSame ? lhs.categoryID < rhs.categoryID : order == .orderedAscending
        }
    }
}
