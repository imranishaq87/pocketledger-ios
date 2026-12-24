import LedgerDomain
import Synchronization
import Testing
@testable import PocketLedger

/// The real store, except that the next read can be made to fail or to wait.
private final class ControlledBudgets: BudgetRepository {
    private struct Plan {
        var failNext = false
        var holdMonth: YearMonth?
        var waiting: CheckedContinuation<Void, Never>?
    }

    private let base: any BudgetRepository
    private let plan = Mutex(Plan())

    init(base: any BudgetRepository) {
        self.base = base
    }

    func failNextRead() { plan.withLock { $0.failNext = true } }
    func holdReads(of month: YearMonth) { plan.withLock { $0.holdMonth = month } }
    var isHolding: Bool { plan.withLock { $0.waiting != nil } }

    func release() {
        plan.withLock { plan in
            plan.holdMonth = nil
            plan.waiting?.resume()
            plan.waiting = nil
        }
    }

    func budgets(for month: YearMonth) async throws(LedgerError) -> [Budget] {
        let fail = plan.withLock { plan in
            defer { plan.failNext = false }
            return plan.failNext
        }
        if fail { throw .storage(.read) }
        if plan.withLock({ $0.holdMonth == month }) {
            await withCheckedContinuation { continuation in
                plan.withLock { $0.waiting = continuation }
            }
        }
        return try await base.budgets(for: month)
    }

    func budget(id: BudgetID) async throws(LedgerError) -> Budget? { try await base.budget(id: id) }
    func insert(_ budget: Budget) async throws(LedgerError) { try await base.insert(budget) }
    func update(_ budget: Budget) async throws(LedgerError) { try await base.update(budget) }
    func delete(id: BudgetID) async throws(LedgerError) { try await base.delete(id: id) }
}

private func controlled() async throws -> (AppDependencies, ControlledBudgets) {
    let real = try await makeDependencies()
    let budgets = ControlledBudgets(base: real.budgets)
    let dependencies = AppDependencies(
        transactions: real.transactions,
        categories: real.categories,
        budgets: budgets,
        changes: real.changes,
        clock: real.clock
    )
    return (dependencies, budgets)
}

@Suite struct FailureTests {
    @Test func aFailedReadCanBeRetried() async throws {
        let (dependencies, budgets) = try await controlled()
        let model = BudgetsViewModel(dependencies: dependencies, format: english)
        budgets.failNextRead()
        await model.reload()
        guard case .failed = model.state else {
            Issue.record("expected a failure")
            return
        }
        await model.reload()
        guard case .loaded = model.state else {
            Issue.record("retry did not load")
            return
        }
    }

    @Test func aSlowResultForAnEarlierMonthIsDropped() async throws {
        let (dependencies, budgets) = try await controlled()
        let model = BudgetsViewModel(dependencies: dependencies, format: english)
        budgets.holdReads(of: model.month)
        let slow = Task { await model.reload() }
        try await waitUntil { budgets.isHolding }

        await model.showNext()
        budgets.release()
        await slow.value

        guard case .loaded(let content) = model.state else {
            Issue.record("not loaded")
            return
        }
        #expect(content.month == model.month)
    }
}
