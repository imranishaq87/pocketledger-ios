/// An amount in integer minor units of one currency. Arithmetic never mixes currencies or wraps.
public struct Money: Hashable, Sendable {
    public let minorUnits: Int64
    public let currency: Currency

    public init(minorUnits: Int64, currency: Currency) {
        self.minorUnits = minorUnits
        self.currency = currency
    }

    public func adding(_ other: Money) throws(LedgerError) -> Money {
        try combining(other) { $0.addingReportingOverflow($1) }
    }

    public func subtracting(_ other: Money) throws(LedgerError) -> Money {
        try combining(other) { $0.subtractingReportingOverflow($1) }
    }

    public func negated() throws(LedgerError) -> Money {
        let (value, overflow) = Int64(0).subtractingReportingOverflow(minorUnits)
        guard !overflow else { throw .amountOverflow }
        return Money(minorUnits: value, currency: currency)
    }

    private func combining(
        _ other: Money,
        _ operation: (Int64, Int64) -> (partialValue: Int64, overflow: Bool)
    ) throws(LedgerError) -> Money {
        guard currency == other.currency else { throw .currencyMismatch(currency.code, other.currency.code) }
        let (value, overflow) = operation(minorUnits, other.minorUnits)
        guard !overflow else { throw .amountOverflow }
        return Money(minorUnits: value, currency: currency)
    }
}
