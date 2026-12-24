import Foundation
import LedgerDomain
import SwiftData
import Testing
@testable import LedgerData

/// A stand-in for the next version: it shows that rows survive a schema change.
private enum TestSchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [LedgerSchemaV1.CategoryRecord.self, TransactionRecord.self, LedgerSchemaV1.BudgetRecord.self]
    }

    @Model
    final class TransactionRecord {
        var id: String
        var minorUnits: Int64
        var currencyCode: String
        var typeCode: String
        var categoryID: String
        var details: String
        var dateKey: Int
        var createdAtMillis: Int64
        var updatedAtMillis: Int64
        var addedInV2: String = "default"

        init(id: String) {
            self.id = id
            minorUnits = 0
            currencyCode = ""
            typeCode = ""
            categoryID = ""
            details = ""
            dateKey = 0
            createdAtMillis = 0
            updatedAtMillis = 0
        }
    }
}

private enum TestMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [LedgerSchemaV1.self, TestSchemaV2.self] }
    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: LedgerSchemaV1.self, toVersion: TestSchemaV2.self)]
    }
}

private func withFixtureCopy(_ body: (URL) async throws -> Void) async throws {
    let fixture = try #require(
        Bundle.module.url(forResource: "ledger-v1", withExtension: "store", subdirectory: "Fixtures")
    )
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let copy = directory.appending(path: "ledger.store")
    try FileManager.default.copyItem(at: fixture, to: copy)
    try await body(copy)
}

@Suite struct MigrationTests {
    @Test func theVersion1FixtureOpensWithEveryValueIntact() async throws {
        try await withFixtureCopy { file in
            let store = try await LedgerStore.open(.file(file))
            #expect(try await store.transactions(in: nil) == FixtureRows.transactions())
            #expect(try await store.categories().count == 7)
            #expect(try await store.category(id: CategoryID("custom")) == FixtureRows.customCategory())
            let budget = try FixtureRows.budget()
            #expect(try await store.budgets(for: budget.month) == [budget])
        }
    }

    @Test func aLaterVersionKeepsEveryRow() async throws {
        try await withFixtureCopy { file in
            let schema = Schema(versionedSchema: TestSchemaV2.self)
            let configuration = ModelConfiguration(schema: schema, url: file, cloudKitDatabase: .none)
            let container = try LedgerStore.opening.withLock { _ in
                try ModelContainer(for: schema, migrationPlan: TestMigrationPlan.self, configurations: [configuration])
            }
            let context = ModelContext(container)
            let rows = try context.fetch(FetchDescriptor<TestSchemaV2.TransactionRecord>())

            #expect(Set(rows.map(\.id)) == ["t1", "t2"])
            #expect(rows.allSatisfy { $0.addedInV2 == "default" })
            #expect(rows.first { $0.id == "t2" }?.minorUnits == Int64.max)
            #expect(rows.first { $0.id == "t1" }?.details == "Lunch, \"café\"\n😀")
            #expect(try context.fetchCount(FetchDescriptor<LedgerSchemaV1.CategoryRecord>()) == 7)
            #expect(try context.fetchCount(FetchDescriptor<LedgerSchemaV1.BudgetRecord>()) == 1)
        }
    }
}
