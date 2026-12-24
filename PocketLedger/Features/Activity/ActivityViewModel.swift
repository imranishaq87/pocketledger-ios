import Foundation
import LedgerDomain
import Observation

/// A day of rows. They are formatted only as they appear, so a long ledger does not stall the screen.
nonisolated struct ActivityDay: Identifiable, Equatable {
    let date: LedgerDate
    let title: String
    var rows: [LedgerDomain.Transaction]

    var id: LedgerDate { date }
}

nonisolated struct ActivityContent: Equatable {
    var sections: [ActivityDay]
    /// The rows on screen, which is also what "Export current view" writes.
    var visible: [LedgerDomain.Transaction]
    var all: [LedgerDomain.Transaction]
    var categories: [LedgerDomain.Category]
    let categoriesByID: [CategoryID: LedgerDomain.Category]
}

@Observable
final class ActivityViewModel {
    var filter = TransactionFilter() { didSet { rebuild() } }
    var today: LedgerDate { didSet { rebuild() } }
    private(set) var state: LoadState<ActivityContent> = .loading
    let format: LedgerFormat

    private var ledger: (rows: [LedgerDomain.Transaction], categories: [LedgerDomain.Category])?
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies, format: LedgerFormat? = nil) {
        self.dependencies = dependencies
        self.format = format ?? LedgerFormat(timeZone: dependencies.clock.timeZone())
        today = dependencies.clock.today()
    }

    /// Reloads after every write until the task is cancelled.
    func observe() async {
        for await _ in dependencies.changes.changes() {
            await reload()
        }
    }

    func reload() async {
        do {
            let categories = try await dependencies.categories.categories()
            let rows = try await dependencies.transactions.transactions(in: nil)
            ledger = (rows, categories)
            dropMissingCategory()
            rebuild()
        } catch {
            ledger = nil
            state = .failed(UserMessage.from(error))
        }
    }

    /// Ignores a value that cannot be read.
    func restore(_ stored: String) {
        if let restored = StoredFilter.decode(stored), restored != filter {
            filter = restored
        }
    }

    func row(_ transaction: LedgerDomain.Transaction, in content: ActivityContent) -> TransactionRowContent {
        TransactionRowContent(
            transaction, category: content.categoriesByID[transaction.categoryID], format: format, today: today
        )
    }

    func clearFilters() {
        filter = TransactionFilter()
    }

    private func dropMissingCategory() {
        guard let id = filter.categoryID, ledger?.categories.contains(where: { $0.id == id }) == false else { return }
        filter.categoryID = nil
    }

    // Filtering is synchronous, so a result can never belong to an older filter.
    private func rebuild() {
        guard let ledger else { return }
        let categories = Dictionary(ledger.categories.map { ($0.id, $0) }) { first, _ in first }
        var content = ActivityContent(
            sections: [], visible: [], all: ledger.rows, categories: ledger.categories, categoriesByID: categories
        )
        content.visible = filter.apply(to: ledger.rows, categories: categories)
        content.sections = days(content.visible)
        state = .loaded(content)
    }

    // Rows arrive in list order, so each day is one run.
    private func days(_ rows: [LedgerDomain.Transaction]) -> [ActivityDay] {
        var days: [ActivityDay] = []
        for row in rows {
            if days.last?.date == row.date {
                days[days.count - 1].rows.append(row)
            } else {
                days.append(ActivityDay(date: row.date, title: format.dayTitle(row.date, today: today), rows: [row]))
            }
        }
        return days
    }
}
