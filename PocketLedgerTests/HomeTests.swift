import LedgerDomain
import Testing
@testable import PocketLedger

@Suite struct HomeViewModelTests {
    private func home(_ dependencies: AppDependencies) async -> HomeViewModel {
        let model = HomeViewModel(dependencies: dependencies, format: english)
        await model.reload()
        return model
    }

    private func content(_ model: HomeViewModel) throws -> HomeContent {
        guard case .loaded(let content) = model.state else {
            Issue.record("not loaded")
            throw LedgerError.storage(.read)
        }
        return content
    }

    @Test func currenciesStayApartAndOnlyThisMonthCounts() async throws {
        let dependencies = try await makeDependencies()
        try await dependencies.add(10_000, type: .income, category: salary)
        try await dependencies.add(2_500)
        try await dependencies.add(500, "PKR")
        try await dependencies.add(999, date: "2026-11-30")

        let content = try content(await home(dependencies))

        #expect(content.cards.map(\.id) == ["PKR", "USD"])
        #expect(content.cards.map(\.isNegative) == [true, false])
        #expect(content.cards.last?.balance.hasSuffix("75.00") == true)
        #expect(content.spending.map(\.share) == [1, 1])
        #expect(content.recent.flatMap(\.rows).count == 3)
    }

    @Test func quickMonthChangesEndOnTheRightMonth() async throws {
        let dependencies = try await makeDependencies()
        try await dependencies.add(100, date: "2026-10-05")
        let model = await home(dependencies)
        #expect(try content(model).isEmpty)

        model.showPrevious()
        model.showPrevious()
        model.showPrevious()
        model.showNext()

        #expect(model.monthTitle == "October 2026")
        #expect(try content(model).month == model.month)
        #expect(try content(model).cards.count == 1)
    }

    @Test func aMonthTooLargeToTotalFailsButCanBeLeft() async throws {
        let dependencies = try await makeDependencies()
        try await dependencies.add(.max, date: "2026-11-01")
        try await dependencies.add(.max, date: "2026-11-02")
        let model = await home(dependencies)

        model.showPrevious()
        guard case .failed(let message) = model.state else {
            Issue.record("expected a failure")
            return
        }
        #expect(message.detail == "These amounts are too large to total.")
        model.showNext()
        #expect(try content(model).isEmpty)
    }
}
