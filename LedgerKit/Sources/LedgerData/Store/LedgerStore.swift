import Foundation
import LedgerDomain
import OSLog
import SwiftData
import Synchronization

/// The only owner of the SwiftData container. Model objects never leave this actor.
///
/// `@ModelActor` is not used: work it is given from the main actor runs on, and blocks, the main thread.
public actor LedgerStore: LedgerChanges {
    private let queue = DispatchSerialQueue(label: "ledger.store")
    private let container: ModelContainer
    nonisolated let broadcaster = ChangeBroadcaster()
    private static let logger = Logger(subsystem: "com.imranishaq.pocketledger", category: "store")
    // Core Data crashes if two containers with these indexes are created at the same moment.
    private static let opening = Mutex(())

    public nonisolated var unownedExecutor: UnownedSerialExecutor {
        queue.asUnownedSerialExecutor()
    }

    private init(container: ModelContainer) {
        self.container = container
    }

    /// Opens or creates the store. A store that cannot be opened is left untouched.
    @concurrent
    public static func open(_ location: StoreLocation) async throws(LedgerError) -> LedgerStore {
        do {
            let schema = Schema(versionedSchema: LedgerSchemaV1.self)
            let configuration = try configuration(for: location, schema: schema)
            let container = try opening.withLock { _ in
                try ModelContainer(
                    for: schema,
                    migrationPlan: LedgerMigrationPlan.self,
                    configurations: [configuration]
                )
            }
            let store = LedgerStore(container: container)
            try await store.seedBuiltInCategories()
            return store
        } catch {
            logger.error("Opening the store failed: \(String(describing: error), privacy: .private)")
            throw .storage(.open)
        }
    }

    public nonisolated func changes() -> AsyncStream<Void> {
        broadcaster.stream()
    }

    func read<T>(_ body: (ModelContext) throws -> T) throws(LedgerError) -> T {
        do {
            return try body(makeContext())
        } catch {
            throw ledgerError(for: error, during: .read)
        }
    }

    /// Runs `body` and saves once. If anything throws, the context is discarded and nothing is kept.
    func write<T>(_ body: (ModelContext) throws -> T) throws(LedgerError) -> T {
        do {
            let context = makeContext()
            let result = try body(context)
            try context.save()
            broadcaster.send()
            return result
        } catch {
            throw ledgerError(for: error, during: .write)
        }
    }

    private func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func ledgerError(for error: any Error, during problem: StorageProblem) -> LedgerError {
        if let error = error as? LedgerError { return error }
        Self.logger.error("Store operation failed: \(String(describing: error), privacy: .private)")
        return .storage(problem)
    }

    private static func configuration(for location: StoreLocation, schema: Schema) throws -> ModelConfiguration {
        let url: URL
        switch location {
        case .inMemory:
            return ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        case .file(let file):
            url = file
        case .applicationSupport:
            let directory = URL.applicationSupportDirectory.appending(path: "PocketLedger", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            url = directory.appending(path: "PocketLedger.store")
        }
        return ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
    }
}
