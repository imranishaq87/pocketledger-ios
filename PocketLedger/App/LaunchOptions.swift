import Foundation

/// What this launch should use. Debug builds can ask for an empty store and a fixed time.
nonisolated struct LaunchOptions: Equatable, Sendable {
    var usesInMemoryStore = false
    var fixedNow: Date?
    var loadsSampleData = false

    static func parse(_ arguments: [String]) -> LaunchOptions {
        var options = LaunchOptions()
        #if DEBUG
        options.usesInMemoryStore = arguments.contains("-ledger-in-memory")
        // Only ever into the in-memory store, never into a real ledger.
        options.loadsSampleData = options.usesInMemoryStore && arguments.contains("-ledger-sample")
        if let flag = arguments.firstIndex(of: "-ledger-now"), arguments.indices.contains(flag + 1) {
            options.fixedNow = try? Date(arguments[flag + 1], strategy: .iso8601)
        }
        #endif
        return options
    }
}
