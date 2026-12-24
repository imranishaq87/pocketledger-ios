import Testing
@testable import LedgerDomain

private let header = "Transaction ID,Date,Type,Amount,Currency,Category,Description\n"

private func lookup() throws -> [CategoryID: Category] {
    try [category("food"), category("salary", type: .income)].reduce(into: [:]) { $0[$1.id] = $1 }
}

@Suite struct TransactionCSVTests {
    @Test func writesTheHeaderAndDecimalAmount() throws {
        let row = try transaction("tx-1", 1299, date: "2026-03-02", details: "Lunch")
        let csv = TransactionCSV.make([row], categories: try lookup())
        #expect(csv == header + "tx-1,2026-03-02,EXPENSE,12.99,USD,Food,Lunch\n")
    }

    @Test func escapesCommasQuotesAndNewlines() throws {
        let row = try transaction(
            "id", 1000, "JPY", type: .income, category: "salary", date: "2026-03-02", details: "Bonus, \"Q1\"\npaid"
        )
        let csv = TransactionCSV.make([row], categories: try lookup())
        #expect(csv == header + "id,2026-03-02,INCOME,1000,JPY,Salary,\"Bonus, \"\"Q1\"\"\npaid\"\n")
    }

    @Test(arguments: [("a\rb", "\"a\rb\""), ("a\r\nb", "\"a\r\nb\""), ("\"\u{301}", "\"\"\"\u{301}\"")])
    func quotesByScalar(details: String, expected: String) throws {
        let row = try transaction("x", details: details)
        let csv = TransactionCSV.make([row], categories: [:])
        let line = "x,2026-03-01,EXPENSE,1.00,USD,,\(expected)\n"
        #expect(csv.unicodeScalars.elementsEqual((header + line).unicodeScalars))
    }

    @Test func formulaTextIsWrittenAsTyped() throws {
        let row = try transaction("x", details: "=1+1")
        #expect(TransactionCSV.make([row], categories: [:]).hasSuffix(",=1+1\n"))
    }

    @Test(arguments: [("PKR", "1234.50"), ("KWD", "123.450"), ("JPY", "123450")])
    func decimalsFollowTheCurrency(code: String, amount: String) throws {
        let row = try transaction("x", 123_450, code)
        #expect(TransactionCSV.make([row], categories: [:]).contains(",\(amount),\(code),"))
    }

    @Test func anEmptyExportIsOnlyTheHeader() {
        #expect(TransactionCSV.make([], categories: [:]) == header)
    }

    @Test func keepsTheSuppliedRowOrder() throws {
        let rows = try [transaction("b"), transaction("a", category: "missing")]
        let lines = TransactionCSV.make(rows, categories: try lookup()).split(separator: "\n")
        #expect(lines.dropFirst().map { $0.prefix(1) } == ["b", "a"])
        #expect(lines[2].contains(",,"))
    }

    @Test func fileNameUsesTheExportDate() throws {
        let date = try LedgerDate(iso8601: "2026-12-15")
        #expect(TransactionCSV.fileName(for: date) == "pocketledger_transactions_2026-12-15.csv")
    }
}
