public struct Transaction: Hashable, Sendable {
    /// In UTF-16 units, so that exactly what Android accepts is accepted.
    public static let maximumDetailsLength = 280

    public let id: TransactionID
    public let amount: Money
    public let type: TransactionType
    public let categoryID: CategoryID
    public let details: String
    public let date: LedgerDate
    public let createdAt: Timestamp
    public let updatedAt: Timestamp

    public init(
        id: TransactionID,
        amount: Money,
        type: TransactionType,
        categoryID: CategoryID,
        details: String,
        date: LedgerDate,
        createdAt: Timestamp,
        updatedAt: Timestamp
    ) throws(LedgerError) {
        guard amount.minorUnits > 0 else { throw .transactionAmountNotPositive }
        guard details == details.ledgerTrimmed, details.utf16.count <= Self.maximumDetailsLength else {
            throw .descriptionTooLong
        }
        guard updatedAt >= createdAt else { throw .invalidTimestamps }
        self.id = id
        self.amount = amount
        self.type = type
        self.categoryID = categoryID
        self.details = details
        self.date = date
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// The category must be the one referenced and be of the same type.
    public func checkCompatible(with category: Category) throws(LedgerError) {
        guard category.id == categoryID else { throw .categoryNotFound }
        guard category.type == type else { throw .categoryTypeMismatch }
    }

    /// Newest date first, then newest creation, then identifier so that ties are stable.
    public static func isListedBefore(_ lhs: Transaction, _ rhs: Transaction) -> Bool {
        if lhs.date != rhs.date { return lhs.date > rhs.date }
        if lhs.createdAt != rhs.createdAt { return lhs.createdAt > rhs.createdAt }
        return lhs.id < rhs.id
    }
}
