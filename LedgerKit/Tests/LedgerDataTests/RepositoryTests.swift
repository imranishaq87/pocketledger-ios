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

@Suite struct ContractTests {
    private func changed(_ id: String) throws -> Transaction {
        try Transaction(
            id: TransactionID(id),
            amount: Money(minorUnits: 7, currency: Currency(code: "JPY")),
            type: .income,
            categoryID: CategoryID("cat_income_salary"),
            details: "Changed",
            date: LedgerDate(iso8601: "2025-01-02"),
            createdAt: Timestamp(millisecondsSince1970: 5),
            updatedAt: Timestamp(millisecondsSince1970: 9)
        )
    }

    @Test func everyTransactionFieldIsUpdatedAndRefusalsChangeNothing() async throws {
        let store = try await open()
        try await store.insert(transaction("a"))
        try await store.update(changed("a"))
        #expect(try await store.transaction(id: TransactionID("a")) == changed("a"))

        await #expect(throws: LedgerError.categoryNotFound) {
            try await store.update(transaction("a", category: "missing"))
        }
        await #expect(throws: LedgerError.categoryTypeMismatch) {
            try await store.update(transaction("a", category: "cat_income_salary"))
        }
        #expect(try await store.transaction(id: TransactionID("a")) == changed("a"))
    }

    @Test func movingABudgetOntoAnOccupiedSlotIsRefusedAndKeepsBoth() async throws {
        let store = try await open()
        let food = try budget("a")
        let bills = try budget("b", category: "cat_expense_bills")
        try await store.insert(food)
        try await store.insert(bills)

        await #expect(throws: LedgerError.duplicateBudget(food.month)) { try await store.update(budget("b")) }
        await #expect(throws: LedgerError.budgetRequiresExpenseCategory) {
            try await store.update(budget("b", category: "cat_income_salary"))
        }
        await #expect(throws: LedgerError.categoryNotFound) {
            try await store.update(budget("b", category: "missing"))
        }
        await #expect(throws: LedgerError.duplicateIdentifier) {
            try await store.insert(budget("a", category: "cat_expense_other"))
        }
        let kept = try await store.budgets(for: food.month)
        #expect(kept == [food, bills])
    }

    @Test func categoryUpdatesPersistAndKeepTheBuiltInFlag() async throws {
        let store = try await open()
        try await store.insert(category("pets"))
        await #expect(throws: LedgerError.duplicateIdentifier) { try await store.insert(category("pets")) }
        await #expect(throws: LedgerError.categoryNotFound) { try await store.update(category("none")) }
        await #expect(throws: LedgerError.categoryNotFound) { try await store.delete(id: CategoryID("none")) }

        try await store.update(category("pets", type: .income, name: "Sales"))
        #expect(try await store.category(id: CategoryID("pets")) == category("pets", type: .income, name: "Sales"))

        try await store.update(category("cat_expense_food", name: "Meals"))
        #expect(try await store.category(id: CategoryID("cat_expense_food"))?.isBuiltIn == true)
        await #expect(throws: LedgerError.builtInCategoryDeletion) {
            try await store.delete(id: CategoryID("cat_expense_food"))
        }
    }

    @Test func aCorruptCategoryOrBudgetFailsTheRead() async throws {
        let store = try await open()
        try await store.insertRawRows()
        await #expect(throws: LedgerError.corruptRecord(entity: "category", id: "bad")) {
            _ = try await store.categories()
        }
        await #expect(throws: LedgerError.corruptRecord(entity: "budget", id: "bad")) {
            _ = try await store.budget(id: BudgetID("bad"))
        }
    }
}

extension LedgerStore {
    fileprivate func insertRawRows() throws(LedgerError) {
        try write { context in
            context.insert(CategoryRecord(
                id: "bad", name: "Bad", typeCode: "TRANSFER", iconKey: "tag", colorKey: "red", isBuiltIn: false
            ))
            context.insert(BudgetRecord(
                id: "bad", categoryID: "cat_expense_food", monthKey: 202_613, currencyCode: "USD", minorUnits: 1
            ))
        }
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
