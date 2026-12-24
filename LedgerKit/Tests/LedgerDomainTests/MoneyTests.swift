import Testing
@testable import LedgerDomain

private func money(_ minorUnits: Int64, _ code: String = "USD") throws -> Money {
    Money(minorUnits: minorUnits, currency: try Currency(code: code))
}

@Suite struct CurrencyTests {
    // Written out in full: moving a code between groups would silently rescale stored money.
    @Test func theTableIsPinned() {
        let expected: [Int: String] = [
            0: """
            BIF CLP DJF GNF ISK JPY KMF KRW PYG RWF UGX VND VUV XAF XOF XPF
            """,
            2: """
            AED AFN ALL AMD AOA ARS AUD AWG AZN BAM BBD BDT BMD BND BOB BRL BSD BTN BWP BYN
            BZD CAD CDF CHF CNY COP CRC CUP CVE CZK DKK DOP DZD EGP ERN ETB EUR FJD FKP GBP
            GEL GHS GIP GMD GTQ GYD HKD HNL HTG HUF IDR ILS INR IRR JMD KES KGS KHR KPW KYD
            KZT LAK LBP LKR LRD LSL MAD MDL MGA MKD MMK MNT MOP MRU MUR MVR MWK MXN MYR MZN
            NAD NGN NIO NOK NPR NZD PAB PEN PGK PHP PKR PLN QAR RON RSD RUB SAR SBD SCR SDG
            SEK SGD SHP SLE SOS SRD SSP STN SVC SYP SZL THB TJS TMT TOP TRY TTD TWD TZS UAH
            USD UYU UZS VED VES WST XCD XCG YER ZAR ZMW ZWG
            """,
            3: """
            BHD IQD JOD KWD LYD OMR TND
            """
        ]
        let actual = Dictionary(grouping: Currency.supported, by: \.fractionDigits)
            .mapValues { $0.map(\.code) }
        #expect(actual == expected.mapValues { $0.split(whereSeparator: \.isWhitespace).map(String.init) })
        #expect(Currency.supported.count == 155)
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
