/// Reads an amount typed by the user into minor units, without rounding.
public enum AmountParser {
    // Point, comma and the Arabic decimal separator. Grouping separators are not supported.
    private static let separators: Set<Unicode.Scalar> = [".", ",", "\u{66B}"]

    /// Zero is a valid result; whether zero is allowed depends on what is being entered.
    public static func minorUnits(from input: String, currency: Currency) throws(LedgerError) -> Int64 {
        let text = trimmed(input)
        guard let first = text.first, first != "-", first != "+" else { throw .amount(.notPositive) }
        let parts = text.split(omittingEmptySubsequences: false) { separators.contains($0) }
        guard parts.count <= 2 else { throw .amount(.multipleSeparators) }
        let whole = try digits(parts[0])
        var fraction = try digits(parts.count == 2 ? parts[1] : parts[0].prefix(0))
        guard fraction.count <= currency.fractionDigits else {
            throw .amount(.tooManyDecimals(maximum: currency.fractionDigits, currencyCode: currency.code))
        }
        fraction += repeatElement(0, count: currency.fractionDigits - fraction.count)
        return try value(of: whole + fraction)
    }

    private static func trimmed(_ input: String) -> Substring.UnicodeScalarView {
        var text = input.unicodeScalars[...]
        while text.first?.properties.isWhitespace == true { text.removeFirst() }
        while text.last?.properties.isWhitespace == true { text.removeLast() }
        return text
    }

    // Any Unicode decimal digit is accepted.
    private static func digits(_ text: Substring.UnicodeScalarView) throws(LedgerError) -> [Int64] {
        var digits: [Int64] = []
        for scalar in text {
            guard scalar.properties.generalCategory == .decimalNumber,
                  let digit = scalar.properties.numericValue
            else { throw .amount(.invalidCharacter) }
            digits.append(Int64(digit))
        }
        return digits
    }

    private static func value(of digits: [Int64]) throws(LedgerError) -> Int64 {
        var value: Int64 = 0
        for digit in digits {
            let (shifted, shiftOverflow) = value.multipliedReportingOverflow(by: 10)
            let (sum, sumOverflow) = shifted.addingReportingOverflow(digit)
            guard !shiftOverflow, !sumOverflow else { throw .amount(.tooLarge) }
            value = sum
        }
        return value
    }
}

public extension Money {
    /// The amount without code or grouping, with a point and all the currency's decimals: `-12.50`.
    var plainText: String {
        let places = currency.fractionDigits
        var digits = String(minorUnits.magnitude)
        if places > 0 {
            digits = String(repeating: "0", count: max(0, places + 1 - digits.count)) + digits
            digits.insert(".", at: digits.index(digits.endIndex, offsetBy: -places))
        }
        return minorUnits < 0 ? "-" + digits : digits
    }
}
