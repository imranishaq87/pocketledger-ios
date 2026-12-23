import SwiftUI

/// A decorative category icon. The category name is always shown next to it.
struct CategoryBadge: View {
    let style: CategoryStyle
    @ScaledMetric(relativeTo: .body) private var scaledSide: CGFloat = 40

    // Capped so that large text keeps its room next to the badge.
    private var side: CGFloat { min(scaledSide, 60) }

    var body: some View {
        Image(systemName: style.symbol)
            .font(.system(size: side * 0.44, weight: .semibold))
            .foregroundStyle(style.color)
            .frame(width: side, height: side)
            .background(style.color.opacity(0.16), in: .rect(cornerRadius: side * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}
