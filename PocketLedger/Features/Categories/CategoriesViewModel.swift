import LedgerDomain
import Observation

@Observable
final class CategoriesViewModel {
    private(set) var state: LoadState<[LedgerDomain.Category]> = .loading
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    func observe() async {
        for await _ in dependencies.changes.changes() {
            await reload()
        }
    }

    func reload() async {
        do {
            state = .loaded(try await dependencies.categories.categories())
        } catch {
            state = .failed(UserMessage.from(error))
        }
    }
}
