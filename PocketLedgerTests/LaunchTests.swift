import Foundation
import LedgerDomain
import Synchronization
import Testing
@testable import PocketLedger

private let inMemory = LaunchOptions(usesInMemoryStore: true)

private struct OpenFailure: Error {}

private nonisolated final class MutableNow: Sendable {
    private let value: Mutex<Date>

    init(_ date: Date) { value = Mutex(date) }

    var date: Date {
        get { value.withLock { $0 } }
        set { value.withLock { $0 = newValue } }
    }
}

@Suite struct LaunchModelTests {
    @Test func aFailedOpenCanBeRetried() async {
        var attempts = 0
        let model = LaunchModel {
            attempts += 1
            if attempts == 1 { throw OpenFailure() }
            return try await AppDependencies.open(inMemory)
        }

        await model.start()
        guard case .failed(let message) = model.state else {
            Issue.record("Expected a failed state, got \(model.state)")
            return
        }
        #expect(message == .storeUnavailable)

        await model.start()
        guard case .ready = model.state else {
            Issue.record("Expected a ready state, got \(model.state)")
            return
        }

        await model.start()
        #expect(attempts == 2)
    }

    @Test func concurrentStartsOpenOnce() async {
        var attempts = 0
        let model = LaunchModel {
            attempts += 1
            return try await AppDependencies.open(inMemory)
        }
        async let first: Void = model.start()
        async let second: Void = model.start()
        _ = await (first, second)
        #expect(attempts == 1)
    }

    @Test func launchArgumentsSelectStoreAndTime() {
        let options = LaunchOptions.parse(["app", "-ledger-in-memory", "-ledger-now", "2026-12-23T10:00:00Z"])
        #expect(options.usesInMemoryStore)
        #expect(options.fixedNow == Date(timeIntervalSince1970: 1_798_020_000))
        #expect(LaunchOptions.parse(["app", "-ledger-now"]) == LaunchOptions())
    }

    @Test func todayMovesOnWhenTheClockDoes() throws {
        let now = MutableNow(Date(timeIntervalSince1970: 1_798_020_000))
        let dayClock = DayClock(clock: LedgerClock(now: { now.date }, timeZone: { .gmt }))
        #expect(dayClock.today.iso8601 == "2026-12-23")

        now.date += 86_400
        #expect(dayClock.today.iso8601 == "2026-12-23")
        dayClock.refresh()
        #expect(dayClock.today.iso8601 == "2026-12-24")
    }
}

@Suite struct AppearanceTests {
    private func store(_ name: String) throws -> DefaultsAppearanceStore {
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return DefaultsAppearanceStore(defaults: defaults)
    }

    @Test func systemIsTheDefault() throws {
        #expect(AppearanceModel(store: try store("appearance.default")).mode == .system)
    }

    @Test(arguments: AppearanceMode.allCases)
    func theChoiceIsPersisted(mode: AppearanceMode) throws {
        let store = try store("appearance.persisted.\(mode.rawValue)")
        AppearanceModel(store: store).set(mode)
        #expect(AppearanceModel(store: store).mode == mode)
    }

    @Test func anUnknownValueFallsBackToSystem() throws {
        let store = try store("appearance.unknown")
        store.defaults.set("sepia", forKey: DefaultsAppearanceStore.key)
        #expect(store.load() == .system)
    }

    @Test func modesMapToColourSchemes() {
        #expect(AppearanceMode.system.colorScheme == nil)
        #expect(AppearanceMode.light.colorScheme == .light)
        #expect(AppearanceMode.dark.colorScheme == .dark)
    }
}
