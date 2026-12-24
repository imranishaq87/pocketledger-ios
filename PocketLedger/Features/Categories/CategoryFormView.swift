import LedgerDomain
import SwiftUI

struct CategoryFormView: View {
    @State private var model: CategoryFormViewModel
    @FocusState private var nameFocused: Bool
    @ScaledMetric(relativeTo: .body) private var cellWidth: CGFloat = 52

    init(route: CategoryRoute, dependencies: AppDependencies) {
        _model = State(initialValue: CategoryFormViewModel(route: route, dependencies: dependencies))
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(model.isEditing ? Text("Edit category") : Text("New category"))
                .modifier(FormToolbar(
                    hasChanges: model.hasChanges,
                    canSave: model.phase == .editing && !model.isSaving,
                    save: model.save
                ))
        }
        .task {
            await model.load()
            if !model.isEditing {
                try? await Task.sleep(for: .milliseconds(500))
                nameFocused = true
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

    private var style: CategoryStyle {
        CategoryStyle(iconKey: model.iconKey, colorKey: model.colorKey)
    }

    private var form: some View {
        RevealingForm(errorMessage: model.errorMessage) {
            Section {
                HStack(spacing: Metrics.spacing) {
                    CategoryBadge(style: style)
                    TextField("Name", text: $model.name)
                        .font(.title3.weight(.semibold))
                        .focused($nameFocused)
                        .submitLabel(.done)
                }
                Picker("Type", selection: $model.type) {
                    Text("Expense").tag(TransactionType.expense)
                    Text("Income").tag(TransactionType.income)
                }
                .pickerStyle(.segmented)
                .disabled(model.isBuiltIn)
            } footer: {
                if model.isBuiltIn {
                    Text("Built-in categories keep their type and cannot be deleted.")
                }
            }

            Section("Icon") {
                grid(CategoryStyle.iconKeys, selection: model.iconKey, name: CategoryNames.icon) { key in
                    Image(systemName: CategoryStyle.symbols[key] ?? CategoryStyle.fallbackSymbol)
                        .font(.title3)
                        .foregroundStyle(key == model.iconKey ? style.color : .secondary)
                } select: {
                    model.iconKey = $0
                }
            }

            Section("Color") {
                grid(CategoryStyle.colorKeys, selection: model.colorKey, name: CategoryNames.color) { key in
                    Circle()
                        .fill(CategoryStyle(iconKey: model.iconKey, colorKey: key).color.gradient)
                        .padding(10)
                } select: {
                    model.colorKey = $0
                }
            }

            if model.isEditing && !model.isBuiltIn {
                DeleteSection(
                    title: "Delete category",
                    question: "Delete category?",
                    explanation: "Only a category without transactions or budgets can be deleted.",
                    delete: model.delete
                )
            }
        }
        .sensoryFeedback(.selection, trigger: [model.iconKey, model.colorKey])
    }

    private func grid(
        _ keys: [String],
        selection: String,
        name: @escaping (String) -> String,
        @ViewBuilder cell: @escaping (String) -> some View,
        select: @escaping (String) -> Void
    ) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: cellWidth))], spacing: Metrics.smallSpacing) {
            ForEach(keys, id: \.self) { key in
                Button {
                    select(key)
                } label: {
                    cell(key)
                        .frame(width: cellWidth, height: cellWidth)
                        .overlay {
                            Circle().strokeBorder(style.color, lineWidth: key == selection ? 2 : 0)
                        }
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: name(key)))
                .accessibilityAddTraits(key == selection ? .isSelected : [])
            }
        }
        .padding(.vertical, Metrics.tightSpacing)
        .ledgerAnimation(value: selection)
    }
}

/// Spoken names for the stored icon and colour keys.
enum CategoryNames {
    static func icon(_ key: String) -> String {
        switch key {
        case "utensils": String(localized: "Cutlery")
        case "car": String(localized: "Car")
        case "receipt": String(localized: "Receipt")
        case "circle": String(localized: "Circle")
        case "briefcase": String(localized: "Briefcase")
        case "wallet": String(localized: "Wallet")
        case "tag": String(localized: "Tag")
        case "gift": String(localized: "Gift")
        default: key
        }
    }

    static func color(_ key: String) -> String {
        switch key {
        case "amber": String(localized: "Amber")
        case "blue": String(localized: "Blue")
        case "slate": String(localized: "Slate")
        case "gray": String(localized: "Gray")
        case "green": String(localized: "Green")
        case "teal": String(localized: "Teal")
        case "red": String(localized: "Red")
        case "purple": String(localized: "Purple")
        default: key
        }
    }
}
