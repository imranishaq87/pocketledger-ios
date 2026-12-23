import SwiftUI

/// A formatted amount with stable digit widths that rolls smoothly when it changes.
struct AmountText: View {
    enum Tone {
        case income, expense, neutral
    }

    let text: String
    var tone: Tone = .neutral

    var body: some View {
        Text(verbatim: text)
            .monospacedDigit()
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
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
