@testable import LedgerDomain

func category(
    _ id: String,
    name: String? = nil,
    type: TransactionType = .expense,
    builtIn: Bool = false
) throws -> Category {
    try Category(
        id: CategoryID(id),
        name: name ?? id.capitalized,
        type: type,
        iconKey: "circle",
        colorKey: "gray",
        isBuiltIn: builtIn
    )
}

func transaction(
    _ id: String,
    _ minorUnits: Int64 = 100,
    _ code: String = "USD",
    type: TransactionType = .expense,
    category: String = "food",
    date: String = "2026-03-01",
    details: String = "Item",
    createdAt: Int64 = 0
) throws -> Transaction {
    try Transaction(
        id: TransactionID(id),
        amount: Money(minorUnits: minorUnits, currency: Currency(code: code)),
        type: type,
        categoryID: CategoryID(category),
        details: details,
        date: LedgerDate(iso8601: date),
        createdAt: Timestamp(millisecondsSince1970: createdAt),
        updatedAt: Timestamp(millisecondsSince1970: createdAt)
    )
}
