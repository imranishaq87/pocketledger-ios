import Foundation

/// A non-blank string identifier. Generated identifiers are lowercase UUIDs.
public protocol LedgerIdentifier: Hashable, Comparable, Sendable {
    var rawValue: String { get }
    init(_ rawValue: String) throws(LedgerError)
}

public extension LedgerIdentifier {
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

private func validated(_ rawValue: String) throws(LedgerError) -> String {
    guard !rawValue.allSatisfy(\.isWhitespace) else { throw .invalidIdentifier }
    return rawValue
}

public struct TransactionID: LedgerIdentifier {
    public let rawValue: String
    public init(_ rawValue: String) throws(LedgerError) { self.rawValue = try validated(rawValue) }
}

public struct CategoryID: LedgerIdentifier {
    public let rawValue: String
    public init(_ rawValue: String) throws(LedgerError) { self.rawValue = try validated(rawValue) }
}

public struct BudgetID: LedgerIdentifier {
    public let rawValue: String
    public init(_ rawValue: String) throws(LedgerError) { self.rawValue = try validated(rawValue) }
}

/// The default identifier source for new records.
public func makeLedgerID() -> String {
    UUID().uuidString.lowercased()
}
