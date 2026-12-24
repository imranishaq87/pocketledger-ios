import SwiftUI

/// A title with its amount: side by side, or stacked at accessibility text sizes so neither is squeezed.
struct TitleAmountLayout<Title: View, Amount: View>: View {
    @ViewBuilder let title: Title
    @ViewBuilder let amount: Amount

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Metrics.tightSpacing) {
                title
                amount
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: Metrics.smallSpacing) {
                title
                Spacer(minLength: 0)
                amount
            }
        }
    }
}
