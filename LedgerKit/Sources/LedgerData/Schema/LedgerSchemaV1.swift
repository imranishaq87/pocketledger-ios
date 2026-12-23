import SwiftData

/// Version 1.0.0 of the store. Frozen once 0.1.0 ships; later changes add a new version.
///
/// No `#Unique` and no relationships: SwiftData resolves both silently instead of failing,
/// so the store enforces uniqueness and references itself.
enum LedgerSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [CategoryRecord.self, TransactionRecord.self, BudgetRecord.self]
    }

    @Model
    final class CategoryRecord {
        #Index<CategoryRecord>([\.id])

        var id: String
        var name: String
        var typeCode: String
        var iconKey: String
        var colorKey: String
        var isBuiltIn: Bool

        init(id: String, name: String, typeCode: String, iconKey: String, colorKey: String, isBuiltIn: Bool) {
            self.id = id
            self.name = name
            self.typeCode = typeCode
            self.iconKey = iconKey
            self.colorKey = colorKey
            self.isBuiltIn = isBuiltIn
        }
    }

    @Model
    final class TransactionRecord {
        #Index<TransactionRecord>([\.id], [\.dateKey], [\.categoryID])

        var id: String
        var minorUnits: Int64
        var currencyCode: String
        var typeCode: String
        var categoryID: String
        var details: String
        var dateKey: Int
        var createdAtMillis: Int64
        var updatedAtMillis: Int64

        init(
            id: String,
            minorUnits: Int64,
            currencyCode: String,
            typeCode: String,
            categoryID: String,
            details: String,
            dateKey: Int,
            createdAtMillis: Int64,
            updatedAtMillis: Int64
        ) {
            self.id = id
            self.minorUnits = minorUnits
            self.currencyCode = currencyCode
            self.typeCode = typeCode
            self.categoryID = categoryID
            self.details = details
            self.dateKey = dateKey
            self.createdAtMillis = createdAtMillis
            self.updatedAtMillis = updatedAtMillis
        }
    }

    @Model
    final class BudgetRecord {
        #Index<BudgetRecord>([\.id], [\.monthKey], [\.categoryID])

        var id: String
        var categoryID: String
        var monthKey: Int
        var currencyCode: String
        var minorUnits: Int64

        init(id: String, categoryID: String, monthKey: Int, currencyCode: String, minorUnits: Int64) {
            self.id = id
            self.categoryID = categoryID
            self.monthKey = monthKey
            self.currencyCode = currencyCode
            self.minorUnits = minorUnits
        }
    }
}

typealias CategoryRecord = LedgerSchemaV1.CategoryRecord
typealias TransactionRecord = LedgerSchemaV1.TransactionRecord
typealias BudgetRecord = LedgerSchemaV1.BudgetRecord
