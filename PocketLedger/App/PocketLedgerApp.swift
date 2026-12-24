import SwiftUI

@main
struct PocketLedgerApp: App {
    @State private var launch: LaunchModel
    @State private var appearance = AppearanceModel(store: DefaultsAppearanceStore())

    init() {
        let options = LaunchOptions.parse(ProcessInfo.processInfo.arguments)
        _launch = State(initialValue: LaunchModel { try await AppDependencies.open(options) })
    }

    var body: some Scene {
        WindowGroup {
            content
                .preferredColorScheme(appearance.mode.colorScheme)
        }
    }

    @ViewBuilder private var content: some View {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-design-gallery") {
            DesignGallery()
        } else {
            RootView(launch: launch, appearance: appearance)
        }
        #else
        RootView(launch: launch, appearance: appearance)
        #endif
    }
}

extension AppearanceMode {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
