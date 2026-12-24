import SwiftUI

/// A decorative bar. Whatever it shows must also be stated in text nearby.
struct ProgressBar: View {
    /// From 0 to 1; values outside are clamped.
    let fraction: Double
    let color: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The filled share of a budget: full when there is no percentage.
    nonisolated static func fraction(percentUsed: Int?) -> Double {
        guard let percentUsed else { return 1 }
        return clamped(Double(percentUsed) / 100)
    }

    nonisolated static func clamped(_ value: Double) -> Double {
        value.isNaN ? 0 : min(max(value, 0), 1)
    }

    var body: some View {
        Capsule()
            .fill(color.opacity(0.16))
            .overlay {
                GeometryReader { proxy in
                    Capsule()
                        .fill(color.gradient)
                        .frame(width: width(in: proxy.size))
                }
            }
            .frame(height: 8)
            .animation(reduceMotion ? nil : .ledger, value: fraction)
            .accessibilityHidden(true)
    }

    // A non-zero value stays visible as at least a dot.
    private func width(in size: CGSize) -> CGFloat {
        let value = Self.clamped(fraction)
        return value == 0 ? 0 : max(size.height, size.width * value)
    }
}
