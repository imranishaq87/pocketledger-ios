import SwiftUI

/// The row that opens the currency picker. It stacks at accessibility sizes instead of breaking the word.
struct CurrencyRow: View {
    let code: String

    var body: some View {
        TitleAmountLayout {
            Text("Currency")
        } amount: {
            Text(verbatim: code)
                .foregroundStyle(Color.secondaryText)
        }
        .accessibilityElement(children: .combine)
    }
}
