import SwiftUI

/// The month's balance, income and expenses in one currency.
struct CurrencySummaryCard: View {
    let currencyCode: String
    let balance: String
    let isNegative: Bool
    let income: String
    let expenses: String

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.largeSpacing) {
            VStack(alignment: .leading, spacing: Metrics.tightSpacing) {
                HStack {
                    Text("Balance")
                        .font(.subheadline.weight(.medium))
                        .opacity(0.85)
                    Spacer()
                    Text(verbatim: currencyCode)
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, Metrics.tightSpacing)
                        .background(.white.opacity(0.16), in: .capsule)
                }
                Text(verbatim: balance)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(isNegative ? Color.heroNegative : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
            }
            flows
        }
        .foregroundStyle(.white)
        .padding(Metrics.largeSpacing)
        .background(background)
        .animation(reduceMotion ? nil : .ledger, value: [balance, income, expenses])
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Balance \(balance). Income \(income). Expenses \(expenses)."))
    }

    private var flows: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Metrics.smallSpacing))
            : AnyLayout(HStackLayout(spacing: Metrics.spacing))
        return layout {
            flow(title: "Income", value: income, symbol: "arrow.down.left")
            flow(title: "Expenses", value: expenses, symbol: "arrow.up.right")
        }
    }

    private func flow(title: LocalizedStringKey, value: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: Metrics.tightSpacing) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.semibold))
                .opacity(0.85)
            Text(verbatim: value)
                .font(.system(.callout, design: .rounded, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Metrics.spacing)
        .background(.white.opacity(0.12), in: .rect(cornerRadius: Metrics.controlRadius, style: .continuous))
    }

    private var background: some View {
        RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous)
            .fill(LinearGradient(colors: [.heroStart, .heroEnd], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(alignment: .topTrailing) {
                Circle()
                    .fill(.white.opacity(0.07))
                    .frame(width: 180, height: 180)
                    .offset(x: 60, y: -80)
            }
            .clipShape(.rect(cornerRadius: Metrics.cardRadius, style: .continuous))
    }
}
