import SwiftUI

/// Spacing, shape and motion shared by every screen.
enum Metrics {
    static let tightSpacing: CGFloat = 4
    static let smallSpacing: CGFloat = 8
    static let spacing: CGFloat = 12
    static let largeSpacing: CGFloat = 20
    static let cardRadius: CGFloat = 24
    static let controlRadius: CGFloat = 16
    static let minimumTarget: CGFloat = 44
    static let readableWidth: CGFloat = 640
}

extension Animation {
    static let ledger = Animation.spring(response: 0.38, dampingFraction: 0.86)
}

extension Color {
    static let ledgerIncome = Color("Income")
    static let ledgerExpense = Color("Expense")
    /// Supporting text. The system's secondary grey falls just short of the contrast audit on small text.
    static let secondaryText = Color("SecondaryText")
    static let heroStart = Color("HeroStart")
    static let heroEnd = Color("HeroEnd")
    static let heroNegative = Color("HeroNegative")
    static let cardSurface = Color(.secondarySystemGroupedBackground)
    static let canvas = Color(.systemGroupedBackground)
}

private struct LedgerAnimation<Value: Equatable>: ViewModifier {
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : .ledger, value: value)
    }
}

extension View {
    /// The shared spring, left out when the user asks for reduced motion.
    func ledgerAnimation(value: some Equatable) -> some View {
        modifier(LedgerAnimation(value: value))
    }

    /// The standard raised surface for grouped content.
    func ledgerCard(padding: CGFloat = Metrics.largeSpacing) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cardSurface, in: .rect(cornerRadius: Metrics.cardRadius, style: .continuous))
    }
}
