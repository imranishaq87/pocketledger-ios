/// A Gregorian month, used for summaries and budgets.
public struct YearMonth: Hashable, Comparable, Sendable {
    public let year: Int
    public let month: Int

    public init(year: Int, month: Int) throws(LedgerError) {
        guard LedgerDate.supportedYears.contains(year), (1...12).contains(month) else { throw .invalidDate }
        self.year = year
        self.month = month
    }

    /// Reads a `yyyymm` key.
    public init(key: Int) throws(LedgerError) {
        try self.init(year: key / 100, month: key % 100)
    }

    public init(containing date: LedgerDate) {
        year = date.year
        month = date.month
    }

    public var key: Int { year * 100 + month }

    public var first: LedgerDate { day(1) }

    public var last: LedgerDate { day(LedgerDate.numberOfDays(year: year, month: month)) }

    public var days: ClosedRange<LedgerDate> { first...last }

    public func contains(_ date: LedgerDate) -> Bool {
        date.year == year && date.month == month
    }

    /// `nil` before the first supported month.
    public var previous: YearMonth? {
        try? month == 1 ? YearMonth(year: year - 1, month: 12) : YearMonth(year: year, month: month - 1)
    }

    /// `nil` after the last supported month.
    public var next: YearMonth? {
        try? month == 12 ? YearMonth(year: year + 1, month: 1) : YearMonth(year: year, month: month + 1)
    }

    public static func < (lhs: YearMonth, rhs: YearMonth) -> Bool { lhs.key < rhs.key }

    private func day(_ day: Int) -> LedgerDate {
        guard let date = try? LedgerDate(year: year, month: month, day: day) else {
            preconditionFailure("A validated month has a first and a last day")
        }
        return date
    }
}
