import Foundation
import LedgerDomain
import SwiftData

extension LedgerStore: TransactionRepository {
    public func transactions(
        in range: ClosedRange<LedgerDate>?
    ) throws(LedgerError) -> [LedgerDomain.Transaction] {
        try read { context in
            var descriptor = FetchDescriptor<TransactionRecord>()
            if let range {
                let first = range.lowerBound.key
                let last = range.upperBound.key
                descriptor.predicate = #Predicate { $0.dateKey >= first && $0.dateKey <= last }
            }
            var rows: [LedgerDomain.Transaction] = []
            for record in try context.fetch(descriptor) {
                rows.append(try record.domain())
            }
            return rows.sorted(by: LedgerDomain.Transaction.isListedBefore)
        }
    }

    public func transaction(id: TransactionID) throws(LedgerError) -> LedgerDomain.Transaction? {
        try read { try Self.record(transaction: id, in: $0)?.domain() }
    }

    public func insert(_ transaction: LedgerDomain.Transaction) throws(LedgerError) {
        try write { context in
            guard try Self.record(transaction: transaction.id, in: context) == nil else {
                throw LedgerError.duplicateIdentifier
            }
            try Self.checkCategory(of: transaction, in: context)
            context.insert(TransactionRecord(transaction))
        }
    }

    public func update(_ transaction: LedgerDomain.Transaction) throws(LedgerError) {
        try write { context in
            guard let record = try Self.record(transaction: transaction.id, in: context) else {
                throw LedgerError.transactionNotFound
            }
            try Self.checkCategory(of: transaction, in: context)
            record.apply(transaction)
        }
    }

    public func delete(id: TransactionID) throws(LedgerError) {
        try write { context in
            guard let record = try Self.record(transaction: id, in: context) else {
                throw LedgerError.transactionNotFound
            }
            context.delete(record)
        }
    }

    private static func checkCategory(
        of transaction: LedgerDomain.Transaction,
        in context: ModelContext
    ) throws {
        guard let category = try record(category: transaction.categoryID, in: context) else {
            throw LedgerError.categoryNotFound
        }
        try transaction.checkCompatible(with: category.domain())
    }

    private static func record(transaction id: TransactionID, in context: ModelContext) throws -> TransactionRecord? {
        let key = id.rawValue
        return try context.fetch(FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.id == key })).first
    }
}
