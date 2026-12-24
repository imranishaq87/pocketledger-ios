import Foundation
import LedgerDomain
import Testing
@testable import PocketLedger

/// How long the screen models hold the main actor with a large ledger. Inserting the rows takes a minute,
/// so it runs only on request: `TEST_RUNNER_PERFORMANCE=1 xcodebuild test …`
@Suite(.enabled(if: ProcessInfo.processInfo.environment["PERFORMANCE"] != nil))
struct PerformanceTests {
    @Test func tenThousandTransactions() async throws {
        let dependencies = try await makeDependencies()
        for index in 0..<10_000 {
            // Twenty-eight days across twelve months, so one month holds about 830 rows.
            let month = String(format: "%02d", index % 12 + 1)
            let day = String(format: "%02d", index % 28 + 1)
            try await dependencies.add(Int64(index + 1), date: "2026-\(month)-\(day)", details: "Row \(index)")
        }
        let clock = ContinuousClock()
        let activity = ActivityViewModel(dependencies: dependencies, format: english)
        let home = HomeViewModel(dependencies: dependencies, format: english)

        let activityLoad = await clock.measure { await activity.reload() }
        let search = clock.measure { activity.filter.text = "Row 99" }
        let clear = clock.measure { activity.clearFilters() }
        let homeLoad = await clock.measure { await home.reload() }
        let pageMonth = clock.measure { home.showPrevious() }

        print("PERF activity load \(activityLoad), search \(search), clear \(clear)")
        print("PERF home load \(homeLoad), change month \(pageMonth)")

        // Generous bounds: they catch a return to formatting every row, not a slow machine.
        #expect(search < .milliseconds(300))
        #expect(clear < .milliseconds(300))
        #expect(pageMonth < .milliseconds(100))
    }
}
