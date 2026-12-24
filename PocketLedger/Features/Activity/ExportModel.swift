import Foundation
import LedgerDomain
import Observation

nonisolated struct ExportNotice: Equatable {
    let message: String
    let isError: Bool
}

@Observable
final class ExportModel {
    var isPresented = false
    private(set) var document: CSVDocument?
    private(set) var fileName = ""
    private(set) var notice: ExportNotice?

    private var count = 0

    /// Takes a snapshot: later changes to the ledger do not alter the file being saved.
    func prepare(
        _ rows: [LedgerDomain.Transaction],
        categories: [CategoryID: LedgerDomain.Category],
        today: LedgerDate
    ) {
        document = CSVDocument(text: TransactionCSV.make(rows, categories: categories))
        fileName = TransactionCSV.fileName(for: today)
        count = rows.count
        notice = nil
        isPresented = true
    }

    func finish(_ result: Result<URL, any Error>) {
        switch result {
        case .success:
            notice = ExportNotice(message: String(localized: "Exported \(count) transactions"), isError: false)
        case .failure:
            notice = ExportNotice(message: String(localized: "Could not write the export file"), isError: true)
        }
        document = nil
    }

    /// Cancelling says nothing: the user knows they cancelled.
    func cancel() {
        document = nil
    }

    func dismissNotice() {
        notice = nil
    }
}
