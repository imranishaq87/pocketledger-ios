#if DEBUG
import SwiftUI

/// Every shared component with sample values, for previews and visual review.
struct DesignGallery: View {
    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.largeSpacing) {
                MonthPager(title: "December 2026", previous: {}, next: {})
                CurrencySummaryCard(
                    currencyCode: "USD",
                    balance: "USD 2,914.50",
                    isNegative: false,
                    income: "USD 4,200.00",
                    expenses: "USD 1,285.50"
                )
                VStack(spacing: Metrics.largeSpacing) {
                    sample("Food", icon: "utensils", color: "amber", amount: "USD 412.30", fraction: 0.82)
                    sample("Transport", icon: "car", color: "blue", amount: "USD 186.00", fraction: 0.37)
                    sample("Bills", icon: "receipt", color: "slate", amount: "USD 505.20", fraction: 1)
                    sample("Other", icon: "gift", color: "purple", amount: "USD 182.00", fraction: 0.36)
                }
                .ledgerCard()
                CurrencySummaryCard(
                    currencyCode: "PKR",
                    balance: "-PKR 12,450.00",
                    isNegative: true,
                    income: "PKR 0.00",
                    expenses: "PKR 12,450.00"
                )
                NoticeBanner(message: "Exported 24 transactions", isError: false, dismiss: {})
            }
            .padding()
            .frame(maxWidth: Metrics.readableWidth)
            .frame(maxWidth: .infinity)
        }
        .background(Color.canvas)
    }

    private func sample(_ name: String, icon: String, color: String, amount: String, fraction: Double) -> some View {
        let style = CategoryStyle(iconKey: icon, colorKey: color)
        return HStack(spacing: Metrics.spacing) {
            CategoryBadge(style: style)
            VStack(spacing: Metrics.smallSpacing) {
                TitleAmountLayout {
                    Text(verbatim: name).font(.body.weight(.medium))
                } amount: {
                    AmountText(text: amount).font(.system(.body, design: .rounded, weight: .semibold))
                }
                ProgressBar(fraction: fraction, color: style.color)
            }
        }
    }
}

#Preview("Light") {
    DesignGallery()
}

#Preview("Dark") {
    DesignGallery().preferredColorScheme(.dark)
}

#Preview("Largest text") {
    DesignGallery().dynamicTypeSize(.accessibility5)
}
#endif
