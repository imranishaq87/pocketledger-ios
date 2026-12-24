import SwiftUI

/// A decorative category icon. The category name is always shown next to it.
struct CategoryBadge: View {
    let style: CategoryStyle
    @ScaledMetric(relativeTo: .body) private var scaledSide: CGFloat = 40

    @Environment(\.dynamicTypeSize) private var typeSize

    // At accessibility sizes the badge shrinks, so that the words beside it get the width.
    private var side: CGFloat { typeSize.isAccessibilitySize ? 34 : min(scaledSide, 60) }

    var body: some View {
        Image(systemName: style.symbol)
            .font(.system(size: side * 0.44, weight: .semibold))
            .foregroundStyle(style.color)
            .frame(width: side, height: side)
            .background(style.color.opacity(0.16), in: .rect(cornerRadius: side * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}
