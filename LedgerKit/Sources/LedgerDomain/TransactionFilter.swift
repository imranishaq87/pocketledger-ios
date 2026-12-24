import Foundation

/// What the activity list is narrowed to. All parts combine with AND.
public struct TransactionFilter: Hashable, Sendable {
    public var text: String
    public var type: TransactionType?
    public var categoryID: CategoryID?
    /// Both ends are inclusive. A reversed range matches nothing.
    public var from: LedgerDate?
    public var through: LedgerDate?

    public init(
        text: String = "",
        type: TransactionType? = nil,
        categoryID: CategoryID? = nil,
        from: LedgerDate? = nil,
        through: LedgerDate? = nil
    ) {
        self.text = text
        self.type = type
        self.categoryID = categoryID
        self.from = from
        self.through = through
    }

    public var isActive: Bool {
        !text.ledgerTrimmed.isEmpty || type != nil || categoryID != nil || from != nil || through != nil
    }

    /// Matching rows in list order. Text is looked for in the description and the category name.
    public func apply(to transactions: [Transaction], categories: [CategoryID: Category]) -> [Transaction] {
        let query = text.ledgerTrimmed
        func matchesText(_ row: Transaction) -> Bool {
            guard !query.isEmpty else { return true }
            let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
            return row.details.range(of: query, options: options) != nil
                || categories[row.categoryID]?.name.range(of: query, options: options) != nil
        }
        return transactions
            .filter { row in
                (type == nil || row.type == type)
                    && (categoryID == nil || row.categoryID == categoryID)
                    && from.map { row.date >= $0 } ?? true
                    && through.map { row.date <= $0 } ?? true
                    && matchesText(row)
            }
            .sorted(by: Transaction.isListedBefore)
    }
}
