import LedgerData
import LedgerDomain

/// Everything a screen may need, built once and passed down by initialiser.
struct AppDependencies {
    let transactions: any TransactionRepository
    let categories: any CategoryRepository
    let budgets: any BudgetRepository
    let changes: any LedgerChanges
    let clock: LedgerClock

    var transactionService: TransactionService { TransactionService(transactions: transactions, clock: clock) }
    var categoryService: CategoryService { CategoryService(categories: categories) }
    var budgetService: BudgetService { BudgetService(budgets: budgets) }

    /// The composition root: the only place that knows the store is SwiftData.
    static func open(_ options: LaunchOptions) async throws(LedgerError) -> AppDependencies {
        let store = try await LedgerStore.open(options.usesInMemoryStore ? .inMemory : .applicationSupport)
        var clock = LedgerClock.live
        if let fixedNow = options.fixedNow {
            clock.now = { fixedNow }
        }
        let dependencies = AppDependencies(
            transactions: store, categories: store, budgets: store, changes: store, clock: clock
        )
        #if DEBUG
        if options.loadsSampleData {
            try await SampleData.load(into: dependencies)
        }
        #endif
        return dependencies
    }
}
