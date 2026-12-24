import LedgerDomain
import Testing
@testable import PocketLedger

@Suite struct CategoryFormViewModelTests {
    private func form(_ route: CategoryRoute, _ dependencies: AppDependencies) async -> CategoryFormViewModel {
        let model = CategoryFormViewModel(route: route, dependencies: dependencies)
        await model.load()
        return model
    }

    @Test func aNewCategoryHasDefaultsAndKeepsInputWhenSavingFails() async throws {
        let dependencies = try await makeDependencies()
        let model = await form(.new, dependencies)
        #expect(model.type == .expense)
        #expect([model.iconKey, model.colorKey] == ["tag", "green"])
        #expect(!model.hasChanges)

        model.name = "   "
        #expect(await model.save() == false)
        #expect(model.errorMessage == "Enter a name of up to 40 characters.")
        #expect(model.name == "   ")

        model.name = " Pets "
        #expect(await model.save())
        #expect(try await dependencies.categories.categories().contains { $0.name == "Pets" })
    }

    @Test func aUsedCategoryIsNotDeleted() async throws {
        let dependencies = try await makeDependencies()
        let pets = try await dependencies.categoryService.create(
            CategoryDraft(name: "Pets", type: .expense, iconKey: "tag", colorKey: "red")
        )
        try await dependencies.add(100, category: pets.id.rawValue)
        let model = await form(.edit(pets.id), dependencies)

        #expect(await model.delete() == false)
        #expect(model.errorMessage == "This category still has transactions, so it is kept.")
        model.type = .income
        #expect(await model.save() == false)
        #expect(try await dependencies.categories.category(id: pets.id) == pets)
    }

    @Test func aBuiltInCanBeRenamed() async throws {
        let dependencies = try await makeDependencies()
        let model = await form(.edit(try CategoryID(food)), dependencies)
        #expect(model.isBuiltIn)
        model.name = "Meals"
        #expect(await model.save())
    }
}

@Suite struct BudgetViewModelTests {
    private let december = try? YearMonth(year: 2026, month: 12)

    private func budgets(_ dependencies: AppDependencies) async -> BudgetsViewModel {
        let model = BudgetsViewModel(dependencies: dependencies, format: english)
        await model.reload()
        return model
    }

    // Fails when nothing is loaded, so "no rows" cannot be mistaken for a failure.
    private func rows(_ model: BudgetsViewModel) -> [BudgetRowContent] {
        guard case .loaded(let content) = model.state else {
            Issue.record("not loaded")
            return []
        }
        return content.rows
    }

    private func form(_ route: BudgetRoute, _ dependencies: AppDependencies) async -> BudgetFormViewModel {
        let model = BudgetFormViewModel(route: route, dependencies: dependencies, format: english)
        await model.load()
        return model
    }

    @Test func progressCountsOnlyTheBudgetCurrencyAndMonth() async throws {
        let dependencies = try await makeDependencies()
        let month = try #require(december)
        let creating = await form(.new(month), dependencies)
        creating.categoryID = try CategoryID(food)
        creating.amountText = "10"
        #expect(await creating.save())
        try await dependencies.add(400)
        try await dependencies.add(900, "PKR")
        try await dependencies.add(900, date: "2026-11-30")

        let model = await budgets(dependencies)
        #expect(rows(model).map(\.status) == ["40% used"])
        #expect(rows(model).first?.remaining.hasSuffix("6.00") == true)

        try await dependencies.add(700)
        await model.reload()
        #expect(rows(model).map(\.status) == ["Over budget"])
        #expect(rows(model).first?.remaining.hasPrefix("Over by") == true)
        #expect(rows(model).first?.fraction == 1)

        await model.showPrevious()
        #expect(rows(model).isEmpty)
        #expect(model.monthTitle == "November 2026")
    }

    @Test func aSecondBudgetForTheSameSlotIsRefusedAndKeptInTheForm() async throws {
        let dependencies = try await makeDependencies()
        let month = try #require(december)
        for expected in [true, false] {
            let model = await form(.new(month), dependencies)
            model.amountText = "5"
            #expect(await model.save() == expected)
            if !expected {
                #expect(model.errorMessage == "This category already has a budget for December 2026.")
                #expect(model.amountText == "5")
            }
        }
    }

    @Test func zeroIsAllowedAndEditingChangesTheSameBudget() async throws {
        let dependencies = try await makeDependencies()
        let month = try #require(december)
        let creating = await form(.new(month), dependencies)
        creating.amountText = "0"
        #expect(await creating.save())
        let budget = try #require(try await dependencies.budgets.budgets(for: month).first)

        let editing = await form(.edit(budget.id), dependencies)
        #expect(editing.amountText == "0.00")
        editing.amountText = "25"
        #expect(await editing.save())
        #expect(try await dependencies.budgets.budgets(for: month).map(\.amount.minorUnits) == [2500])
        #expect(await editing.delete())
        #expect(try await dependencies.budgets.budgets(for: month).isEmpty)
    }
}
