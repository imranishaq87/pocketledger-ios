import Foundation
import LedgerDomain
import SwiftData

extension LedgerStore: CategoryRepository {
    public func categories() throws(LedgerError) -> [LedgerDomain.Category] {
        try read { context in
            var rows: [LedgerDomain.Category] = []
            for record in try context.fetch(FetchDescriptor<CategoryRecord>()) {
                rows.append(try record.domain())
            }
            return rows.sorted(by: LedgerDomain.Category.isListedBefore)
        }
    }

    public func category(id: CategoryID) throws(LedgerError) -> LedgerDomain.Category? {
        try read { try Self.record(category: id, in: $0)?.domain() }
    }

    public func insert(_ category: LedgerDomain.Category) throws(LedgerError) {
        try write { context in
            guard try Self.record(category: category.id, in: context) == nil else {
                throw LedgerError.duplicateIdentifier
            }
            context.insert(CategoryRecord(category))
        }
    }

    public func update(_ category: LedgerDomain.Category) throws(LedgerError) {
        try write { context in
            guard let record = try Self.record(category: category.id, in: context) else {
                throw LedgerError.categoryNotFound
            }
            let references = try Self.references(to: category.id, in: context)
            try record.domain().checkUpdate(
                to: category,
                transactions: references.transactions,
                budgets: references.budgets
            )
            record.apply(category)
        }
    }

    public func delete(id: CategoryID) throws(LedgerError) {
        try write { context in
            guard let record = try Self.record(category: id, in: context) else {
                throw LedgerError.categoryNotFound
            }
            let references = try Self.references(to: id, in: context)
            try record.domain().checkDeletion(
                transactions: references.transactions,
                budgets: references.budgets
            )
            context.delete(record)
        }
    }

    static func record(category id: CategoryID, in context: ModelContext) throws -> CategoryRecord? {
        let key = id.rawValue
        return try context.fetch(FetchDescriptor<CategoryRecord>(predicate: #Predicate { $0.id == key })).first
    }

    private struct References {
        let transactions: Int
        let budgets: Int
    }

    private static func references(to id: CategoryID, in context: ModelContext) throws -> References {
        let key = id.rawValue
        return References(
            transactions: try context.fetchCount(
                FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.categoryID == key })
            ),
            budgets: try context.fetchCount(
                FetchDescriptor<BudgetRecord>(predicate: #Predicate { $0.categoryID == key })
            )
        )
    }
}
