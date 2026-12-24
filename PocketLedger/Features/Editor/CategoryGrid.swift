import LedgerDomain
import SwiftUI

/// Categories as large tap targets, so choosing one takes a single touch.
struct CategoryGrid: View {
    let categories: [LedgerDomain.Category]
    @Binding var selection: CategoryID?

    @ScaledMetric(relativeTo: .caption) private var minimumWidth: CGFloat = 68

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumWidth), alignment: .top)], spacing: Metrics.spacing) {
            ForEach(categories, id: \.id) { category in
                cell(category)
            }
        }
        .padding(.vertical, Metrics.tightSpacing)
        .animation(.ledger, value: selection)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func cell(_ category: LedgerDomain.Category) -> some View {
        let style = CategoryStyle(iconKey: category.iconKey, colorKey: category.colorKey)
        let isSelected = selection == category.id
        return Button {
            selection = category.id
        } label: {
            VStack(spacing: Metrics.tightSpacing) {
                CategoryBadge(style: style)
                    .padding(Metrics.tightSpacing)
                    .overlay {
                        RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous)
                            .strokeBorder(style.color, lineWidth: isSelected ? 2 : 0)
                    }
                Text(verbatim: category.name)
                    .font(.caption.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: category.name))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
