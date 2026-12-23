import SwiftUI
import Testing
import UIKit
@testable import PocketLedger

private let styles = CategoryStyle.iconKeys.flatMap { icon in
    CategoryStyle.colorKeys.map { CategoryStyle(iconKey: icon, colorKey: $0) }
}

private func luminance(_ color: UIColor) -> Double {
    var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
    color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    func linear(_ value: CGFloat) -> Double {
        let value = Double(value)
        return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
}

private func contrast(_ first: String, _ second: String, _ style: UIUserInterfaceStyle) throws -> Double {
    let traits = UITraitCollection(userInterfaceStyle: style)
    let values = try [first, second].map { name in
        luminance(try #require(UIColor(named: name, in: .main, compatibleWith: traits)).resolvedColor(with: traits))
    }
    return (values.max()! + 0.05) / (values.min()! + 0.05)
}

@Suite struct DesignSystemTests {
    @Test(arguments: CategoryStyle.iconKeys)
    func everyIconKeyHasASymbolOnThisSystem(key: String) throws {
        let symbol = try #require(CategoryStyle.symbols[key])
        #expect(UIImage(systemName: symbol) != nil)
    }

    @Test func otherSymbolsExistOnThisSystem() {
        let names = [
            CategoryStyle.fallbackSymbol, "arrow.down.left", "arrow.up.right", "chevron.backward", "chevron.forward",
            "exclamationmark.triangle", "exclamationmark.triangle.fill", "checkmark.circle.fill", "xmark",
            "externaldrive.badge.exclamationmark"
        ]
        #expect(names.filter { UIImage(systemName: $0) == nil }.isEmpty)
    }

    @Test func everyColourIsInTheCatalogue() {
        let names = styles.map(\.colorName) + ["Income", "Expense", "HeroStart", "HeroEnd", "HeroNegative"]
        #expect(Set(names).filter { UIColor(named: $0) == nil }.isEmpty)
    }

    @Test func unknownKeysFallBack() {
        let style = CategoryStyle(iconKey: "rocket", colorKey: "pink")
        #expect(style.symbol == "square.grid.2x2")
        #expect(style.colorName == "CategoryGreen")
    }

    @Test(arguments: [("HeroStart", 3.0), ("HeroEnd", 4.5)])
    func negativeBalanceIsReadableOnTheHeroCard(background: String, minimum: Double) throws {
        #expect(try contrast("HeroNegative", background, .light) >= minimum)
        #expect(try contrast("HeroNegative", background, .dark) >= minimum)
    }

    @Test(arguments: [(nil, 1.0), (0, 0.0), (45, 0.45), (100, 1.0), (250, 1.0), (-5, 0.0)] as [(Int?, Double)])
    func budgetBarIsClamped(percent: Int?, fraction: Double) {
        #expect(ProgressBar.fraction(percentUsed: percent) == fraction)
    }
}
