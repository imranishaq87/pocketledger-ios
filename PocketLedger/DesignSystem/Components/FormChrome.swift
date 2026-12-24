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

/// An error shown inside the form that caused it.
struct FormError: View {
    let message: String?

    var body: some View {
        if let message {
            Section {
                Label(message, systemImage: "exclamationmark.circle.fill")
                    .foregroundStyle(Color.ledgerExpense)
                    .accessibilityIdentifier("form.error")
            }
        }
    }
}
