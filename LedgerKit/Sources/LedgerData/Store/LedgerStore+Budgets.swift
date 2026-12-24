import Foundation
import LedgerDomain
import SwiftData

extension LedgerStore: BudgetRepository {
    public func budgets(for month: YearMonth) throws(LedgerError) -> [Budget] {
        try read { context in
            let key = month.key
            let descriptor = FetchDescriptor<BudgetRecord>(predicate: #Predicate { $0.monthKey == key })
            var rows: [Budget] = []
            for record in try context.fetch(descriptor) {
                rows.append(try record.domain())
            }
            return rows.sorted { $0.id < $1.id }
        }
    }

    public func budget(id: BudgetID) throws(LedgerError) -> Budget? {
        try read { try Self.record(budget: id, in: $0)?.domain() }
    }

    public func insert(_ budget: Budget) throws(LedgerError) {
        try write { context in
            guard try Self.record(budget: budget.id, in: context) == nil else {
                throw LedgerError.duplicateIdentifier
            }
            try Self.checkPlacement(of: budget, in: context)
            context.insert(BudgetRecord(budget))
        }
    }

    public func update(_ budget: Budget) throws(LedgerError) {
        try write { context in
            guard let record = try Self.record(budget: budget.id, in: context) else {
                throw LedgerError.budgetNotFound
            }
            try Self.checkPlacement(of: budget, in: context)
            record.apply(budget)
        }
    }

    public func delete(id: BudgetID) throws(LedgerError) {
        try write { context in
            guard let record = try Self.record(budget: id, in: context) else {
                throw LedgerError.budgetNotFound
            }
            context.delete(record)
        }
    }

    /// Expense categories only, and one budget per category and month whatever the currency.
    private static func checkPlacement(of budget: Budget, in context: ModelContext) throws {
        guard let category = try record(category: budget.categoryID, in: context) else {
            throw LedgerError.categoryNotFound
        }
        guard try category.domain().type == .expense else { throw LedgerError.budgetRequiresExpenseCategory }

        let id = budget.id.rawValue
        let categoryID = budget.categoryID.rawValue
        let month = budget.month.key
        let others = FetchDescriptor<BudgetRecord>(
            predicate: #Predicate { $0.categoryID == categoryID && $0.monthKey == month && $0.id != id }
        )
        guard try context.fetchCount(others) == 0 else { throw LedgerError.duplicateBudget(budget.month) }
    }

    private static func record(budget id: BudgetID, in context: ModelContext) throws -> BudgetRecord? {
        let key = id.rawValue
        return try context.fetch(FetchDescriptor<BudgetRecord>(predicate: #Predicate { $0.id == key })).first
    }
}
