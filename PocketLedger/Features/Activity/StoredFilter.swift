import Foundation
import LedgerDomain

/// The activity filter as session state. Parts that no longer make sense are ignored one by one.
nonisolated struct StoredFilter: Codable {
    var text: String?
    var type: String?
    var category: String?
    var from: String?
    var through: String?

    init(_ filter: TransactionFilter) {
        text = filter.text
        type = filter.type?.rawValue
        category = filter.categoryID?.rawValue
        from = filter.from?.iso8601
        through = filter.through?.iso8601
    }

    var filter: TransactionFilter {
        TransactionFilter(
            text: text ?? "",
            type: type.flatMap(TransactionType.init),
            categoryID: category.flatMap { try? CategoryID($0) },
            from: from.flatMap { try? LedgerDate(iso8601: $0) },
            through: through.flatMap { try? LedgerDate(iso8601: $0) }
        )
    }

    static func encode(_ filter: TransactionFilter) -> String {
        let data = try? JSONEncoder().encode(StoredFilter(filter))
        return data.map { String(decoding: $0, as: UTF8.self) } ?? ""
    }

    static func decode(_ text: String) -> TransactionFilter? {
        try? JSONDecoder().decode(StoredFilter.self, from: Data(text.utf8)).filter
    }
}
