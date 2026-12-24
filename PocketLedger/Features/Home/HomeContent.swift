import Foundation
import LedgerDomain

/// One month as Home draws it: finished text and fractions, no arithmetic left for views.
nonisolated struct HomeContent: Equatable {
    struct Card: Identifiable, Equatable {
        let id: String
        let balance: String
        let isNegative: Bool
        let income: String
        let expenses: String
    }

    struct Spending: Identifiable, Equatable {
        let id: String
        let iconKey: String
        let colorKey: String
        let name: String
        let amount: String
        let share: Double
    }

    let month: YearMonth
    let cards: [Card]
    let spending: [Spending]
    let recent: [DaySection]

    var isEmpty: Bool { cards.isEmpty }

    init(
        month: YearMonth,
        transactions: [LedgerDomain.Transaction],
        categories: [LedgerDomain.Category],
        format: LedgerFormat,
        today: LedgerDate
    ) throws(LedgerError) {
        let byID = Dictionary(categories.map { ($0.id, $0) }) { first, _ in first }
        let summary = try MonthSummary.make(month: month, transactions: transactions, categories: byID)
        self.month = month
        cards = summary.totals.map { total in
            Card(
                id: total.currency.code,
                balance: format.amount(total.balance),
                isNegative: total.balance.minorUnits < 0,
                income: format.amount(total.income),
                expenses: format.amount(total.expense)
            )
        }
        spending = summary.spending.map { row in
            let category = byID[row.categoryID]
            return Spending(
                id: "\(row.categoryID.rawValue) \(row.spent.currency.code)",
                iconKey: category?.iconKey ?? "circle",
                colorKey: category?.colorKey ?? "gray",
                name: category?.name ?? String(localized: "Category"),
                amount: format.amount(row.spent),
                share: row.shareOfLargest
            )
        }
        recent = DaySection.make(summary.recent, categories: byID, format: format, today: today)
    }
}
