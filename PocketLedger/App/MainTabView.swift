import SwiftUI

enum AppTab: String, CaseIterable {
    case home, activity, budgets, categories, settings

    var title: LocalizedStringKey {
        switch self {
        case .home: "Home"
        case .activity: "Activity"
        case .budgets: "Budgets"
        case .categories: "Categories"
        case .settings: "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .home: "house"
        case .activity: "list.bullet.rectangle"
        case .budgets: "chart.pie"
        case .categories: "square.grid.2x2"
        case .settings: "gearshape"
        }
    }
}

struct MainTabView: View {
    let dependencies: AppDependencies

    @State private var selection = AppTab.home
    @State private var dayClock: DayClock
    @State private var editor: EditorRoute?
    @Environment(\.scenePhase) private var scenePhase

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _dayClock = State(initialValue: DayClock(clock: dependencies.clock))
    }

    var body: some View {
        TabView(selection: $selection) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Tab(tab.title, systemImage: tab.symbol, value: tab) {
                    NavigationStack {
                        // Replaced by the feature screens in the next phases.
                        Color.canvas
                            .ignoresSafeArea()
                            .navigationTitle(tab.title)
                            .toolbar {
                                if tab == .home || tab == .activity {
                                    Button("Add transaction", systemImage: "plus") { editor = .new }
                                }
                            }
                    }
                }
            }
        }
        .sheet(item: $editor) { route in
            TransactionEditorView(route: route, dependencies: dependencies)
        }
        .task { await dayClock.observe(.NSCalendarDayChanged) }
        .task { await dayClock.observe(.NSSystemTimeZoneDidChange) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                dayClock.refresh()
            }
        }
    }
}
