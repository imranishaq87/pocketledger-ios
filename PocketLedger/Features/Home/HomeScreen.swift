import LedgerDomain
import SwiftUI

struct HomeScreen: View {
    let today: LedgerDate
    let edit: (EditorRoute) -> Void

    @State private var model: HomeViewModel
    @SceneStorage("home.month") private var storedMonth = 0

    init(dependencies: AppDependencies, today: LedgerDate, edit: @escaping (EditorRoute) -> Void) {
        self.today = today
        self.edit = edit
        _model = State(initialValue: HomeViewModel(dependencies: dependencies))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.largeSpacing) {
                // Outside the loading state, so a month that cannot be shown can still be left.
                MonthPager(
                    title: model.monthTitle,
                    previous: model.canShowPrevious ? { model.showPrevious() } : nil,
                    next: model.canShowNext ? { model.showNext() } : nil
                )
                LoadStateView(state: model.state, retry: { Task { await model.reload() } }, content: month)
            }
            .padding(.horizontal, Metrics.largeSpacing)
            .padding(.vertical, Metrics.spacing)
            .frame(maxWidth: Metrics.readableWidth)
            .frame(maxWidth: .infinity)
        }
        .background(Color.canvas)
        .navigationTitle("Home")
        .toolbar {
            Button("Add transaction", systemImage: "plus") { edit(.new) }
        }
        .task {
            model.restore(monthKey: storedMonth)
            await model.observe()
        }
        .onChange(of: model.month) { storedMonth = model.month.key }
        .onChange(of: today, initial: true) { model.today = today }
    }

    @ViewBuilder
    private func month(_ content: HomeContent) -> some View {
        if content.isEmpty {
            ContentUnavailableView {
                Label("No activity in \(model.monthTitle)", systemImage: "calendar")
            } description: {
                Text("Income and expenses for this month will appear here, each currency kept separate.")
            } actions: {
                Button("Add transaction") { edit(.new) }
                    .buttonStyle(.borderedProminent)
                    .tint(.heroStart)
                    .controlSize(.large)
            }
        } else {
            ForEach(content.cards) { card in
                CurrencySummaryCard(
                    currencyCode: card.id,
                    balance: card.balance,
                    isNegative: card.isNegative,
                    income: card.income,
                    expenses: card.expenses
                )
            }
            if !content.spending.isEmpty {
                section("Spending") {
                    ForEach(content.spending, content: SpendingRow.init)
                }
            }
            section("Recent") {
                ForEach(content.recent) { day in
                    Text(verbatim: day.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.secondaryText)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(day.rows) { row in
                        Button {
                            edit(.edit(row.id))
                        } label: {
                            TransactionRow(row)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func section(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Metrics.smallSpacing) {
            Text(title)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: Metrics.spacing, content: content)
                .ledgerCard()
        }
    }
}

private struct SpendingRow: View {
    let row: HomeContent.Spending

    var body: some View {
        let style = CategoryStyle(iconKey: row.iconKey, colorKey: row.colorKey)
        HStack(spacing: Metrics.spacing) {
            CategoryBadge(style: style)
            VStack(spacing: Metrics.smallSpacing) {
                TitleAmountLayout {
                    Text(verbatim: row.name)
                        .font(.body.weight(.medium))
                } amount: {
                    AmountText(text: row.amount)
                        .font(.system(.body, design: .rounded, weight: .semibold))
                }
                ProgressBar(fraction: row.share, color: style.color)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(row.name), \(row.amount)"))
    }
}
