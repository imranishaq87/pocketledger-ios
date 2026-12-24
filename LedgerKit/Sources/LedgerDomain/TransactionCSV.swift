/// The export format shared with the Android app: comma separated, LF line endings, UTF-8 without BOM.
public enum TransactionCSV {
    private static let header = ["Transaction ID", "Date", "Type", "Amount", "Currency", "Category", "Description"]

    public static func fileName(for exportDate: LedgerDate) -> String {
        "pocketledger_transactions_\(exportDate.iso8601).csv"
    }

    /// Rows are written in the order given.
    public static func make(_ transactions: [Transaction], categories: [CategoryID: Category]) -> String {
        let rows = transactions.map { row in
            [
                row.id.rawValue,
                row.date.iso8601,
                row.type.rawValue,
                row.amount.plainText,
                row.amount.currency.code,
                categories[row.categoryID]?.name ?? "",
                row.details
            ]
        }
        return ([header] + rows)
            .map { $0.map(cell).joined(separator: ",") + "\n" }
            .joined()
    }

    // Scalars, not characters: CR followed by LF is a single Swift character.
    private static func cell(_ value: String) -> String {
        guard value.unicodeScalars.contains(where: { ",\"\n\r".unicodeScalars.contains($0) }) else { return value }
        var quoted = "\"".unicodeScalars
        for scalar in value.unicodeScalars {
            if scalar == "\"" { quoted.append(scalar) }
            quoted.append(scalar)
        }
        quoted.append("\"")
        return String(quoted)
    }
}
