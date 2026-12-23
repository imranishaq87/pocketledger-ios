/// Tells observers when to re-read the ledger.
public protocol LedgerChanges: Sendable {
    /// Yields once immediately and then after every committed write. Only the newest event is buffered.
    func changes() -> AsyncStream<Void>
}
