import SwiftUI

/// How a category's stored icon and colour keys are drawn.
nonisolated struct CategoryStyle: Equatable {
    static let iconKeys = ["utensils", "car", "receipt", "circle", "briefcase", "wallet", "tag", "gift"]
    static let colorKeys = ["amber", "blue", "slate", "gray", "green", "teal", "red", "purple"]
    static let fallbackSymbol = "square.grid.2x2"
    static let fallbackColorName = "CategoryGreen"

    let symbol: String
    let colorName: String

    init(iconKey: String, colorKey: String) {
        symbol = Self.symbols[iconKey] ?? Self.fallbackSymbol
        colorName = Self.colorKeys.contains(colorKey)
            ? "Category" + colorKey.prefix(1).uppercased() + colorKey.dropFirst()
            : Self.fallbackColorName
    }

    var color: Color { Color(colorName) }

    static let symbols: [String: String] = [
        "utensils": "fork.knife",
        "car": "car.fill",
        "receipt": "doc.text.fill",
        "circle": "circle.fill",
        "briefcase": "briefcase.fill",
        "wallet": "wallet.pass.fill",
        "tag": "tag.fill",
        "gift": "gift.fill"
    ]
}
