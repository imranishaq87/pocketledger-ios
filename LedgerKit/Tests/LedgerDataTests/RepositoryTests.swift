import Foundation
import LedgerDomain
import SwiftData
import Testing
@testable import LedgerData

private typealias Category = LedgerDomain.Category
private typealias Transaction = LedgerDomain.Transaction

private func category(_ id: String, type: TransactionType = .expense, name: String = "Pets") throws -> Category {
    try Category(id: CategoryID(id), name: name, type: type, iconKey: "tag", colorKey: "red", isBuiltIn: false)
}

private func transaction(
    _ id: String,
    category: String = "cat_expense_food",
    type: TransactionType = .expense,
    date: String = "2026-03-01",
    createdAt: Int64 = 0
) throws -> Transaction {
    try Transaction(
        id: TransactionID(id),
        amount: Money(minorUnits: 100, currency: Currency(code: "USD")),
        type: type,
        categoryID: CategoryID(category),
        details: "Item",
        date: LedgerDate(iso8601: date),
        createdAt: Timestamp(millisecondsSince1970: createdAt),
        updatedAt: Timestamp(millisecondsSince1970: createdAt)
    )
}

private func budget(_ id: String, category: String = "cat_expense_food", code: String = "USD") throws -> Budget {
    try Budget(
        id: BudgetID(id),
        categoryID: CategoryID(category),
        month: YearMonth(year: 2026, month: 3),
        amount: Money(minorUnits: 500, currency: Currency(code: code))
    )
}

private func open() async throws -> LedgerStore {
    try await LedgerStore.open(.inMemory)
}

@Suite struct SeedingTests {
    @Test func aNewStoreHasTheSixBuiltIns() async throws {
        let ids = try await open().categories().map(\.id.rawValue)
        #expect(ids == [
            "cat_expense_bills", "cat_expense_food", "cat_expense_other", "cat_expense_transport",
            "cat_income_other", "cat_income_salary"
        ])
    }

    @Test func aRenamedBuiltInKeepsItsNameAfterReopening() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: file) }
        do {
            let store = try await LedgerStore.open(.file(file))
            let renamed = try Category(
                id: CategoryID("cat_expense_food"), name: "Meals", type: .expense,
                iconKey: "utensils", colorKey: "amber", isBuiltIn: true
            )
            try await store.update(renamed)
        }
        let reopened = try await LedgerStore.open(.file(file))
        let all = try await reopened.categories()
        #expect(all.count == 6)
        #expect(all.contains { $0.name == "Meals" })
    }
}

@Suite struct TransactionRepositoryTests {
    @Test func rowsRoundTripInListOrderAndByRange() async throws {
        let store = try await open()
        try await store.insert(transaction("old", date: "2026-02-28"))
        try await store.insert(transaction("first", createdAt: 1))
        try await store.insert(transaction("second", createdAt: 2))

        #expect(try await store.transactions(in: nil).map(\.id.rawValue) == ["second", "first", "old"])
        let march = try YearMonth(year: 2026, month: 3).days
        #expect(try await store.transactions(in: march).map(\.id.rawValue) == ["second", "first"])
        #expect(try await store.transaction(id: TransactionID("old")) == transaction("old", date: "2026-02-28"))
    }

    @Test func theCategoryIsCheckedInsideTheWrite() async throws {
        let store = try await open()
        await #expect(throws: LedgerError.categoryNotFound) {
            try await store.insert(transaction("a", category: "missing"))
        }
        await #expect(throws: LedgerError.categoryTypeMismatch) {
            try await store.insert(transaction("a", category: "cat_income_salary"))
        }
        #expect(try await store.transactions(in: nil).isEmpty)
    }

    @Test func duplicatesAndMissingRowsFail() async throws {
        let store = try await open()
        try await store.insert(transaction("a"))
        await #expect(throws: LedgerError.duplicateIdentifier) { try await store.insert(transaction("a")) }
        await #expect(throws: LedgerError.transactionNotFound) { try await store.update(transaction("b")) }
        try await store.delete(id: TransactionID("a"))
        await #expect(throws: LedgerError.transactionNotFound) { try await store.delete(id: TransactionID("a")) }
    }

    @Test func aCorruptRowFailsTheWholeRead() async throws {
        let store = try await open()
        try await store.insert(transaction("good"))
        try await store.insertRawTransaction(currencyCode: "ZZZ")
        await #expect(throws: LedgerError.corruptRecord(entity: "transaction", id: "bad")) {
            _ = try await store.transactions(in: nil)
        }
    }
}

