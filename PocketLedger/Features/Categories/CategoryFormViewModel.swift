import LedgerDomain
import Observation

enum CategoryRoute: Identifiable, Hashable {
    case new
    case edit(CategoryID)

    var id: String {
        switch self {
        case .new: "new"
        case .edit(let id): id.rawValue
        }
    }
}

@Observable
final class CategoryFormViewModel {
    enum Phase: Equatable {
        case loading
        case editing
        case missing(UserMessage)
        case failed(UserMessage)
    }

    let route: CategoryRoute
    private(set) var phase = Phase.loading
    private(set) var isBuiltIn = false
    private(set) var isSaving = false
    private(set) var errorMessage: String?

    var name = "" { didSet { errorMessage = nil } }
    var type = TransactionType.expense { didSet { errorMessage = nil } }
    var iconKey = "tag" { didSet { errorMessage = nil } }
    var colorKey = "green" { didSet { errorMessage = nil } }

    private var original: [String] = []
    private let dependencies: AppDependencies

    init(route: CategoryRoute, dependencies: AppDependencies) {
        self.route = route
        self.dependencies = dependencies
    }

    var isEditing: Bool { route != .new }
    var hasChanges: Bool { phase == .editing && fields != original }
    private var fields: [String] { [name, type.rawValue, iconKey, colorKey] }

    func load() async {
        phase = .loading
        do {
            if case .edit(let id) = route {
                guard let category = try await dependencies.categories.category(id: id) else {
                    phase = .missing(UserMessage(.categoryNotFound))
                    return
                }
                name = category.name
                type = category.type
                iconKey = category.iconKey
                colorKey = category.colorKey
                isBuiltIn = category.isBuiltIn
            }
            original = fields
            phase = .editing
        } catch {
            phase = .failed(UserMessage.from(error))
        }
    }

    /// `true` when stored. On failure the form stays open with its input.
    func save() async -> Bool {
        await perform {
            let draft = CategoryDraft(name: self.name, type: self.type, iconKey: self.iconKey, colorKey: self.colorKey)
            if case .edit(let id) = self.route {
                try await self.dependencies.categoryService.update(id, draft)
            } else {
                try await self.dependencies.categoryService.create(draft)
            }
        }
    }

    func delete() async -> Bool {
        guard case .edit(let id) = route else { return false }
        return await perform {
            try await self.dependencies.categoryService.delete(id)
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
            errorMessage = UserMessage((error as? LedgerError) ?? .storage(.write)).detail
            return false
        }
    }
}
