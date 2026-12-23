import Foundation
import Synchronization

/// Fans one "something changed" event out to any number of streams.
final class ChangeBroadcaster: Sendable {
    private let continuations = Mutex<[UUID: AsyncStream<Void>.Continuation]>([:])

    func stream() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        let key = UUID()
        continuation.onTermination = { [weak self] _ in
            self?.continuations.withLock { $0[key] = nil }
        }
        continuations.withLock { $0[key] = continuation }
        continuation.yield()
        return stream
    }

    func send() {
        for continuation in current() { continuation.yield() }
    }

    /// Ends every stream after it has delivered what is already buffered.
    func finish() {
        for continuation in current() { continuation.finish() }
    }

    var subscriberCount: Int {
        continuations.withLock { $0.count }
    }

    // Continuations are resumed outside the lock because termination handlers take it.
    private func current() -> [AsyncStream<Void>.Continuation] {
        continuations.withLock { Array($0.values) }
    }

    deinit {
        finish()
    }
}
