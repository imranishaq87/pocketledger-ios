import Foundation
import LedgerDomain
import Testing
@testable import PocketLedger

private func format(_ locale: String) throws -> LedgerFormat {
    LedgerFormat(locale: Locale(identifier: locale), timeZone: try #require(TimeZone(identifier: "Asia/Karachi")))
}

private func money(_ minorUnits: Int64, _ code: String = "USD") throws -> Money {
    Money(minorUnits: minorUnits, currency: try Currency(code: code))
}

// Currency formats separate with no-break spaces.
private func plain(_ text: String) -> String {
    text.replacingOccurrences(of: "\u{A0}", with: " ")
}

@Suite struct LedgerFormatTests {
    @Test func amountsKeepTheCodeAndEveryDecimal() throws {
        let english = try format("en_US")
        #expect(plain(english.amount(try money(1250))) == "USD 12.50")
        #expect(plain(english.amount(try money(120_000, "PKR"))) == "PKR 1,200.00")
        #expect(plain(english.amount(try money(1200, "JPY"))) == "JPY 1,200")
        #expect(plain(english.amount(try money(1, "KWD"))) == "KWD 0.001")
        #expect(plain(try format("de_DE").amount(try money(1250))) == "12,50 USD")
    }

    @Test func theLargestAmountIsExact() throws {
        let text = try format("en_US").amount(try money(.max))
        #expect(plain(text) == "USD 92,233,720,368,547,758.07")
    }

    @Test(arguments: [("ar_EG", "١٢"), ("ur_PK", "12")])
    func otherLocalesFormatWithTheirDigits(locale: String, digits: String) throws {
        #expect(try format(locale).amount(money(1250)).contains(digits))
    }

    @Test func formTextUsesTheLocaleSeparator() throws {
        #expect(try format("de_DE").inputText(money(123_450)) == "1234,50")
        #expect(try format("en_US").inputText(money(123_450)) == "1234.50")
    }

    @Test func days() throws {
        let english = try format("en_US")
        let today = try LedgerDate(iso8601: "2027-01-01")
        #expect(english.dayTitle(today, today: today) == "Today")
        #expect(english.dayTitle(try LedgerDate(iso8601: "2026-12-31"), today: today) == "Yesterday")
        #expect(english.dayTitle(try LedgerDate(iso8601: "2026-12-24"), today: today).contains("2026"))
        #expect(english.shortDate(try LedgerDate(iso8601: "2027-03-05"), today: today) == "Mar 5")
    }

    @Test func monthsStayGregorianWhateverTheDeviceCalendar() throws {
        let thai = try format("th_TH@calendar=buddhist")
        #expect(thai.month(try YearMonth(year: 2026, month: 12)).contains("2026"))
        #expect(try format("en_US").month(YearMonth(year: 2026, month: 12)) == "December 2026")
    }
}

@Suite struct UserMessageTests {
    nonisolated private static let errors: [LedgerError] = [
        .invalidIdentifier, .duplicateIdentifier, .invalidCurrency("x"), .currencyMismatch("USD", "EUR"),
        .amountOverflow, .amount(.notPositive), .amount(.multipleSeparators), .amount(.invalidCharacter),
        .amount(.tooManyDecimals(maximum: 2, currencyCode: "USD")), .amount(.tooLarge),
        .transactionAmountNotPositive, .descriptionTooLong, .transactionNotFound, .categoryTypeMismatch,
        .invalidCategoryName, .invalidCategoryKey, .builtInCategoryDeletion, .builtInCategoryTypeChange,
        .categoryInUse(transactions: 1, budgets: 0), .categoryTypeChangeInUse(transactions: 0, budgets: 1),
        .categoryNotFound, .budgetNegative, .budgetRequiresExpenseCategory, .budgetNotFound, .invalidDate,
        .invalidTimestamps, .corruptRecord(entity: "budget", id: "secret-id"), .storage(.write)
    ]

    @Test(arguments: errors)
    func everyErrorHasCopyWithoutInternalDetail(error: LedgerError) {
        let message = UserMessage(error)
        #expect(!message.title.isEmpty)
        #expect(!message.detail.isEmpty)
        #expect(!message.detail.contains("secret-id"))
    }

    @Test func aBudgetOnlyCategoryBlamesTheBudget() {
        let message = UserMessage(.categoryInUse(transactions: 0, budgets: 1))
        #expect(message.detail == "This category is used by a budget. Delete the budget first.")
    }
}
