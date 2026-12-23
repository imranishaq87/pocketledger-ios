import SwiftUI

struct RootView: View {
    let launch: LaunchModel

    var body: some View {
        Group {
            switch launch.state {
            case .opening:
                ProgressView()
                    .controlSize(.large)
            case .ready(let dependencies):
                MainTabView(dependencies: dependencies)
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
                    .controlSize(.large)
                }
            }
        }
        .task { await launch.start() }
    }
}
