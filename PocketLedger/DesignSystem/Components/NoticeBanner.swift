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
            Button("Dismiss", systemImage: "xmark", action: dismiss)
                .labelStyle(.iconOnly)
                .font(.footnote.weight(.bold))
                .foregroundStyle(.secondary)
                .frame(width: Metrics.minimumTarget, height: Metrics.minimumTarget)
                .contentShape(.rect)
        }
        .padding(.leading, Metrics.largeSpacing)
        .padding(.trailing, Metrics.tightSpacing)
        .background(.regularMaterial, in: .capsule)
        .shadow(color: .black.opacity(0.12), radius: 16, y: 6)
    }
}
