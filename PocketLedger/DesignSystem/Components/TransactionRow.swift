import SwiftUI

/// One transaction. It takes finished text, so it can be drawn without a store.
struct TransactionRow: View {
    let style: CategoryStyle
    let title: String
    let subtitle: String
    let amount: String
    let isIncome: Bool

    var body: some View {
        HStack(spacing: Metrics.spacing) {
            CategoryBadge(style: style)
            TitleAmountLayout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title)
                        .font(.body.weight(.medium))
                        .lineLimit(2)
                    Text(verbatim: subtitle)
                        .font(.footnote)
                        .foregroundStyle(Color.secondaryText)
                }
            } amount: {
                AmountText(text: amount, tone: isIncome ? .income : .neutral)
                    .font(.system(.body, design: .rounded, weight: .semibold))
            }
        }
        .padding(.vertical, Metrics.tightSpacing)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(title), \(amount)"))
        .accessibilityValue(Text(verbatim: subtitle))
    }
}

extension TransactionRow {
    init(_ content: TransactionRowContent) {
        self.init(
            style: CategoryStyle(iconKey: content.iconKey, colorKey: content.colorKey),
            title: content.title,
            subtitle: content.subtitle,
            amount: content.amount,
            isIncome: content.isIncome
        )
    }
}
