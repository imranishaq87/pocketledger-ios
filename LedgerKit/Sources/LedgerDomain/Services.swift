/// What the user entered for a transaction.
public struct TransactionDraft: Sendable {
    public var minorUnits: Int64
    public var currencyCode: String
    public var type: TransactionType
    public var categoryID: CategoryID
    public var details: String
    public var date: LedgerDate

    public init(
        minorUnits: Int64,
        currencyCode: String,
        type: TransactionType,
        categoryID: CategoryID,
        details: String,
        date: LedgerDate
    ) {
        self.minorUnits = minorUnits
        self.currencyCode = currencyCode
        self.type = type
        self.categoryID = categoryID
        self.details = details
        self.date = date
    }
}

public struct CategoryDraft: Sendable {
    public var name: String
    public var type: TransactionType
    public var iconKey: String
    public var colorKey: String

    public init(name: String, type: TransactionType, iconKey: String, colorKey: String) {
        self.name = name
        self.type = type
        self.iconKey = iconKey
        self.colorKey = colorKey
    }
}

public struct BudgetDraft: Sendable {
    public var categoryID: CategoryID
    public var month: YearMonth
    public var minorUnits: Int64
    public var currencyCode: String

    public init(categoryID: CategoryID, month: YearMonth, minorUnits: Int64, currencyCode: String) {
        self.categoryID = categoryID
        self.month = month
        self.minorUnits = minorUnits
        self.currencyCode = currencyCode
    }
}

public struct TransactionService: Sendable {
    private let transactions: any TransactionRepository
    private let clock: LedgerClock
    private let makeID: @Sendable () -> String

    public init(
        transactions: any TransactionRepository,
        clock: LedgerClock,
        makeID: @escaping @Sendable () -> String = makeLedgerID
    ) {
        self.transactions = transactions
        self.clock = clock
        self.makeID = makeID
    }

    @discardableResult
    public func create(_ draft: TransactionDraft) async throws(LedgerError) -> Transaction {
        let now = clock.timestamp()
        let transaction = try entity(draft, id: TransactionID(makeID()), createdAt: now, updatedAt: now)
        try await transactions.insert(transaction)
        return transaction
    }

    /// Keeps the identifier and creation time. The update time never precedes the creation time.
    @discardableResult
    public func update(_ id: TransactionID, _ draft: TransactionDraft) async throws(LedgerError) -> Transaction {
        guard let existing = try await transactions.transaction(id: id) else { throw .transactionNotFound }
        let updatedAt = max(clock.timestamp(), existing.createdAt)
        let transaction = try entity(draft, id: id, createdAt: existing.createdAt, updatedAt: updatedAt)
        try await transactions.update(transaction)
        return transaction
    }

    public func delete(_ id: TransactionID) async throws(LedgerError) {
        try await transactions.delete(id: id)
    }

    private func entity(
        _ draft: TransactionDraft,
        id: TransactionID,
        createdAt: Timestamp,
        updatedAt: Timestamp
    ) throws(LedgerError) -> Transaction {
        try Transaction(
            id: id,
            amount: Money(minorUnits: draft.minorUnits, currency: Currency(code: draft.currencyCode)),
            type: draft.type,
            categoryID: draft.categoryID,
            details: draft.details.ledgerTrimmed,
            date: draft.date,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}

public struct CategoryService: Sendable {
    private let categories: any CategoryRepository
    private let makeID: @Sendable () -> String

    public init(categories: any CategoryRepository, makeID: @escaping @Sendable () -> String = makeLedgerID) {
        self.categories = categories
        self.makeID = makeID
    }

    @discardableResult
    public func create(_ draft: CategoryDraft) async throws(LedgerError) -> Category {
        let category = try entity(draft, id: CategoryID(makeID()), isBuiltIn: false)
        try await categories.insert(category)
        return category
    }

    @discardableResult
    public func update(_ id: CategoryID, _ draft: CategoryDraft) async throws(LedgerError) -> Category {
        guard let existing = try await categories.category(id: id) else { throw .categoryNotFound }
        let category = try entity(draft, id: id, isBuiltIn: existing.isBuiltIn)
        try await categories.update(category)
        return category
    }

    public func delete(_ id: CategoryID) async throws(LedgerError) {
        try await categories.delete(id: id)
    }

    private func entity(_ draft: CategoryDraft, id: CategoryID, isBuiltIn: Bool) throws(LedgerError) -> Category {
        try Category(
            id: id,
            name: draft.name.ledgerTrimmed,
            type: draft.type,
            iconKey: draft.iconKey,
            colorKey: draft.colorKey,
            isBuiltIn: isBuiltIn
        )
    }
}

public struct BudgetService: Sendable {
    private let budgets: any BudgetRepository
    private let makeID: @Sendable () -> String

    public init(budgets: any BudgetRepository, makeID: @escaping @Sendable () -> String = makeLedgerID) {
        self.budgets = budgets
        self.makeID = makeID
    }

    @discardableResult
    public func create(_ draft: BudgetDraft) async throws(LedgerError) -> Budget {
        let budget = try entity(draft, id: BudgetID(makeID()))
        try await budgets.insert(budget)
        return budget
    }

    @discardableResult
    public func update(_ id: BudgetID, _ draft: BudgetDraft) async throws(LedgerError) -> Budget {
        let budget = try entity(draft, id: id)
        try await budgets.update(budget)
        return budget
    }

    public func delete(_ id: BudgetID) async throws(LedgerError) {
        try await budgets.delete(id: id)
    }

    private func entity(_ draft: BudgetDraft, id: BudgetID) throws(LedgerError) -> Budget {
        try Budget(
            id: id,
            categoryID: draft.categoryID,
            month: draft.month,
            amount: Money(minorUnits: draft.minorUnits, currency: Currency(code: draft.currencyCode))
        )
    }
}
