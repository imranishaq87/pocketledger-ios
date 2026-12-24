import Foundation
import LedgerDomain

/// A transaction as a list draws it, shared by Activity and Home.
nonisolated struct TransactionRowContent: Identifiable, Equatable {
    let id: TransactionID
    let iconKey: String
    let colorKey: String
    let title: String
    let subtitle: String
    let amount: String
    let isIncome: Bool

    init(
        _ transaction: LedgerDomain.Transaction,
        category: LedgerDomain.Category?,
        format: LedgerFormat,
        today: LedgerDate
    ) {
        let name = category?.name ?? String(localized: "Category")
        let date = format.shortDate(transaction.date, today: today)
        id = transaction.id
        iconKey = category?.iconKey ?? "circle"
        colorKey = category?.colorKey ?? "gray"
        title = transaction.details.isEmpty ? name : transaction.details
        subtitle = transaction.details.isEmpty ? date : "\(name) · \(date)"
        amount = format.amount(of: transaction)
        isIncome = transaction.type == .income
    }
}

nonisolated struct DaySection: Identifiable, Equatable {
    let date: LedgerDate
    let title: String
    var rows: [TransactionRowContent]

    var id: LedgerDate { date }

    /// Groups rows that are already in list order.
    static func make(
        _ transactions: [LedgerDomain.Transaction],
        categories: [CategoryID: LedgerDomain.Category],
        format: LedgerFormat,
        today: LedgerDate
    ) -> [DaySection] {
        var sections: [DaySection] = []
        for transaction in transactions {
            let row = TransactionRowContent(
                transaction, category: categories[transaction.categoryID], format: format, today: today
            )
            if sections.last?.date == transaction.date {
                sections[sections.count - 1].rows.append(row)
            } else {
                let title = format.dayTitle(transaction.date, today: today)
                sections.append(DaySection(date: transaction.date, title: title, rows: [row]))
            }
        }
        return sections
    }
}
