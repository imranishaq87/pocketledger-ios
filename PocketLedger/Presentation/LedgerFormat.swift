import Foundation
import LedgerDomain

/// Turns ledger values into text for the user's locale. Months are always Gregorian.
nonisolated struct LedgerFormat: Sendable {
    var locale: Locale = .autoupdatingCurrent
    var timeZone: TimeZone = .autoupdatingCurrent

    /// The earliest date offered in pickers; Foundation shows earlier dates in the Julian calendar.
    static let earliestPickerYear = 1583

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.timeZone = timeZone
        return calendar
    }

    /// The amount with its ISO code and all of the currency's decimals.
    func amount(_ money: Money) -> String {
        let text = decimal(money).formatted(
            Decimal.FormatStyle.Currency(code: money.currency.code, locale: locale)
                .presentation(.isoCode)
                .precision(.fractionLength(money.currency.fractionDigits))
        )
        // A true minus sign, which is wider than a hyphen and read correctly.
        return text.replacingOccurrences(of: "-", with: "\u{2212}")
    }

    /// A transaction's amount: expenses carry a minus sign.
    func amount(of transaction: Transaction) -> String {
        guard transaction.type == .expense, let negated = try? transaction.amount.negated() else {
            return amount(transaction.amount)
        }
        return amount(negated)
    }

    /// The amount as a form field shows it: no code or grouping, with the locale's decimal separator.
    func inputText(_ money: Money) -> String {
        money.plainText.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
    }

    /// "Today", "Yesterday", or the weekday and date, with the year when it is not this year.
    func dayTitle(_ date: LedgerDate, today: LedgerDate) -> String {
        if date == today { return String(localized: "Today") }
        let noon = today.date(in: timeZone)
        if let previous = calendar.date(byAdding: .day, value: -1, to: noon),
           date == LedgerDate(previous, timeZone: timeZone) {
            return String(localized: "Yesterday")
        }
        let base = style.weekday(.wide).day().month(.abbreviated)
        return date.date(in: timeZone).formatted(date.year == today.year ? base : base.year())
    }

    func shortDate(_ date: LedgerDate, today: LedgerDate) -> String {
        let base = style.day().month(.abbreviated)
        return date.date(in: timeZone).formatted(date.year == today.year ? base : base.year())
    }

    func month(_ month: YearMonth) -> String {
        month.first.date(in: timeZone).formatted(style.month(.wide).year())
    }

    private var style: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
    }

    // Built from the integer and an exponent, never through a floating-point value.
    private func decimal(_ money: Money) -> Decimal {
        Decimal(
            sign: money.minorUnits < 0 ? .minus : .plus,
            exponent: -money.currency.fractionDigits,
            significand: Decimal(money.minorUnits.magnitude)
        )
    }
}