@Suite struct CategoryRepositoryTests {
    @Test func builtInsAndReferencedCategoriesAreProtected() async throws {
        let store = try await open()
        await #expect(throws: LedgerError.builtInCategoryDeletion) {
            try await store.delete(id: CategoryID("cat_expense_food"))
        }
        try await store.insert(category("pets"))
        try await store.insert(transaction("a", category: "pets"))
        await #expect(throws: LedgerError.categoryInUse(transactions: 1, budgets: 0)) {
            try await store.delete(id: CategoryID("pets"))
        }
        await #expect(throws: LedgerError.categoryTypeChangeInUse(transactions: 1, budgets: 0)) {
            try await store.update(category("pets", type: .income))
        }
    }

    @Test func aBudgetAloneAlsoBlocks() async throws {
        let store = try await open()
        try await store.insert(category("pets"))
        try await store.insert(budget("b", category: "pets"))
        await #expect(throws: LedgerError.categoryInUse(transactions: 0, budgets: 1)) {
            try await store.delete(id: CategoryID("pets"))
        }
        await #expect(throws: LedgerError.categoryTypeChangeInUse(transactions: 0, budgets: 1)) {
            try await store.update(category("pets", type: .income))
        }
        try await store.delete(id: BudgetID("b"))
        try await store.delete(id: CategoryID("pets"))
        #expect(try await store.category(id: CategoryID("pets")) == nil)
    }
}

@Suite struct BudgetRepositoryTests {
    @Test func oneBudgetPerCategoryAndMonthWhateverTheCurrency() async throws {
        let store = try await open()
        try await store.insert(budget("a"))
        let march = try YearMonth(year: 2026, month: 3)
        await #expect(throws: LedgerError.duplicateBudget(march)) {
            try await store.insert(budget("b", code: "EUR"))
        }
        try await store.update(budget("a", code: "EUR"))
        #expect(try await store.budgets(for: march) == [budget("a", code: "EUR")])
    }

    @Test func concurrentInsertsGiveOneSuccessAndOneDuplicate() async throws {
        let store = try await open()
        let first = try budget("a")
        let second = try budget("b")
        async let one: LedgerError? = failure { () async throws(LedgerError) in try await store.insert(first) }
        async let two: LedgerError? = failure { () async throws(LedgerError) in try await store.insert(second) }
        let errors = await [one, two].compactMap { $0 }
        #expect(errors == [.duplicateBudget(first.month)])
        #expect(try await store.budgets(for: first.month).count == 1)
    }

    @Test func incomeCategoriesAndMissingRowsAreRefused() async throws {
        let store = try await open()
        await #expect(throws: LedgerError.budgetRequiresExpenseCategory) {
            try await store.insert(budget("a", category: "cat_income_salary"))
        }
        await #expect(throws: LedgerError.budgetNotFound) { try await store.update(budget("a")) }
        await #expect(throws: LedgerError.budgetNotFound) { try await store.delete(id: BudgetID("a")) }
    }
}

private func failure(_ work: () async throws(LedgerError) -> Void) async -> LedgerError? {
    do {
        try await work()
        return nil
    } catch {
        return error
    }
}

extension LedgerStore {
    fileprivate func insertRawTransaction(currencyCode: String) throws(LedgerError) {
        try write { context in
            context.insert(TransactionRecord(
                id: "bad", minorUnits: 1, currencyCode: currencyCode, typeCode: "EXPENSE",
                categoryID: "cat_expense_food", details: "", dateKey: 20_260_301,
                createdAtMillis: 0, updatedAtMillis: 0
            ))
        }
    }
}
