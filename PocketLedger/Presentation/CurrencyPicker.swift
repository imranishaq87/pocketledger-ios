import LedgerDomain
import SwiftUI

/// A searchable list of the supported currencies, so an unknown code cannot be entered.
struct CurrencyPicker: View {
    @Binding var code: String
    @State private var query = ""
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    var body: some View {
        List(matches, id: \.code) { currency in
            Button {
                code = currency.code
                dismiss()
            } label: {
                HStack {
                    Text(verbatim: currency.code)
                        .font(.body.weight(.semibold).monospaced())
                    Text(verbatim: name(of: currency))
                        .foregroundStyle(Color.secondaryText)
                    Spacer()
                    if currency.code == code {
                        Image(systemName: "checkmark")
                            .foregroundStyle(.tint)
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(currency.code == code ? .isSelected : [])
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
        .navigationTitle("Currency")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var matches: [Currency] {
        guard !query.isEmpty else { return Currency.supported }
        return Currency.supported.filter {
            $0.code.localizedCaseInsensitiveContains(query) || name(of: $0).localizedCaseInsensitiveContains(query)
        }
    }

    private func name(of currency: Currency) -> String {
        locale.localizedString(forCurrencyCode: currency.code) ?? currency.code
    }
}
