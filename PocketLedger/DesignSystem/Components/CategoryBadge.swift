import SwiftUI

/// A decorative category icon. The category name is always shown next to it.
struct CategoryBadge: View {
    let style: CategoryStyle
    @ScaledMetric(relativeTo: .body) private var side: CGFloat = 40

    var body: some View {
        Image(systemName: style.symbol)
            .font(.system(size: side * 0.44, weight: .semibold))
            .foregroundStyle(style.color)
            .frame(width: side, height: side)
            .background(style.color.opacity(0.16), in: .rect(cornerRadius: side * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}
