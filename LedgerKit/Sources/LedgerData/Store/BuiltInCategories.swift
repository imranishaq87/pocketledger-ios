import LedgerDomain
import SwiftData

enum BuiltInCategories {
    private struct Seed {
        let id: String
        let name: String
        let type: TransactionType
        let icon: String
        let color: String
    }

    private static let seeds = [
        Seed(id: "cat_expense_food", name: "Food", type: .expense, icon: "utensils", color: "amber"),
        Seed(id: "cat_expense_transport", name: "Transport", type: .expense, icon: "car", color: "blue"),
        Seed(id: "cat_expense_bills", name: "Bills", type: .expense, icon: "receipt", color: "slate"),
        Seed(id: "cat_expense_other", name: "Other", type: .expense, icon: "circle", color: "gray"),
        Seed(id: "cat_income_salary", name: "Salary", type: .income, icon: "briefcase", color: "green"),
        Seed(id: "cat_income_other", name: "Other income", type: .income, icon: "wallet", color: "teal")
    ]

    static func all() throws(LedgerError) -> [LedgerDomain.Category] {
        var categories: [LedgerDomain.Category] = []
        for seed in seeds {
            categories.append(try LedgerDomain.Category(
                id: CategoryID(seed.id),
                name: seed.name,
                type: seed.type,
                iconKey: seed.icon,
                colorKey: seed.color,
                isBuiltIn: true
            ))
        }
        return categories
    }
}

extension LedgerStore {
    /// Adds whichever built-ins are missing. Existing rows, edited or not, are left alone.
    func seedBuiltInCategories() throws(LedgerError) {
        let missing = try read { context in
            let present = Set(try context.fetch(FetchDescriptor<CategoryRecord>()).map(\.id))
            return try BuiltInCategories.all().filter { !present.contains($0.id.rawValue) }
        }
        guard !missing.isEmpty else { return }
        try write { context in
            for category in missing {
                context.insert(CategoryRecord(category))
            }
        }
    }
}
