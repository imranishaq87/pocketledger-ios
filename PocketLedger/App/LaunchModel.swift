import LedgerDomain
import Observation

@Observable
final class LaunchModel {
    enum State {
        case opening
        case ready(AppDependencies)
        case failed(UserMessage)
    }

    private(set) var state = State.opening
    private var isOpening = false
    private let open: () async throws -> AppDependencies

    init(open: @escaping () async throws -> AppDependencies) {
        self.open = open
    }

    /// Opens the ledger. Also used to retry; does nothing once it is open or while opening.
    func start() async {
        if case .ready = state { return }
        guard !isOpening else { return }
        isOpening = true
        defer { isOpening = false }
        state = .opening
        do {
            state = .ready(try await open())
        } catch {
            state = .failed(.storeUnavailable)
        }
    }
}

extension UserMessage {
    static var storeUnavailable: UserMessage {
        UserMessage(
            title: String(localized: "Your ledger could not be opened"),
            detail: String(localized: "Nothing has been deleted. Free some storage space if needed, then try again.")
        )
    }
}
