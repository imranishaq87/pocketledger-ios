import SwiftUI

/// Cancel and Save for a form sheet, asking before changes are thrown away.
struct FormToolbar: ViewModifier {
    let hasChanges: Bool
    let canSave: Bool
    let save: () async -> Bool

    @State private var confirmsDiscard = false
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(hasChanges)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasChanges {
                            confirmsDiscard = true
                        } else {
                            dismiss()
                        }
                    }
                    .confirmationDialog("Discard changes?", isPresented: $confirmsDiscard, titleVisibility: .visible) {
                        Button("Discard", role: .destructive) { dismiss() }
                        Button("Keep editing", role: .cancel) {}
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            if await save() { dismiss() }
                        }
                    }
                    .disabled(!canSave)
                }
            }
    }
}

/// The destructive button at the end of a form, always confirmed.
struct DeleteSection: View {
    let title: LocalizedStringKey
    let question: LocalizedStringKey
    let explanation: LocalizedStringKey
    let delete: () async -> Bool

    @State private var confirms = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Section {
            Button(title, role: .destructive) { confirms = true }
                .frame(maxWidth: .infinity)
                .confirmationDialog(question, isPresented: $confirms, titleVisibility: .visible) {
                    Button("Delete", role: .destructive) {
                        Task {
                            if await delete() { dismiss() }
                        }
                    }
                } message: {
                    Text(explanation)
                }
        }
    }
}

/// A form whose error is pinned under the navigation bar, visible wherever the form is scrolled, and announced.
struct RevealingForm<Content: View>: View {
    let errorMessage: String?
    @ViewBuilder let content: Content

    var body: some View {
        Form {
            content
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.ledgerExpense)
                    .ledgerCard(padding: Metrics.spacing)
                    .padding(.horizontal, Metrics.largeSpacing)
                    .padding(.vertical, Metrics.smallSpacing)
                    .background(Color.canvas)
                    .accessibilityIdentifier("form.error")
                    .transition(.opacity)
            }
        }
        .ledgerAnimation(value: errorMessage)
        .sensoryFeedback(.error, trigger: errorMessage) { _, new in new != nil }
        .onChange(of: errorMessage) { _, message in
            if let message {
                AccessibilityNotification.Announcement(message).post()
            }
        }
    }
}
