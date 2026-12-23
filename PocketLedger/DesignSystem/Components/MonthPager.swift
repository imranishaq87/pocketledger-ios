import SwiftUI

/// Moves between months. A `nil` action disables that direction.
struct MonthPager: View {
    let title: String
    let previous: (() -> Void)?
    let next: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack {
            button("Previous month", symbol: "chevron.left", action: previous)
            Spacer()
            Text(verbatim: title)
                .font(.system(.headline, design: .rounded))
                .contentTransition(.numericText())
                .animation(reduceMotion ? nil : .ledger, value: title)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            button("Next month", symbol: "chevron.right", action: next)
        }
        .padding(Metrics.tightSpacing)
        .background(Color.cardSurface, in: .capsule)
        .sensoryFeedback(.selection, trigger: title)
    }

    private func button(_ label: LocalizedStringKey, symbol: String, action: (() -> Void)?) -> some View {
        Button {
            action?()
        } label: {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .frame(width: Metrics.minimumTarget, height: Metrics.minimumTarget)
                .contentShape(.circle)
        }
        .buttonStyle(.borderless)
        .disabled(action == nil)
        .accessibilityLabel(Text(label))
    }
}
