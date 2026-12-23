import Foundation
import Testing
@testable import LedgerDomain

private func zone(_ identifier: String) throws -> TimeZone {
    try #require(TimeZone(identifier: identifier))
}

private func instant(_ text: String) throws -> Date {
    try Date(text, strategy: .iso8601)
}

@Suite struct DateTests {
    @Test(arguments: [(2024, 29), (2025, 28), (1900, 28), (2000, 29)])
    func februaryFollowsGregorianLeapYears(year: Int, days: Int) throws {
        #expect(try YearMonth(year: year, month: 2).last.day == days)
    }

    @Test(arguments: [(0, 1, 1), (10_000, 1, 1), (2025, 0, 1), (2025, 13, 1), (2025, 2, 29), (2025, 4, 31)])
    func impossibleDatesAreRejected(year: Int, month: Int, day: Int) {
        #expect(throws: LedgerError.invalidDate) { try LedgerDate(year: year, month: month, day: day) }
    }

    @Test(arguments: ["0001-01-01", "1582-10-10", "2026-12-23", "9999-12-31"])
    func keyAndTextRoundTrip(text: String) throws {
        let date = try LedgerDate(iso8601: text)
        #expect(date.iso8601 == text)
        #expect(try LedgerDate(key: date.key) == date)
        #expect(LedgerDate(date.date(in: .gmt), timeZone: .gmt) == date)
    }

    @Test(arguments: ["", "2026-1-01", "2026-01-01 ", "26-01-01", "2026/01/01", "+026-01-01"])
    func malformedTextIsRejected(text: String) {
        #expect(throws: LedgerError.invalidDate) { try LedgerDate(iso8601: text) }
    }

    @Test func everyDayAcrossFourCenturiesConvertsBackInOrder() throws {
        var expected = try LedgerDate(year: 1800, month: 1, day: 1)
        var instant = expected.date(in: .gmt)
        while expected.year < 2201 {
            let date = LedgerDate(instant, timeZone: .gmt)
            try #require(date >= expected && date.date(in: .gmt) == instant)
            expected = date
            instant = instant.addingTimeInterval(86_400)
        }
    }

    @Test func monthsStopAtTheSupportedYears() throws {
        #expect(try YearMonth(year: 1, month: 1).previous == nil)
        #expect(try YearMonth(year: 9999, month: 12).next == nil)
        #expect(try YearMonth(year: 2025, month: 12).next == YearMonth(year: 2026, month: 1))
        #expect(try YearMonth(year: 2026, month: 1).previous == YearMonth(year: 2025, month: 12))
    }

    @Test func monthContainsItsFirstAndLastDayOnly() throws {
        let month = try YearMonth(year: 2026, month: 12)
        #expect(month.contains(month.first) && month.contains(month.last))
        #expect(try !month.contains(LedgerDate(year: 2027, month: 1, day: 1)))
        #expect(try !month.contains(LedgerDate(year: 2026, month: 11, day: 30)))
    }

    @Test(arguments: [
        ("Pacific/Kiritimati", "2026-12-22T10:30:00Z", "2026-12-23"),
        ("Asia/Karachi", "2026-12-22T19:38:00Z", "2026-12-23"),
        ("Pacific/Pago_Pago", "2026-12-23T10:00:00Z", "2026-12-22")
    ])
    func todayUsesTheDeviceZone(identifier: String, now: String, expected: String) throws {
        let fixed = try instant(now)
        let deviceZone = try zone(identifier)
        let clock = LedgerClock(now: { fixed }, timeZone: { deviceZone })
        #expect(clock.today().iso8601 == expected)
    }

    @Test func aDayWithoutMidnightKeepsItsDate() throws {
        let saoPaulo = try zone("America/Sao_Paulo")
        let date = try LedgerDate(iso8601: "2018-11-04")
        #expect(LedgerDate(date.date(in: saoPaulo), timeZone: saoPaulo) == date)
    }

    @Test func timestampsTruncateToMilliseconds() {
        #expect(Timestamp(Date(timeIntervalSince1970: 1.2349)).millisecondsSince1970 == 1234)
        #expect(Timestamp(Date(timeIntervalSince1970: -0.0005)).millisecondsSince1970 == -1)
    }
}

@Suite struct IdentifierTests {
    @Test(arguments: ["", "   ", "\n"])
    func blankIdentifiersAreRejected(text: String) {
        #expect(throws: LedgerError.invalidIdentifier) { try TransactionID(text) }
        #expect(throws: LedgerError.invalidIdentifier) { try CategoryID(text) }
        #expect(throws: LedgerError.invalidIdentifier) { try BudgetID(text) }
    }

    @Test func generatedIdentifiersAreLowercaseUUIDs() {
        let id = makeLedgerID()
        #expect(UUID(uuidString: id) != nil)
        #expect(id == id.lowercased())
    }
}
