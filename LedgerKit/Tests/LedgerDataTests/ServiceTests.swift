import Foundation
import LedgerDomain
import Synchronization
import Testing
@testable import LedgerData

private final class TestNow: Sendable {
    private let value = Mutex(Date(timeIntervalSince1970: 1_000.2509))
    var date: Date {
        get { value.withLock { $0 } }
        set { value.withLock { $0 = newValue } }
    }
}

private func draft(
    category: String = "cat_expense_food",
    details: String = "  Lunch \n",
    minorUnits: Int64 = 1299,
    code: String = " usd "
) throws -> TransactionDraft {
    TransactionDraft(
        minorUnits: minorUnits,
        currencyCode: code,
        type: .expense,
        categoryID: try CategoryID(category),
        details: details,
        date: try LedgerDate(iso8601: "2026-03-01")
    )
}

@Suite struct ServiceTests {
    private let now = TestNow()

    private func service(_ store: LedgerStore) -> TransactionService {
        TransactionService(transactions: store, clock: LedgerClock(now: { [now] in now.date }, timeZone: { .gmt }))
    }

    @Test func createTrimsAssignsAnIdentifierAndStampsMilliseconds() async throws {
        let store = try await LedgerStore.open(.inMemory)
        let created = try await service(store).create(draft())

        #expect(created.details == "Lunch")
        #expect(created.amount.currency.code == "USD")
        #expect(created.id.rawValue == created.id.rawValue.lowercased())
        #expect(created.createdAt == Timestamp(millisecondsSince1970: 1_000_250))
        #expect(created.updatedAt == created.createdAt)
        #expect(try await store.transaction(id: created.id) == created)
    }

    @Test func updateKeepsCreationAndNeverGoesBackInTime() async throws {
        let store = try await LedgerStore.open(.inMemory)
        let service = service(store)
        let created = try await service.create(draft())

        now.date = Date(timeIntervalSince1970: 2_000)
        let later = try await service.update(created.id, draft(details: "Dinner"))
        #expect(later.createdAt == created.createdAt)
        #expect(later.updatedAt.millisecondsSince1970 == 2_000_000)

        now.date = Date(timeIntervalSince1970: 1)
        let earlier = try await service.update(created.id, draft())
        #expect(earlier.updatedAt == created.createdAt)
    }

    @Test func invalidInputAndMissingRowsChangeNothing() async throws {
        let store = try await LedgerStore.open(.inMemory)
        let service = service(store)

        await #expect(throws: LedgerError.categoryNotFound) { try await service.create(draft(category: "none")) }
        await #expect(throws: LedgerError.transactionAmountNotPositive) {
            try await service.create(draft(minorUnits: 0))
        }
        await #expect(throws: LedgerError.invalidCurrency("zz")) { try await service.create(draft(code: "zz")) }
        let missing = try TransactionID("missing")
        await #expect(throws: LedgerError.transactionNotFound) { try await service.update(missing, draft()) }
        await #expect(throws: LedgerError.transactionNotFound) { try await service.delete(missing) }
        #expect(try await store.transactions(in: nil).isEmpty)
    }

    @Test func categoriesAreTrimmedAndKeepTheirBuiltInFlag() async throws {
        let store = try await LedgerStore.open(.inMemory)
        let service = CategoryService(categories: store)

        let draft = CategoryDraft(name: " Pets ", type: .expense, iconKey: "tag", colorKey: "red")
        let pets = try await service.create(draft)
        #expect(pets.name == "Pets")
        #expect(!pets.isBuiltIn)

        let meals = try await service.update(
            CategoryID("cat_expense_food"),
            CategoryDraft(name: "Meals", type: .expense, iconKey: "utensils", colorKey: "amber")
        )
        #expect(meals.isBuiltIn)
    }

    @Test func budgetsAreCreatedChangedAndRemoved() async throws {
        let store = try await LedgerStore.open(.inMemory)
        let service = BudgetService(budgets: store)
        let month = try YearMonth(year: 2026, month: 3)
        let food = try CategoryID("cat_expense_food")

        let created = try await service.create(
            BudgetDraft(categoryID: food, month: month, minorUnits: 500, currencyCode: "USD")
        )
        let changed = try await service.update(
            created.id, BudgetDraft(categoryID: food, month: month, minorUnits: 0, currencyCode: "pkr")
        )
        #expect(try await store.budgets(for: month) == [changed])
        await #expect(throws: LedgerError.budgetNegative) {
            try await service.create(BudgetDraft(categoryID: food, month: month, minorUnits: -1, currencyCode: "USD"))
        }
        try await service.delete(created.id)
        #expect(try await store.budgets(for: month).isEmpty)
    }
}
