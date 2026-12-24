import Foundation
import LedgerDomain
import Observation

/// Which transaction an editor presentation is for.
enum EditorRoute: Identifiable, Hashable {
    case new
    case edit(TransactionID)

    var id: String {
        switch self {
        case .new: "new"
        case .edit(let id): id.rawValue
        }
    }
}

/// The state of one presentation of the editor. A new one is made each time.
@Observable
final class TransactionEditorViewModel {
    enum Phase: Equatable {
        case loading
        case editing
        case missing
        case failed(UserMessage)
    }

    private struct Snapshot: Equatable {
        var type: TransactionType
        var amountText: String
        var currencyCode: String
        var categoryID: CategoryID?
        var details: String
        var date: LedgerDate
    }

    let route: EditorRoute
    let format: LedgerFormat
    private(set) var phase = Phase.loading
    private(set) var categories: [LedgerDomain.Category] = []
    private(set) var type = TransactionType.expense
    private(set) var isSaving = false
    private(set) var errorMessage: String?

    var amountText = "" { didSet { errorMessage = nil } }
    var currencyCode = "USD" { didSet { errorMessage = nil } }
    var categoryID: CategoryID? { didSet { errorMessage = nil } }
    var details = "" { didSet { errorMessage = nil } }
    var date: LedgerDate { didSet { errorMessage = nil } }

    private var original: Snapshot?
    private let dependencies: AppDependencies

    init(route: EditorRoute, dependencies: AppDependencies, format: LedgerFormat? = nil) {
        self.route = route
        self.dependencies = dependencies
        self.format = format ?? LedgerFormat(timeZone: dependencies.clock.timeZone())
        date = dependencies.clock.today()
    }

    var isEditing: Bool { route != .new }

    /// The categories that can be chosen for the current type, in list order.
    var choices: [LedgerDomain.Category] { categories.filter { $0.type == type } }

    var hasChanges: Bool {
        guard let original else { return false }
        return snapshot != original
    }

    func load() async {
        phase = .loading
        do {
            categories = try await dependencies.categories.categories()
            if case .edit(let id) = route {
                guard let existing = try await dependencies.transactions.transaction(id: id) else {
                    phase = .missing
                    return
                }
                fill(from: existing)
            } else {
                categoryID = choices.first?.id
            }
            original = snapshot
            phase = .editing
        } catch {
            phase = .failed(UserMessage(error, format: format))
        }
    }

    func select(type newType: TransactionType) {
        guard newType != type else { return }
        type = newType
        categoryID = choices.first?.id
    }

    /// `true` when the transaction was stored and the editor can close.
    func save() async -> Bool {
        guard phase == .editing, !isSaving else { return false }
        guard let categoryID else {
            errorMessage = missingCategoryMessage
            return false
        }
        isSaving = true
        defer { isSaving = false }
        do {
            let currency = try Currency(code: currencyCode)
            let draft = TransactionDraft(
                minorUnits: try AmountParser.minorUnits(from: amountText, currency: currency),
                currencyCode: currency.code,
                type: type,
                categoryID: categoryID,
                details: details,
                date: date
            )
            if case .edit(let id) = route {
                try await dependencies.transactionService.update(id, draft)
            } else {
                try await dependencies.transactionService.create(draft)
            }
            return true
        } catch {
            show(error)
            return false
        }
    }

    func delete() async -> Bool {
        guard case .edit(let id) = route, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            try await dependencies.transactionService.delete(id)
            return true
        } catch {
            show(error)
            return false
        }
    }

    var missingCategoryMessage: String {
        guard choices.isEmpty else { return String(localized: "Choose a category") }
        return type == .expense
            ? String(localized: "No expense categories yet. Create one first.")
            : String(localized: "No income categories yet. Create one first.")
    }

    private var snapshot: Snapshot {
        Snapshot(
            type: type,
            amountText: amountText,
            currencyCode: currencyCode,
            categoryID: categoryID,
            details: details,
            date: date
        )
    }

    private func fill(from transaction: LedgerDomain.Transaction) {
        type = transaction.type
        amountText = format.inputText(transaction.amount)
        currencyCode = transaction.amount.currency.code
        categoryID = transaction.categoryID
        details = transaction.details
        date = transaction.date
    }

    private func show(_ error: any Error) {
        errorMessage = UserMessage((error as? LedgerError) ?? .storage(.write), format: format).detail
    }
}
