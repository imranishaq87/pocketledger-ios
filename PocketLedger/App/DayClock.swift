import Foundation
import LedgerDomain
import Observation

/// Publishes today's date so screens stay right across midnight and time-zone changes.
@Observable
final class DayClock {
    private(set) var today: LedgerDate
    private let clock: LedgerClock

    init(clock: LedgerClock) {
        self.clock = clock
        today = clock.today()
    }

    func refresh() {
        let current = clock.today()
        if current != today {
            today = current
        }
    }

    /// Refreshes on every notification of `name` until the task is cancelled.
    func observe(_ name: Notification.Name) async {
        for await _ in NotificationCenter.default.notifications(named: name).map({ _ in () }) {
            refresh()
        }
    }
}
