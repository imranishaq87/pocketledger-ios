import Foundation

public struct Category: Hashable, Sendable {
    public static let maximumNameLength = 40
    public static let maximumKeyLength = 32

    public let id: CategoryID
    public let name: String
    public let type: TransactionType
    public let iconKey: String
    public let colorKey: String
    public let isBuiltIn: Bool

    public init(
        id: CategoryID,
        name: String,
        type: TransactionType,
        iconKey: String,
        colorKey: String,
        isBuiltIn: Bool
    ) throws(LedgerError) {
        guard !name.isEmpty, name == name.ledgerTrimmed, name.utf16.count <= Self.maximumNameLength else {
            throw .invalidCategoryName
        }
        guard Self.isValidKey(iconKey), Self.isValidKey(colorKey) else { throw .invalidCategoryKey }
        self.id = id
        self.name = name
        self.type = type
        self.iconKey = iconKey
        self.colorKey = colorKey
        self.isBuiltIn = isBuiltIn
    }

    /// `transactions` and `budgets` are how many of each refer to this category.
    public func checkDeletion(transactions: Int, budgets: Int) throws(LedgerError) {
        guard !isBuiltIn else { throw .builtInCategoryDeletion }
        guard transactions == 0, budgets == 0 else {
            throw .categoryInUse(transactions: transactions, budgets: budgets)
        }
    }

    public func checkUpdate(to updated: Category, transactions: Int, budgets: Int) throws(LedgerError) {
        guard updated.id == id else { throw .categoryNotFound }
        guard updated.type != type else { return }
        guard !isBuiltIn else { throw .builtInCategoryTypeChange }
        guard transactions == 0, budgets == 0 else {
            throw .categoryTypeChangeInUse(transactions: transactions, budgets: budgets)
        }
    }

    /// Expense before income, then by name ignoring case, then identifier.
    public static func isListedBefore(_ lhs: Category, _ rhs: Category) -> Bool {
        if lhs.type != rhs.type { return lhs.type == .expense }
        let order = lhs.name.localizedCaseInsensitiveCompare(rhs.name)
        return order == .orderedSame ? lhs.id < rhs.id : order == .orderedAscending
    }

    private static func isValidKey(_ key: String) -> Bool {
        (1...maximumKeyLength).contains(key.utf8.count)
            && key.utf8.allSatisfy { byte in
                (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(byte)
                    || (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte)
                    || byte == UInt8(ascii: "_")
            }
    }
}
