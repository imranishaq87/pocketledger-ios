import LedgerDomain
import SwiftUI

struct TransactionEditorView: View {
    @State private var model: TransactionEditorViewModel
    @State private var confirmsDelete = false
    @State private var confirmsDiscard = false
    @FocusState private var focus: Field?
    @Environment(\.dismiss) private var dismiss

    private enum Field {
        case amount, details
    }

    init(route: EditorRoute, dependencies: AppDependencies) {
        _model = State(initialValue: TransactionEditorViewModel(route: route, dependencies: dependencies))
    }

    var body: some View {
        NavigationStack {
            content
                .background(Color.canvas)
                .navigationTitle(model.isEditing ? Text("Edit transaction") : Text("Add transaction"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbar }
        }
        .interactiveDismissDisabled(model.hasChanges)
        .task {
            await model.load()
            if !model.isEditing {
                // Focus is dropped if it is requested while the sheet is still moving.
                try? await Task.sleep(for: .milliseconds(500))
                focus = .amount
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .editing:
            form
        case .missing:
            ContentUnavailableView(
                "Transaction not found",
                systemImage: "questionmark.circle",
                description: Text("It may have been deleted.")
            )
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
        Form {
            Section {
                Picker("Type", selection: Binding(get: { model.type }, set: { model.select(type: $0) })) {
                    Text("Expense").tag(TransactionType.expense)
                    Text("Income").tag(TransactionType.income)
                }
                .pickerStyle(.segmented)
                amountField
                NavigationLink {
                    CurrencyPicker(code: $model.currencyCode)
                } label: {
                    LabeledContent("Currency", value: model.currencyCode)
                }
            }

            Section("Category") {
                if model.choices.isEmpty {
                    Text(verbatim: model.missingCategoryMessage)
                        .foregroundStyle(.secondary)
                } else {
                    CategoryGrid(categories: model.choices, selection: $model.categoryID)
                }
            }

            Section {
                TextField("Description (optional)", text: $model.details, axis: .vertical)
                    .lineLimit(1...4)
                    .focused($focus, equals: .details)
                datePicker
            }

            if let error = model.errorMessage {
                Section {
                    Label(error, systemImage: "exclamationmark.circle.fill")
                        .foregroundStyle(Color.ledgerExpense)
                        .accessibilityIdentifier("editor.error")
                }
            }

            if model.isEditing {
                Section {
                    Button("Delete transaction", role: .destructive) { confirmsDelete = true }
                        .frame(maxWidth: .infinity)
                        .confirmationDialog(
                            "Delete transaction?",
                            isPresented: $confirmsDelete,
                            titleVisibility: .visible
                        ) {
                            Button("Delete", role: .destructive) {
                                Task {
                                    if await model.delete() { dismiss() }
                                }
                            }
                        } message: {
                            Text("This removes the transaction from this device.")
                        }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .animation(.ledger, value: model.errorMessage)
        .sensoryFeedback(.error, trigger: model.errorMessage) { _, new in new != nil }
    }

    private var amountField: some View {
        TextField(text: $model.amountText, prompt: Text(verbatim: "0")) {
            Text("Amount")
        }
        .keyboardType(.decimalPad)
        .focused($focus, equals: .amount)
        .font(.system(.largeTitle, design: .rounded, weight: .bold))
        .monospacedDigit()
        .multilineTextAlignment(.center)
        .foregroundStyle(model.type == .income ? Color.ledgerIncome : .primary)
        .padding(.vertical, Metrics.smallSpacing)
        .accessibilityIdentifier("editor.amount")
    }

    private var datePicker: some View {
        let zone = model.format.timeZone
        let selection = Binding(
            get: { model.date.date(in: zone) },
            set: { model.date = LedgerDate($0, timeZone: zone) }
        )
        let calendar = model.format.calendar
        let earliest = calendar.date(from: DateComponents(year: LedgerFormat.earliestPickerYear, month: 1, day: 1))
        return DatePicker(
            "Date",
            selection: selection,
            in: (earliest ?? .distantPast)...,
            displayedComponents: .date
        )
        .environment(\.calendar, calendar)
        .environment(\.timeZone, zone)
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") {
                if model.hasChanges {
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
                    if await model.save() { dismiss() }
                }
            }
            .disabled(model.phase != .editing || model.isSaving)
        }
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button("Done") { focus = nil }
        }
    }
}
