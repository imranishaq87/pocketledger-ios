import Foundation
import Observation

nonisolated enum AppearanceMode: String, CaseIterable, Sendable {
    case system, light, dark
}

protocol AppearanceStore {
    func load() -> AppearanceMode
    func save(_ mode: AppearanceMode)
}

struct DefaultsAppearanceStore: AppearanceStore {
    static let key = "appearance"
    var defaults = UserDefaults.standard

    func load() -> AppearanceMode {
        defaults.string(forKey: Self.key).flatMap(AppearanceMode.init) ?? .system
    }

    func save(_ mode: AppearanceMode) {
        defaults.set(mode.rawValue, forKey: Self.key)
    }
}

/// Read synchronously at launch, so the first frame already has the chosen appearance.
@Observable
final class AppearanceModel {
    private(set) var mode: AppearanceMode
    private let store: any AppearanceStore

    init(store: any AppearanceStore) {
        self.store = store
        mode = store.load()
    }

    func set(_ newMode: AppearanceMode) {
        mode = newMode
        store.save(newMode)
    }
}
