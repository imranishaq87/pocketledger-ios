import SwiftUI

/// A short, dismissible result message. The caller announces it to VoiceOver.
struct NoticeBanner: View {
    let message: String
    let isError: Bool
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: Metrics.spacing) {
            Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .foregroundStyle(isError ? Color.ledgerExpense : .ledgerIncome)
                .accessibilityHidden(true)
            Text(verbatim: message)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: dismiss) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .frame(minWidth: Metrics.minimumTarget, minHeight: Metrics.minimumTarget)
                    .contentShape(.rect)
            }
            .foregroundStyle(Color.secondaryText)
            .accessibilityLabel("Dismiss")
        }
        .padding(.vertical, Metrics.smallSpacing)
        .padding(.leading, Metrics.largeSpacing)
        .padding(.trailing, Metrics.tightSpacing)
        .background(.regularMaterial, in: .rect(cornerRadius: Metrics.cardRadius, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 16, y: 6)
    }
}
