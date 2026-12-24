import Foundation
import LedgerDomain
import Observation

@Observable
final class HomeViewModel {
    private(set) var month: YearMonth
    private(set) var state: LoadState<HomeContent> = .loading
    var today: LedgerDate { didSet { rebuild() } }
    let format: LedgerFormat

    private var ledger: (rows: [LedgerDomain.Transaction], categories: [LedgerDomain.Category])?
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies, format: LedgerFormat? = nil) {
        self.dependencies = dependencies
        self.format = format ?? LedgerFormat(timeZone: dependencies.clock.timeZone())
        let today = dependencies.clock.today()
        self.today = today
        month = YearMonth(containing: today)
    }

    var monthTitle: String { format.month(month) }
    var canShowPrevious: Bool { month.previous != nil }
    var canShowNext: Bool { month.next != nil }

    func restore(monthKey: Int) {
        show(try? YearMonth(key: monthKey))
    }

    func showPrevious() { show(month.previous) }
    func showNext() { show(month.next) }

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
            rebuild()
        } catch {
            ledger = nil
            state = .failed(UserMessage.from(error))
        }
    }

    private func show(_ other: YearMonth?) {
        guard let other else { return }
        month = other
        rebuild()
    }

    // Built synchronously from the loaded rows, so quick month changes always end on the right month.
    private func rebuild() {
        guard let ledger else { return }
        do {
            state = .loaded(try HomeContent(
                month: month,
                transactions: ledger.rows,
                categories: ledger.categories,
                format: format,
                today: today
            ))
        } catch {
            state = .failed(UserMessage(error, format: format))
        }
    }
}
