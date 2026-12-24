import SwiftUI

struct RootView: View {
    let launch: LaunchModel
    let appearance: AppearanceModel

    var body: some View {
        // One stable container, so the task below runs once rather than once per state.
        ZStack {
            Color.canvas
                .ignoresSafeArea()
            switch launch.state {
            case .opening:
                ProgressView()
                    .controlSize(.large)
            case .ready(let dependencies):
                MainTabView(dependencies: dependencies, appearance: appearance)
            case .failed(let message):
                ContentUnavailableView {
                    Label(message.title, systemImage: "externaldrive.badge.exclamationmark")
                } description: {
                    Text(verbatim: message.detail)
                } actions: {
                    Button("Retry") {
                        Task { await launch.start() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.heroStart)
                    .controlSize(.large)
                }
            }
        }
        .task { await launch.start() }
    }
}
