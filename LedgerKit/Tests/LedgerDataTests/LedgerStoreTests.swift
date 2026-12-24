import Foundation
import LedgerDomain
import SwiftData
import Testing
@testable import LedgerData

private func categoryRecord(id: String) -> CategoryRecord {
    CategoryRecord(id: id, name: "Food", typeCode: "EXPENSE", iconKey: "utensils", colorKey: "amber", isBuiltIn: true)
}

extension LedgerStore {
    fileprivate func insertCategory(id: String) throws(LedgerError) {
        try write { $0.insert(categoryRecord(id: id)) }
    }

    fileprivate func categoryIDs() throws(LedgerError) -> [String] {
        try read { try $0.fetch(FetchDescriptor<CategoryRecord>()).map(\.id) }
    }

    fileprivate func insertThenFail(with error: any Error) throws(LedgerError) {
        try write { context in
            context.insert(categoryRecord(id: "discarded"))
            throw error
        }
    }

    fileprivate func holdWrite(seconds: TimeInterval) throws(LedgerError) -> (start: Date, end: Date, onMain: Bool) {
        try write { _ in
            let start = Date()
            Thread.sleep(forTimeInterval: seconds)
            return (start, Date(), Thread.isMainThread)
        }
    }
}

private struct UnknownFailure: Error {}

private func withTemporaryDirectory(_ body: (URL) async throws -> Void) async throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    try await body(directory)
}

@Suite struct LedgerStoreTests {
    @Test func dataSurvivesReopeningAFileStore() async throws {
        try await withTemporaryDirectory { directory in
            let file = directory.appending(path: "ledger.store")
            do {
                let store = try await LedgerStore.open(.file(file))
                try await store.insertCategory(id: "kept")
            }
            let reopened = try await LedgerStore.open(.file(file))
            #expect(try await reopened.categoryIDs().filter { !$0.hasPrefix("cat_") } == ["kept"])
        }
    }

    @Test func aCorruptFileFailsToOpenAndIsNotTouched() async throws {
        try await withTemporaryDirectory { directory in
            let file = directory.appending(path: "ledger.store")
            let garbage = Data(repeating: 0x5A, count: 8192)
            try garbage.write(to: file)
            await #expect(throws: LedgerError.storage(.open)) { _ = try await LedgerStore.open(.file(file)) }
            #expect(try Data(contentsOf: file) == garbage)
        }
    }

    @Test func aFailedWriteKeepsNothingAndSendsNoEvent() async throws {
        let store = try await LedgerStore.open(.inMemory)
        var events = store.changes().makeAsyncIterator()
        #expect(await events.next() != nil)

        await #expect(throws: LedgerError.duplicateIdentifier) {
            try await store.insertThenFail(with: LedgerError.duplicateIdentifier)
        }
        await #expect(throws: LedgerError.storage(.write)) {
            try await store.insertThenFail(with: UnknownFailure())
        }

        store.broadcaster.finish()
        #expect(await events.next() == nil)
        #expect(try await store.categoryIDs().allSatisfy { $0.hasPrefix("cat_") })
    }

    @Test func everyCommittedWriteSendsAnEvent() async throws {
        let store = try await LedgerStore.open(.inMemory)
        var events = store.changes().makeAsyncIterator()
        #expect(await events.next() != nil)

        try await store.insertCategory(id: "a")

        store.broadcaster.finish()
        #expect(await events.next() != nil)
        #expect(await events.next() == nil)
    }

    @Test func aDiscardedStreamIsForgotten() async throws {
        let broadcaster = ChangeBroadcaster()
        do {
            _ = broadcaster.stream()
        }
        #expect(broadcaster.subscriberCount == 0)
    }

    @Test @MainActor func theMainActorKeepsRunningDuringAWrite() async throws {
        let store = try await LedgerStore.open(.inMemory)
        let write = Task { try await store.holdWrite(seconds: 0.3) }
        let watch = Task { @MainActor in
            var ticks: [Date] = []
            while !Task.isCancelled {
                ticks.append(Date())
                try? await Task.sleep(for: .milliseconds(10))
            }
            return ticks
        }
        let held = try await write.value
        watch.cancel()
        let ticks = await watch.value

        #expect(!held.onMain)
        #expect(ticks.filter { $0 > held.start && $0 < held.end }.count >= 5)
    }
}
