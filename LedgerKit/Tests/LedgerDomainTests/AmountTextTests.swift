import Testing
@testable import LedgerDomain

private func parse(_ text: String, _ code: String = "USD") throws -> Int64 {
    try AmountParser.minorUnits(from: text, currency: Currency(code: code))
}

@Suite struct AmountParserTests {
    @Test(arguments: [
        ("12.99", "USD", Int64(1299)), ("12,99", "USD", 1299), ("12\u{66B}99", "USD", 1299),
        (" 7 ", "USD", 700), (".5", "USD", 50), ("12.", "USD", 1200), (".", "USD", 0), ("007", "USD", 700),
        ("1000", "JPY", 1000), ("12.", "JPY", 12), ("1,234", "KWD", 1234),
        ("١٢٫٥", "USD", 1250), ("۴۲", "PKR", 4200),
        ("92233720368547758.07", "USD", Int64.max)
    ])
    func readsValidAmounts(text: String, code: String, expected: Int64) throws {
        #expect(try parse(text, code) == expected)
    }

    @Test(arguments: [
        ("", AmountProblem.notPositive), ("   ", .notPositive), ("-1", .notPositive), ("+1", .notPositive),
        ("1.2.3", .multipleSeparators), ("1,234.50", .multipleSeparators), ("a.b.c", .multipleSeparators),
        ("12a", .invalidCharacter), ("1 000", .invalidCharacter), ("$5", .invalidCharacter),
        ("½", .invalidCharacter), ("1\u{301}", .invalidCharacter),
        ("1,234", .tooManyDecimals(maximum: 2, currencyCode: "USD")),
        ("1.000", .tooManyDecimals(maximum: 2, currencyCode: "USD")),
        ("92233720368547758.08", .tooLarge), ("99999999999999999999", .tooLarge)
    ])
    func rejectsInvalidAmounts(text: String, problem: AmountProblem) {
        #expect(throws: LedgerError.amount(problem)) { try parse(text) }
    }

    @Test func currenciesWithoutDecimalsRejectAny() {
        #expect(throws: LedgerError.amount(.tooManyDecimals(maximum: 0, currencyCode: "JPY"))) {
            try parse("1.0", "JPY")
        }
    }
}

@Suite struct PlainTextTests {
    @Test(arguments: [
        (Int64(1250), "USD", "12.50"), (5, "USD", "0.05"), (0, "USD", "0.00"), (-5, "USD", "-0.05"),
        (1000, "JPY", "1000"), (1, "KWD", "0.001"), (Int64.min, "USD", "-92233720368547758.08")
    ])
    func formatsEveryValue(minorUnits: Int64, code: String, expected: String) throws {
        let amount = Money(minorUnits: minorUnits, currency: try Currency(code: code))
        #expect(amount.plainText == expected)
    }

    @Test(arguments: ["USD", "JPY", "KWD"])
    func whatIsWrittenCanBeReadBack(code: String) throws {
        let amount = Money(minorUnits: 123_456, currency: try Currency(code: code))
        #expect(try parse(amount.plainText, code) == amount.minorUnits)
    }
}
