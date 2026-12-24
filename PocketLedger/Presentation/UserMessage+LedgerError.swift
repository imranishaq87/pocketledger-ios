import Foundation
import LedgerDomain

extension UserMessage {
    /// The only place that turns errors into copy.
    init(_ error: LedgerError, format: LedgerFormat = LedgerFormat()) {
        self.init(title: Self.title(for: error), detail: Self.detail(for: error, format: format))
    }

    /// For failures that may not be ledger errors.
    static func from(_ error: any Error) -> UserMessage {
        UserMessage((error as? LedgerError) ?? .storage(.read))
    }

    private static func title(for error: LedgerError) -> String {
        switch error {
        case .corruptRecord, .storage(.open), .storage(.read), .amountOverflow:
            String(localized: "Your ledger could not be shown")
        default:
            String(localized: "That could not be done")
        }
    }

    private static func detail(for error: LedgerError, format: LedgerFormat) -> String {
        switch error {
        case .invalidIdentifier, .duplicateIdentifier, .invalidDate, .invalidTimestamps:
            String(localized: "The record is not valid. Please try again.")
        case .invalidCurrency: String(localized: "Choose a supported currency.")
        case .currencyMismatch: String(localized: "Amounts in different currencies cannot be combined.")
        case .amountOverflow: String(localized: "These amounts are too large to total.")
        case .amount(let problem): detail(for: problem)
        case .transactionAmountNotPositive: String(localized: "Enter an amount greater than zero.")
        case .descriptionTooLong: String(localized: "The description can be up to 280 characters.")
        case .transactionNotFound: String(localized: "This transaction no longer exists.")
        case .categoryTypeMismatch: String(localized: "Choose a category of the same type.")
        case .invalidCategoryName: String(localized: "Enter a name of up to 40 characters.")
        case .invalidCategoryKey: String(localized: "Choose an icon and a color.")
        case .builtInCategoryDeletion: String(localized: "Built-in categories cannot be deleted.")
        case .builtInCategoryTypeChange: String(localized: "Built-in categories keep their original type.")
        case .categoryInUse(let transactions, let budgets): inUse(transactions: transactions, budgets: budgets)
        case .categoryTypeChangeInUse:
            String(localized: "The type cannot change while transactions or budgets use this category.")
        case .categoryNotFound: String(localized: "This category no longer exists.")
        case .budgetNegative: String(localized: "A budget cannot be negative.")
        case .budgetRequiresExpenseCategory: String(localized: "Budgets apply to expense categories only.")
        case .duplicateBudget(let month):
            String(localized: "This category already has a budget for \(format.month(month)).")
        case .budgetNotFound: String(localized: "This budget no longer exists.")
        case .corruptRecord: String(localized: "A saved record is damaged. Nothing has been changed.")
        case .storage(.write): String(localized: "Your change could not be saved. Please try again.")
        case .storage: String(localized: "Please try again.")
        }
    }

    private static func detail(for problem: AmountProblem) -> String {
        switch problem {
        case .notPositive: String(localized: "Enter a positive amount.")
        case .multipleSeparators: String(localized: "Enter one decimal separator.")
        case .invalidCharacter: String(localized: "Use only digits and a decimal separator.")
        case .tooManyDecimals(0, let code): String(localized: "\(code) has no decimal places.")
        case .tooManyDecimals(let maximum, let code):
            String(localized: "Use at most \(maximum) decimal places for \(code).")
        case .tooLarge: String(localized: "That amount is too large.")
        }
    }

    private static func inUse(transactions: Int, budgets: Int) -> String {
        if transactions == 0 {
            return String(localized: "This category is used by a budget. Delete the budget first.")
        }
        if budgets == 0 {
            return String(localized: "This category still has transactions, so it is kept.")
        }
        return String(localized: "This category is used by transactions and budgets, so it is kept.")
    }
}
