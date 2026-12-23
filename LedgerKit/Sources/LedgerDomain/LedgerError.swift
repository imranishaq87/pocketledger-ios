/// Why an amount typed by the user could not be read.
public enum AmountProblem: Equatable, Sendable {
    case notPositive
    case multipleSeparators
    case invalidCharacter
    case tooManyDecimals(maximum: Int, currencyCode: String)
    case tooLarge
}

public enum StorageProblem: Equatable, Sendable {
    case open
    case read
    case write
}

/// Every failure the ledger reports. It carries data only; user-facing copy belongs to presentation.
public enum LedgerError: Error, Equatable, Sendable {
    case invalidIdentifier
    case duplicateIdentifier
    case invalidCurrency(String)
    case currencyMismatch(String, String)
    case amountOverflow
    case amount(AmountProblem)
    case transactionAmountNotPositive
    case descriptionTooLong
    case transactionNotFound
    case categoryTypeMismatch
    case invalidCategoryName
    case invalidCategoryKey
    case builtInCategoryDeletion
    case builtInCategoryTypeChange
    case categoryInUse(transactions: Int, budgets: Int)
    case categoryTypeChangeInUse(transactions: Int, budgets: Int)
    case categoryNotFound
    case budgetNegative
    case budgetRequiresExpenseCategory
    case duplicateBudget(YearMonth)
    case budgetNotFound
    case invalidDate
    case invalidTimestamps
    case corruptRecord(entity: String, id: String)
    case storage(StorageProblem)
}
