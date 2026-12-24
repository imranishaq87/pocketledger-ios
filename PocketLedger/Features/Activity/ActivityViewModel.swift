import Foundation
import LedgerDomain
import Observation

nonisolated struct ActivityContent: Equatable {
    var sections: [DaySection]
    /// The rows on screen, which is also what "Export current view" writes.
    var visible: [LedgerDomain.Transaction]
    var all: [LedgerDomain.Transaction]
    var categories: [LedgerDomain.Category]

    var categoriesByID: [CategoryID: LedgerDomain.Category] {
        Dictionary(categories.map { ($0.id, $0) }) { first, _ in first }
    }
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
        var content = ActivityContent(sections: [], visible: [], all: ledger.rows, categories: ledger.categories)
        let categories = content.categoriesByID
        content.visible = filter.apply(to: ledger.rows, categories: categories)
        content.sections = DaySection.make(content.visible, categories: categories, format: format, today: today)
        state = .loaded(content)
    }
}
