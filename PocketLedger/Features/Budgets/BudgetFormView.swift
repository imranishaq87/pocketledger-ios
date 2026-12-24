import LedgerDomain
import SwiftUI

struct BudgetFormView: View {
    @State private var model: BudgetFormViewModel
    @FocusState private var amountFocused: Bool

    init(route: BudgetRoute, dependencies: AppDependencies) {
        _model = State(initialValue: BudgetFormViewModel(route: route, dependencies: dependencies))
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(model.isEditing ? Text("Edit budget") : Text("New budget"))
                .modifier(FormToolbar(
                    hasChanges: model.hasChanges,
                    canSave: model.phase == .editing && !model.isSaving,
                    save: model.save
                ))
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") { amountFocused = false }
                    }
                }
        }
        .task {
            await model.load()
            if !model.isEditing {
                try? await Task.sleep(for: .milliseconds(500))
                amountFocused = true
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView()
        case .editing:
            form
        case .missing(let message):
            ContentUnavailableView {
                Label(message.title, systemImage: "questionmark.circle")
            } description: {
                Text(verbatim: message.detail)
            }
        case .failed(let message):
            ContentUnavailableView {
                Label(message.title, systemImage: "exclamationmark.triangle")
            } description: {
                Text(verbatim: message.detail)
            } actions: {
                Button("Retry") { Task { await model.load() } }
            }
        }
    }

    private var form: some View {
        RevealingForm(errorMessage: model.errorMessage) {
            Section {
                TextField(text: $model.amountText, prompt: Text(verbatim: "0")) {
                    Text("Amount")
                }
                .keyboardType(.decimalPad)
                .focused($amountFocused)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .padding(.vertical, Metrics.smallSpacing)
                .accessibilityIdentifier("form.amount")
                NavigationLink {
                    CurrencyPicker(code: $model.currencyCode)
                } label: {
                    LabeledContent("Currency", value: model.currencyCode)
                }
            } header: {
                if let month = model.month {
                    Text(verbatim: model.format.month(month))
                }
            }

            Section("Category") {
                if model.categories.isEmpty {
                    Text("No expense categories yet. Create one first.")
                        .foregroundStyle(Color.secondaryText)
                } else {
                    CategoryGrid(categories: model.categories, selection: $model.categoryID)
                }
            }

            if model.isEditing {
                DeleteSection(
                    title: "Delete budget",
                    question: "Delete budget?",
                    explanation: "The category and its transactions stay. Only this month's budget is removed.",
                    delete: model.delete
                )
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }
}
