import Foundation
import LedgerDomain
import Testing
@testable import PocketLedger

@Suite struct ActivityViewModelTests {
    private func activity(_ dependencies: AppDependencies) async -> ActivityViewModel {
        let model = ActivityViewModel(dependencies: dependencies, format: english)
        await model.reload()
        return model
    }

    // Records nothing while loading, so it can be polled.
    private func visibleCount(_ model: ActivityViewModel) -> Int? {
        guard case .loaded(let content) = model.state else { return nil }
        return content.visible.count
    }

    private func content(_ model: ActivityViewModel) throws -> ActivityContent {
        guard case .loaded(let content) = model.state else {
            Issue.record("not loaded")
            throw LedgerError.storage(.read)
        }
        return content
    }

    @Test func rowsAreGroupedByDayNewestFirst() async throws {
        let dependencies = try await makeDependencies()
        try await dependencies.add(100, date: "2026-12-23")
        try await dependencies.add(200, details: "Lunch")
        try await dependencies.add(300, type: .income, category: salary)

        let model = await activity(dependencies)
        let loaded = try content(model)
        let sections = loaded.sections

        #expect(sections.map(\.title) == ["Today", "Yesterday"])
        // The fixed clock gives both rows one creation time, so their order within the day is by random id.
        let first = try #require(sections.first).rows.map { model.row($0, in: loaded) }
            .sorted { $0.title < $1.title }
        #expect(first.map(\.title) == ["Lunch", "Salary"])
        #expect(first.map(\.subtitle) == ["Food · Dec 24", "Dec 24"])
        #expect(first.first?.amount.hasPrefix("\u{2212}") == true)
        #expect(first.last?.isIncome == true)
    }

    @Test func filtersCombineAndClear() async throws {
        let dependencies = try await makeDependencies()
        try await dependencies.add(100, details: "Lunch")
        try await dependencies.add(200, date: "2026-12-01", details: "Dinner")
        let model = await activity(dependencies)

        model.filter.text = "food"
        #expect(try content(model).visible.count == 2)
        model.filter.from = try LedgerDate(iso8601: "2026-12-24")
        #expect(try content(model).visible.map(\.details) == ["Lunch"])
        model.filter.type = .income
        #expect(try content(model).visible.isEmpty)
        #expect(try content(model).all.count == 2)
        model.clearFilters()
        #expect(try content(model).visible.count == 2)
    }

    @Test func aDeletedCategoryLeavesTheFilter() async throws {
        let dependencies = try await makeDependencies()
        let pets = try await dependencies.categoryService.create(
            CategoryDraft(name: "Pets", type: .expense, iconKey: "tag", colorKey: "red")
        )
        let model = await activity(dependencies)
        model.filter.categoryID = pets.id
        try await dependencies.categoryService.delete(pets.id)
        await model.reload()
        #expect(model.filter.categoryID == nil)
    }

    @Test func writesMadeElsewhereAppear() async throws {
        let dependencies = try await makeDependencies()
        let model = ActivityViewModel(dependencies: dependencies, format: english)
        let observing = Task { await model.observe() }
        defer { observing.cancel() }
        let row = try await dependencies.add(100)
        try await waitUntil { visibleCount(model) == 1 }
        try await dependencies.transactionService.delete(row.id)
        try await waitUntil { visibleCount(model) == 0 }
    }
}

@Suite struct ExportModelTests {
    @Test func theSnapshotHoldsTheGivenRows() async throws {
        let dependencies = try await makeDependencies()
        let row = try await dependencies.add(1299, details: "Lunch")
        let export = ExportModel()
        export.prepare([row], categories: [:], today: try LedgerDate(iso8601: "2026-12-24"))

        #expect(export.isPresented)
        #expect(export.fileName == "pocketledger_transactions_2026-12-24.csv")
        let text = String(data: try #require(export.document).data, encoding: .utf8)
        #expect(text?.split(separator: "\n").count == 2)
        export.finish(.success(URL(filePath: "/tmp/x.csv")))
        #expect(export.notice == ExportNotice(message: "Exported 1 transaction", isError: false))
    }

    @Test func failureIsReportedAndCancellingIsSilent() throws {
        let export = ExportModel()
        let today = try LedgerDate(iso8601: "2026-12-24")
        export.prepare([], categories: [:], today: today)
        export.cancel()
        #expect(export.notice == nil)
        #expect(export.document == nil)

        export.prepare([], categories: [:], today: today)
        export.finish(.failure(CocoaError(.fileWriteUnknown)))
        #expect(export.notice?.isError == true)
    }
}
