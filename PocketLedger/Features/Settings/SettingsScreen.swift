import SwiftUI

struct SettingsScreen: View {
    let appearance: AppearanceModel

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Form {
            Section {
                Picker("Appearance", selection: Binding(get: { appearance.mode }, set: { appearance.set($0) })) {
                    ForEach(AppearanceMode.allCases, id: \.self) { mode in
                        // Icons give way to the words at accessibility sizes.
                        if typeSize.isAccessibilitySize {
                            Text(mode.title).tag(mode)
                        } else {
                            Label(mode.title, systemImage: mode.symbol).tag(mode)
                        }
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text("Appearance")
            } footer: {
                Text("Choose how PocketLedger looks on this device.")
                    .foregroundStyle(Color.secondaryText)
            }

            Section("About") {
                Label {
                    Text(
                        """
                        Transactions, categories, and budgets stay on this device. \
                        Amounts keep the currency you enter, and totals are never mixed.
                        """
                    )
                } icon: {
                    Image(systemName: "lock.iphone")
                }
                LabeledContent("Version", value: Bundle.main.marketingVersion)
            }
        }
        .navigationTitle("Settings")
        .sensoryFeedback(.selection, trigger: appearance.mode)
    }
}

extension AppearanceMode {
    var title: LocalizedStringKey {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var symbol: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }
}

extension Bundle {
    var marketingVersion: String {
        object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }
}
