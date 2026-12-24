import Foundation
import LedgerDomain
import Testing
@testable import PocketLedger

/// An empty in-memory ledger with the built-in categories and a fixed clock.
func makeDependencies(now: String = "2026-12-24T07:00:00Z") async throws -> AppDependencies {
    let date = try Date(now, strategy: .iso8601)
    return try await AppDependencies.open(LaunchOptions(usesInMemoryStore: true, fixedNow: date))
}

let english = LedgerFormat(locale: Locale(identifier: "en_US"), timeZone: .gmt)
let food = "cat_expense_food"
let salary = "cat_income_salary"

extension AppDependencies {
    @discardableResult
    func add(
        _ minorUnits: Int64,
        _ code: String = "USD",
        type: TransactionType = .expense,
        category: String = food,
        date: String = "2026-12-24",
        details: String = ""
    ) async throws -> LedgerDomain.Transaction {
        try await transactionService.create(TransactionDraft(
            minorUnits: minorUnits,
            currencyCode: code,
            type: type,
            categoryID: CategoryID(category),
            details: details,
            date: LedgerDate(iso8601: date)
        ))
    }
}

/// Yields until `condition` holds, failing after two seconds.
func waitUntil(_ condition: () -> Bool) async throws {
    let deadline = ContinuousClock.now + .seconds(2)
    while !condition() {
        try #require(ContinuousClock.now < deadline, "condition never held")
        try await Task.sleep(for: .milliseconds(5))
    }
}
