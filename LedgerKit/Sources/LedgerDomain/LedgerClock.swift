import Foundation

/// The single definition of "now" and "today", in the device time zone.
public struct LedgerClock: Sendable {
    public var now: @Sendable () -> Date
    public var timeZone: @Sendable () -> TimeZone

    public init(
        now: @escaping @Sendable () -> Date,
        timeZone: @escaping @Sendable () -> TimeZone
    ) {
        self.now = now
        self.timeZone = timeZone
    }

    public static let live = LedgerClock(now: { Date() }, timeZone: { .autoupdatingCurrent })

    public func today() -> LedgerDate { LedgerDate(now(), timeZone: timeZone()) }

    public func timestamp() -> Timestamp { Timestamp(now()) }
}
