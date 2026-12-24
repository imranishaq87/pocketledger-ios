import LedgerDomain
import SwiftUI

struct ActivityScreen: View {
    let today: LedgerDate
    let edit: (EditorRoute) -> Void

    @State private var model: ActivityViewModel
    @State private var export = ExportModel()
    @State private var showsFilters = false
    @SceneStorage("activity.filter") private var storedFilter = ""

    init(dependencies: AppDependencies, today: LedgerDate, edit: @escaping (EditorRoute) -> Void) {
        self.today = today
        self.edit = edit
        _model = State(initialValue: ActivityViewModel(dependencies: dependencies))
    }

    var body: some View {
        LoadStateView(state: model.state, retry: { Task { await model.reload() } }, content: list)
            .background(Color.canvas)
            .navigationTitle("Activity")
            .searchable(text: $model.filter.text, prompt: "Search description or category")
            .toolbar { toolbar }
            .task {
                model.restore(storedFilter)
                await model.observe()
            }
            .onChange(of: model.filter) { storedFilter = StoredFilter.encode(model.filter) }
            .onChange(of: today, initial: true) { model.today = today }
            .sheet(isPresented: $showsFilters) {
                if case .loaded(let content) = model.state {
                    ActivityFilterView(model: model, categories: content.categories)
                }
            }
            .fileExporter(
                isPresented: $export.isPresented,
                document: export.document,
                contentTypes: [.commaSeparatedText],
                defaultFilename: export.fileName,
                onCompletion: export.finish,
                onCancellation: export.cancel
            )
            .safeAreaInset(edge: .bottom) { banner }
            .ledgerAnimation(value: export.notice)
            .onChange(of: export.notice) { _, notice in
                if let notice {
                    AccessibilityNotification.Announcement(notice.message).post()
                }
            }
    }

    private func list(_ content: ActivityContent) -> some View {
        List {
            if !content.all.isEmpty {
                Picker("Type", selection: $model.filter.type) {
                    Text("All").tag(TransactionType?.none)
                    Text("Income").tag(TransactionType?.some(.income))
                    Text("Expense").tag(TransactionType?.some(.expense))
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            ForEach(content.sections) { section in
                Section {
                    ForEach(section.rows, id: \.id) { transaction in
                        Button {
                            edit(.edit(transaction.id))
                        } label: {
                            TransactionRow(model.row(transaction, in: content))
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text(verbatim: section.title)
                        .foregroundStyle(Color.secondaryText)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
        // Animating the differences of a very long list would itself stall the screen.
        .ledgerAnimation(value: content.all.count < 500 ? content.visible : [])
        .overlay {
            if content.all.isEmpty {
                empty
            } else if content.visible.isEmpty {
                noMatches
            }
        }
    }

    private var empty: some View {
        ContentUnavailableView {
            Label("No transactions yet", systemImage: "tray")
        } description: {
            Text("Income and expenses you add will appear here.")
        } actions: {
            Button("Add transaction") { edit(.new) }
                .buttonStyle(.borderedProminent)
                .tint(.heroStart)
        }
    }

    private var noMatches: some View {
        ContentUnavailableView {
            Label("No matching transactions", systemImage: "magnifyingglass")
        } description: {
            Text("Try a different search or clear the filters.")
        } actions: {
            Button("Clear filters") { model.clearFilters() }
        }
    }

    @ViewBuilder private var banner: some View {
        if let notice = export.notice {
            NoticeBanner(message: notice.message, isError: notice.isError) { export.dismissNotice() }
                .padding(Metrics.spacing)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button("Filters", systemImage: hasSheetFilters ? "line.3.horizontal.decrease.circle.fill"
                : "line.3.horizontal.decrease.circle") {
                showsFilters = true
            }
            .accessibilityValue(hasSheetFilters ? Text("On") : Text("Off"))
            .disabled(!isLoaded)
            if case .loaded(let content) = model.state {
                Menu("Export", systemImage: "square.and.arrow.up") {
                    Button("Export all") {
                        export.prepare(content.all, categories: content.categoriesByID, today: today)
                    }
                    Button("Export current view") {
                        export.prepare(content.visible, categories: content.categoriesByID, today: today)
                    }
                }
            }
            Button("Add transaction", systemImage: "plus") { edit(.new) }
        }
    }

    private var isLoaded: Bool {
        if case .loaded = model.state { true } else { false }
    }

    private var hasSheetFilters: Bool {
        model.filter.categoryID != nil || model.filter.from != nil || model.filter.through != nil
    }
}
