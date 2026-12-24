import LedgerDomain
import SwiftUI

struct BudgetsScreen: View {
    private let dependencies: AppDependencies
    @State private var model: BudgetsViewModel
    @State private var form: BudgetRoute?
    @SceneStorage("budgets.month") private var storedMonth = 0

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _model = State(initialValue: BudgetsViewModel(dependencies: dependencies))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.largeSpacing) {
                MonthPager(
                    title: model.monthTitle,
                    previous: model.canShowPrevious ? { Task { await model.showPrevious() } } : nil,
                    next: model.canShowNext ? { Task { await model.showNext() } } : nil
                )
                LoadStateView(state: model.state, retry: { Task { await model.reload() } }, content: list)
            }
            .padding(.horizontal, Metrics.largeSpacing)
            .padding(.vertical, Metrics.spacing)
            .frame(maxWidth: Metrics.readableWidth)
            .frame(maxWidth: .infinity)
        }
        .background(Color.canvas)
        .navigationTitle("Budgets")
        .toolbar {
            Button("Add budget", systemImage: "plus") { form = .new(model.month) }
        }
        .sheet(item: $form) { route in
            BudgetFormView(route: route, dependencies: dependencies)
        }
        .task {
            model.restore(monthKey: storedMonth)
            await model.observe()
        }
        .onChange(of: model.month) { storedMonth = model.month.key }
    }

    @ViewBuilder
    private func list(_ content: BudgetsContent) -> some View {
        if content.rows.isEmpty {
            ContentUnavailableView {
                Label("No budgets for \(model.format.month(content.month))", systemImage: "chart.pie")
            } description: {
                Text("Add a monthly budget for an expense category.")
            } actions: {
                Button("Add budget") { form = .new(model.month) }
                    .buttonStyle(.borderedProminent)
                    .tint(.heroStart)
                    .controlSize(.large)
            }
        } else {
            ForEach(content.rows) { row in
                Button {
                    form = .edit(row.id)
                } label: {
                    BudgetCard(row: row)
                }
                .buttonStyle(.plain)
            }
            Text("Spending counts expense transactions in the budget currency only.")
                .font(.footnote)
                .foregroundStyle(Color.secondaryText)
                .multilineTextAlignment(.center)
        }
    }
}

private struct BudgetCard: View {
    let row: BudgetRowContent

    var body: some View {
        let style = CategoryStyle(iconKey: row.iconKey, colorKey: row.colorKey)
        VStack(alignment: .leading, spacing: Metrics.spacing) {
            HStack(spacing: Metrics.spacing) {
                CategoryBadge(style: style)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: row.name)
                        .font(.headline)
                    Text(verbatim: row.spentOfAmount)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(Color.secondaryText)
                }
            }
            ProgressBar(fraction: row.fraction, color: row.isOver ? .ledgerExpense : style.color)
            TitleAmountLayout {
                Label(row.status, systemImage: row.isOver ? "exclamationmark.triangle.fill" : "gauge.medium")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(row.isOver ? Color.ledgerExpense : .secondaryText)
            } amount: {
                AmountText(text: row.remaining, tone: row.isOver ? .expense : .neutral)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
            }
        }
        .ledgerCard()
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(row.name), \(row.spentOfAmount)"))
        .accessibilityValue(Text(verbatim: "\(row.status), \(row.remaining)"))
    }
}
