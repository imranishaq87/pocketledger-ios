import LedgerData
import LedgerDomain

/// Everything a screen may need, built once and passed down by initialiser.
struct AppDependencies {
    let changes: any LedgerChanges
    let clock: LedgerClock

    /// The composition root: the only place that knows the store is SwiftData.
    static func open(_ options: LaunchOptions) async throws(LedgerError) -> AppDependencies {
        let store = try await LedgerStore.open(options.usesInMemoryStore ? .inMemory : .applicationSupport)
        var clock = LedgerClock.live
        if let fixedNow = options.fixedNow {
            clock.now = { fixedNow }
        }
        return AppDependencies(changes: store, clock: clock)
    }
}
