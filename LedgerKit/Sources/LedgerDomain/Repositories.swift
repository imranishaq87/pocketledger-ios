/// Every write checks the rules that span records, and a failed call changes nothing.
public protocol TransactionRepository: Sendable {
    /// In list order. `nil` means every date.
    func transactions(in range: ClosedRange<LedgerDate>?) async throws(LedgerError) -> [Transaction]
    func transaction(id: TransactionID) async throws(LedgerError) -> Transaction?
    func insert(_ transaction: Transaction) async throws(LedgerError)
    func update(_ transaction: Transaction) async throws(LedgerError)
    func delete(id: TransactionID) async throws(LedgerError)
}

public protocol CategoryRepository: Sendable {
    /// In list order.
    func categories() async throws(LedgerError) -> [Category]
    func category(id: CategoryID) async throws(LedgerError) -> Category?
    func insert(_ category: Category) async throws(LedgerError)
    func update(_ category: Category) async throws(LedgerError)
    func delete(id: CategoryID) async throws(LedgerError)
}

public protocol BudgetRepository: Sendable {
    func budgets(for month: YearMonth) async throws(LedgerError) -> [Budget]
    func budget(id: BudgetID) async throws(LedgerError) -> Budget?
    func insert(_ budget: Budget) async throws(LedgerError)
    func update(_ budget: Budget) async throws(LedgerError)
    func delete(id: BudgetID) async throws(LedgerError)
}
