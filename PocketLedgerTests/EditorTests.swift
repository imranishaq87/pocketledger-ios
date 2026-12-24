import LedgerDomain
import Testing
@testable import PocketLedger

@Suite struct TransactionEditorViewModelTests {
    private func editor(_ route: EditorRoute, _ dependencies: AppDependencies) async -> TransactionEditorViewModel {
        let model = TransactionEditorViewModel(route: route, dependencies: dependencies, format: english)
        await model.load()
        return model
    }

    @Test func aNewTransactionStartsAsAnExpenseTodayInTheFirstCategory() async throws {
        let model = await editor(.new, try await makeDependencies())
        #expect(model.phase == .editing)
        #expect(model.type == .expense)
        #expect(model.currencyCode == "USD")
        #expect(model.date.iso8601 == "2026-12-24")
        #expect(model.categoryID?.rawValue == "cat_expense_bills")
        #expect(!model.hasChanges)
    }

    @Test func changingTypeSelectsTheFirstCategoryOfThatType() async throws {
        let model = await editor(.new, try await makeDependencies())
        model.categoryID = try CategoryID(food)
        model.select(type: .income)
        #expect(model.categoryID?.rawValue == "cat_income_other")
        model.select(type: .expense)
        #expect(model.categoryID?.rawValue == "cat_expense_bills")
    }

    @Test func savingCreatesOneTransaction() async throws {
        let dependencies = try await makeDependencies()
        let model = await editor(.new, dependencies)
        model.amountText = "12.50"
        model.details = " Lunch "
        #expect(model.hasChanges)

        async let first = model.save()
        async let second = model.save()
        let results = await [first, second]

        #expect(results.filter { $0 }.count == 1)
        let rows = try await dependencies.transactions.transactions(in: nil)
        #expect(rows.map(\.amount.minorUnits) == [1250])
        #expect(rows.first?.details == "Lunch")
    }

    @Test(arguments: [
        ("", "Enter a positive amount."),
        ("0", "Enter an amount greater than zero."),
        ("1.999", "Use at most 2 decimal places for USD.")
    ])
    func invalidAmountsShowAnErrorThatClearsOnEditing(amount: String, message: String) async throws {
        let model = await editor(.new, try await makeDependencies())
        model.amountText = amount
        #expect(await model.save() == false)
        #expect(model.errorMessage == message)
        model.details = "x"
        #expect(model.errorMessage == nil)
    }

    @Test func savingWithoutACategoryAsksForOne() async throws {
        let model = await editor(.new, try await makeDependencies())
        model.categoryID = nil
        model.amountText = "1"
        #expect(await model.save() == false)
        #expect(model.errorMessage == "Choose a category")
    }

    @Test func editingPrefillsAndUpdatesTheSameRow() async throws {
        let dependencies = try await makeDependencies()
        let row = try await dependencies.add(1250, "PKR", date: "2026-11-02", details: "Tea")
        let model = await editor(.edit(row.id), dependencies)
        #expect(model.amountText == "12.50")
        #expect(model.currencyCode == "PKR")
        #expect(model.date.iso8601 == "2026-11-02")
        #expect(!model.hasChanges)

        model.amountText = "20"
        #expect(await model.save())
        let rows = try await dependencies.transactions.transactions(in: nil)
        #expect(rows.map(\.id) == [row.id])
        #expect(rows.first?.amount.minorUnits == 2000)
    }

    @Test func deletingRemovesTheRow() async throws {
        let dependencies = try await makeDependencies()
        let row = try await dependencies.add(100)
        let model = await editor(.edit(row.id), dependencies)
        #expect(await model.delete())
        #expect(try await dependencies.transactions.transactions(in: nil).isEmpty)
    }

    @Test func aDeletedTransactionIsReportedMissing() async throws {
        let model = await editor(.edit(try TransactionID("gone")), try await makeDependencies())
        #expect(model.phase == .missing)
        #expect(await model.save() == false)
    }

    @Test func twoPresentationsShareNothing() async throws {
        let dependencies = try await makeDependencies()
        let first = await editor(.new, dependencies)
        first.amountText = "5"
        _ = await first.save()
        let second = await editor(.new, dependencies)
        #expect(second.amountText.isEmpty)
        #expect(!second.hasChanges)
    }
}
