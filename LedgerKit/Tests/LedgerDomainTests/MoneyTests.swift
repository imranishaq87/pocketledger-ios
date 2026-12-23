import Testing
@testable import LedgerDomain

private func money(_ minorUnits: Int64, _ code: String = "USD") throws -> Money {
    Money(minorUnits: minorUnits, currency: try Currency(code: code))
}

@Suite struct CurrencyTests {
    @Test func theTableIsPinned() {
        let byDigits = Dictionary(grouping: Currency.supported, by: \.fractionDigits).mapValues(\.count)
        #expect(Currency.supported.count == 155)
        #expect(byDigits == [0: 16, 2: 132, 3: 7])
        #expect(Currency.supported.map(\.code) == Currency.supported.map(\.code).sorted())
    }

    @Test(arguments: [("USD", 2), ("PKR", 2), ("IDR", 2), ("HUF", 2), ("LBP", 2), ("JPY", 0), ("KWD", 3)])
    func decimalsFollowISO4217(code: String, digits: Int) throws {
        #expect(try Currency(code: code).fractionDigits == digits)
    }

    @Test func codesAreTrimmedAndUppercased() throws {
        #expect(try Currency(code: " pkr\n").code == "PKR")
    }

    @Test(arguments: ["", "US", "ABC", "XXX", "XAU", "US D"])
    func unsupportedCodesAreRejected(code: String) {
        #expect(throws: LedgerError.invalidCurrency(code)) { try Currency(code: code) }
    }
}

@Suite struct MoneyTests {
    @Test func sameCurrencyAmountsCombine() throws {
        #expect(try money(150).adding(money(50)) == money(200))
        #expect(try money(150).subtracting(money(200)) == money(-50))
        #expect(try money(150).negated() == money(-150))
    }

    @Test func currenciesAreNeverMixed() throws {
        let dollars = try money(1)
        let euros = try money(1, "EUR")
        #expect(throws: LedgerError.currencyMismatch("USD", "EUR")) { try dollars.adding(euros) }
        #expect(throws: LedgerError.currencyMismatch("USD", "EUR")) { try dollars.subtracting(euros) }
    }

    @Test func overflowFailsInsteadOfWrapping() throws {
        let largest = try money(.max)
        let smallest = try money(.min)
        let one = try money(1)
        #expect(throws: LedgerError.amountOverflow) { try largest.adding(one) }
        #expect(throws: LedgerError.amountOverflow) { try smallest.subtracting(one) }
        #expect(throws: LedgerError.amountOverflow) { try smallest.negated() }
    }
}
