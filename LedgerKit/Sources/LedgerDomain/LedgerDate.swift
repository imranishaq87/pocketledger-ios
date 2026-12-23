import Foundation

/// A Gregorian calendar date with no time of day and no time zone.
public struct LedgerDate: Hashable, Comparable, Sendable {
    public static let supportedYears = 1...9999

    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) throws(LedgerError) {
        guard Self.supportedYears.contains(year),
              (1...12).contains(month),
              (1...Self.numberOfDays(year: year, month: month)).contains(day)
        else { throw .invalidDate }
        self.year = year
        self.month = month
        self.day = day
    }

    /// Reads a `yyyymmdd` key.
    public init(key: Int) throws(LedgerError) {
        try self.init(year: key / 10_000, month: key / 100 % 100, day: key % 100)
    }

    /// Reads exactly `yyyy-MM-dd`.
    public init(iso8601 text: String) throws(LedgerError) {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.map(\.count) == [4, 2, 2],
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { throw .invalidDate }
        try self.init(year: year, month: month, day: day)
    }

    /// The date shown by a clock in `timeZone` at the instant `date`.
    public init(_ date: Date, timeZone: TimeZone) {
        let localSeconds = date.timeIntervalSince1970 + Double(timeZone.secondsFromGMT(for: date))
        // Instants outside the supported years are clamped to the nearest limit.
        let days = (localSeconds / Self.secondsPerDay).rounded(.down)
        let clamped = min(max(days, Double(Self.firstDay)), Double(Self.lastDay))
        let civil = Self.civil(daysSince1970: Int(clamped))
        (year, month, day) = (civil.year, civil.month, civil.day)
    }

    /// Noon on this date, because midnight does not exist on some daylight-saving days.
    public func date(in timeZone: TimeZone) -> Date {
        let days = Self.daysSince1970(year: year, month: month, day: day)
        let noonUTC = Date(timeIntervalSince1970: Double(days) * Self.secondsPerDay + Self.secondsPerDay / 2)
        let estimate = noonUTC.addingTimeInterval(-Double(timeZone.secondsFromGMT(for: noonUTC)))
        // The offset at the estimate is the right one if a transition lies between the two instants.
        return noonUTC.addingTimeInterval(-Double(timeZone.secondsFromGMT(for: estimate)))
    }

    public var key: Int { year * 10_000 + month * 100 + day }

    public var iso8601: String {
        "\(padded(year, 4))-\(padded(month, 2))-\(padded(day, 2))"
    }

    public static func < (lhs: LedgerDate, rhs: LedgerDate) -> Bool { lhs.key < rhs.key }

    static func numberOfDays(year: Int, month: Int) -> Int {
        switch month {
        case 2: year.isMultiple(of: 4) && (!year.isMultiple(of: 100) || year.isMultiple(of: 400)) ? 29 : 28
        case 4, 6, 9, 11: 30
        default: 31
        }
    }

    private func padded(_ value: Int, _ width: Int) -> String {
        let digits = String(value)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }

    // Proleptic Gregorian day arithmetic. Foundation's calendars switch to Julian before October 1582.
    private static let secondsPerDay: Double = 86_400
    private static let daysPerEra = 146_097
    private static let daysFromYearZeroToEpoch = 719_468
    private static let firstDay = daysSince1970(year: supportedYears.lowerBound, month: 1, day: 1)
    private static let lastDay = daysSince1970(year: supportedYears.upperBound, month: 12, day: 31)

    private static func daysSince1970(year: Int, month: Int, day: Int) -> Int {
        // Counting years from March puts the leap day at the end of the year.
        let shiftedYear = month > 2 ? year : year - 1
        let era = shiftedYear / 400
        let yearOfEra = shiftedYear - era * 400
        let dayOfYear = (153 * (month > 2 ? month - 3 : month + 9) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * daysPerEra + dayOfEra - daysFromYearZeroToEpoch
    }

    private struct Civil {
        let year: Int
        let month: Int
        let day: Int
    }

    private static func civil(daysSince1970 days: Int) -> Civil {
        let shifted = days + daysFromYearZeroToEpoch
        let era = shifted / daysPerEra
        let dayOfEra = shifted - era * daysPerEra
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let shiftedMonth = (5 * dayOfYear + 2) / 153
        let day = dayOfYear - (153 * shiftedMonth + 2) / 5 + 1
        let month = shiftedMonth < 10 ? shiftedMonth + 3 : shiftedMonth - 9
        return Civil(year: yearOfEra + era * 400 + (month <= 2 ? 1 : 0), month: month, day: day)
    }
}
