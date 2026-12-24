import Foundation
import LedgerDomain
import Observation

/// One budget as the list draws it.
nonisolated struct BudgetRowContent: Identifiable, Equatable {
    let id: BudgetID
    let iconKey: String
    let colorKey: String
    let name: String
    let spentOfAmount: String
    let status: String
    let remaining: String
    let fraction: Double
    let isOver: Bool

    init(_ progress: BudgetProgress, category: LedgerDomain.Category?, format: LedgerFormat) {
        id = progress.budget.id
        iconKey = category?.iconKey ?? "circle"
        colorKey = category?.colorKey ?? "gray"
        name = category?.name ?? String(localized: "Category")
        let spent = format.amount(progress.spent)
        spentOfAmount = String(localized: "\(spent) of \(format.amount(progress.budget.amount))")
        isOver = progress.isOverBudget
        if let percent = progress.percentUsed, !progress.isOverBudget {
            status = String(localized: "\(percent)% used")
        } else {
            status = String(localized: "Over budget")
        }
        if progress.isOverBudget, let excess = try? progress.remaining.negated() {
            remaining = String(localized: "Over by \(format.amount(excess))")
        } else {
            remaining = String(localized: "Left \(format.amount(progress.remaining))")
        }
        fraction = ProgressBar.fraction(percentUsed: progress.percentUsed)
    }
}

nonisolated struct BudgetsContent: Equatable {
    let month: YearMonth
    let rows: [BudgetRowContent]
}

@Observable
final class BudgetsViewModel {
    private(set) var month: YearMonth
    private(set) var state: LoadState<BudgetsContent> = .loading
    let format: LedgerFormat
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies, format: LedgerFormat? = nil) {
        self.dependencies = dependencies
        self.format = format ?? LedgerFormat(timeZone: dependencies.clock.timeZone())
        month = YearMonth(containing: dependencies.clock.today())
    }

    var monthTitle: String { format.month(month) }
    var canShowPrevious: Bool { month.previous != nil }
    var canShowNext: Bool { month.next != nil }

    /// Called before the first load; an unreadable value leaves the current month.
    func restore(monthKey: Int) {
        if let stored = try? YearMonth(key: monthKey) {
            month = stored
        }
    }

    func showPrevious() async { await show(month.previous) }
    func showNext() async { await show(month.next) }

    func observe() async {
        for await _ in dependencies.changes.changes() {
            await reload()
        }
    }

    /// A result for a month that is no longer on screen is dropped.
    func reload() async {
        let requested = month
        do {
            let categories = try await dependencies.categories.categories()
            let budgets = try await dependencies.budgets.budgets(for: requested)
            let transactions = try await dependencies.transactions.transactions(in: requested.days)
            guard requested == month else { return }
            let byID = Dictionary(categories.map { ($0.id, $0) }) { first, _ in first }
            let rows = try Budget.listed(budgets, categories: byID).map { budget in
                let progress = try BudgetProgress.make(budget: budget, transactions: transactions)
                return BudgetRowContent(progress, category: byID[budget.categoryID], format: format)
            }
            state = .loaded(BudgetsContent(month: requested, rows: rows))
        } catch {
            guard requested == month else { return }
            state = .failed(UserMessage.from(error))
        }
    }

    private func show(_ other: YearMonth?) async {
        guard let other else { return }
        month = other
        await reload()
    }
}
