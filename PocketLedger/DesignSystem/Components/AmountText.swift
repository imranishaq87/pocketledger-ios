import SwiftUI

/// A formatted amount with stable digit widths that rolls smoothly when it changes.
struct AmountText: View {
    enum Tone {
        case income, expense, neutral
    }

    let text: String
    var tone: Tone = .neutral

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Full size whenever it fits. A scale factor on the only candidate also shrinks text that has room.
        ViewThatFits(in: .horizontal) {
            amount.fixedSize()
            amount.minimumScaleFactor(0.6)
        }
        // Amounts take their width before flexible neighbours.
        .layoutPriority(1)
        .animation(reduceMotion ? nil : .ledger, value: text)
    }

    private var amount: some View {
        Text(verbatim: text)
            .monospacedDigit()
            .foregroundStyle(color)
            .lineLimit(1)
            .contentTransition(.numericText())
    }

    private var color: Color {
        switch tone {
        case .income: .ledgerIncome
        case .expense: .ledgerExpense
        case .neutral: .primary
        }
    }
}
