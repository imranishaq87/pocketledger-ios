import LedgerDomain
import Observation

enum BudgetRoute: Identifiable, Hashable {
    case new(YearMonth)
    case edit(BudgetID)

    var id: String {
        switch self {
        case .new(let month): "new \(month.key)"
        case .edit(let id): id.rawValue
        }
    }
}

@Observable
final class BudgetFormViewModel {
    enum Phase: Equatable {
        case loading
        case editing
        case missing(UserMessage)
        case failed(UserMessage)
    }

    let route: BudgetRoute
    let format: LedgerFormat
    private(set) var phase = Phase.loading
    private(set) var categories: [LedgerDomain.Category] = []
    private(set) var month: YearMonth?
    private(set) var isSaving = false
    private(set) var errorMessage: String?

    var categoryID: CategoryID? { didSet { errorMessage = nil } }
    var amountText = "" { didSet { errorMessage = nil } }
    var currencyCode = "USD" { didSet { errorMessage = nil } }

    private var original: [String] = []
    private let dependencies: AppDependencies

    init(route: BudgetRoute, dependencies: AppDependencies, format: LedgerFormat? = nil) {
        self.route = route
        self.dependencies = dependencies
        self.format = format ?? LedgerFormat(timeZone: dependencies.clock.timeZone())
    }

    var isEditing: Bool {
        if case .edit = route { true } else { false }
    }

    var hasChanges: Bool { phase == .editing && fields != original }
    private var fields: [String] { [categoryID?.rawValue ?? "", amountText, currencyCode] }

    func load() async {
        phase = .loading
        do {
            categories = try await dependencies.categories.categories().filter { $0.type == .expense }
            switch route {
            case .new(let month):
                self.month = month
                categoryID = categories.first?.id
            case .edit(let id):
                guard let budget = try await dependencies.budgets.budget(id: id) else {
                    phase = .missing(UserMessage(.budgetNotFound))
                    return
                }
                month = budget.month
                categoryID = budget.categoryID
                amountText = format.inputText(budget.amount)
                currencyCode = budget.amount.currency.code
            }
            original = fields
            phase = .editing
        } catch {
            phase = .failed(UserMessage.from(error))
        }
    }

    func save() async -> Bool {
        guard let month else { return false }
        guard let categoryID else {
            errorMessage = String(localized: "Choose a category")
            return false
        }
        return await perform {
            let currency = try Currency(code: self.currencyCode)
            let draft = BudgetDraft(
                categoryID: categoryID,
                month: month,
                minorUnits: try AmountParser.minorUnits(from: self.amountText, currency: currency),
                currencyCode: currency.code
            )
            if case .edit(let id) = self.route {
                try await self.dependencies.budgetService.update(id, draft)
            } else {
                try await self.dependencies.budgetService.create(draft)
            }
        }
    }

    func delete() async -> Bool {
        guard case .edit(let id) = route else { return false }
        return await perform {
            try await self.dependencies.budgetService.delete(id)
        }
    }

    private func perform(_ work: () async throws -> Void) async -> Bool {
        guard phase == .editing, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            try await work()
            return true
        } catch {
            errorMessage = UserMessage((error as? LedgerError) ?? .storage(.write), format: format).detail
            return false
        }
    }
}
