import SwiftUI

/// Draws the loading and failure states, and hands loaded content to the screen.
struct LoadStateView<Value, Content: View>: View {
    let state: LoadState<Value>
    let retry: () -> Void
    @ViewBuilder let content: (Value) -> Content

    var body: some View {
        switch state {
        case .loading:
            ProgressView()
                .controlSize(.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let value):
            content(value)
        case .failed(let message):
            ContentUnavailableView {
                Label(message.title, systemImage: "exclamationmark.triangle")
            } description: {
                Text(verbatim: message.detail)
            } actions: {
                Button("Retry", action: retry)
                    .buttonStyle(.borderedProminent)
                    .tint(.heroStart)
            }
        }
    }
}
