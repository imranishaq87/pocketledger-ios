import LedgerDomain
import SwiftUI

struct CategoriesScreen: View {
    private let dependencies: AppDependencies
    @State private var model: CategoriesViewModel
    @State private var form: CategoryRoute?

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _model = State(initialValue: CategoriesViewModel(dependencies: dependencies))
    }

    var body: some View {
        LoadStateView(state: model.state, retry: { Task { await model.reload() } }, content: list)
            .background(Color.canvas)
            .navigationTitle("Categories")
            .toolbar {
                Button("Add category", systemImage: "plus") { form = .new }
            }
            .sheet(item: $form) { route in
                CategoryFormView(route: route, dependencies: dependencies)
            }
            .task { await model.observe() }
    }

    private func list(_ categories: [LedgerDomain.Category]) -> some View {
        List {
            section("Expense", categories.filter { $0.type == .expense })
            section("Income", categories.filter { $0.type == .income })
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .ledgerAnimation(value: categories)
    }

    private func section(_ title: LocalizedStringKey, _ categories: [LedgerDomain.Category]) -> some View {
        Section(title) {
            ForEach(categories, id: \.id) { category in
                Button {
                    form = .edit(category.id)
                } label: {
                    row(category)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func row(_ category: LedgerDomain.Category) -> some View {
        HStack(spacing: Metrics.spacing) {
            CategoryBadge(style: CategoryStyle(iconKey: category.iconKey, colorKey: category.colorKey))
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: category.name)
                    .font(.body.weight(.medium))
                Text(subtitle(category))
                    .font(.footnote)
                    .foregroundStyle(Color.secondaryText)
            }
            Spacer()
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, Metrics.tightSpacing)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func subtitle(_ category: LedgerDomain.Category) -> LocalizedStringKey {
        switch (category.type, category.isBuiltIn) {
        case (.expense, true): "Expense · Built-in"
        case (.expense, false): "Expense · Custom"
        case (.income, true): "Income · Built-in"
        case (.income, false): "Income · Custom"
        }
    }
}
