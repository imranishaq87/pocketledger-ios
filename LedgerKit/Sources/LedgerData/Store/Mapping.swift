import LedgerDomain

// A stored row that fails validation fails the whole read: skipping it would make totals wrong.

extension CategoryRecord {
    convenience init(_ category: LedgerDomain.Category) {
        self.init(
            id: category.id.rawValue,
            name: category.name,
            typeCode: category.type.rawValue,
            iconKey: category.iconKey,
            colorKey: category.colorKey,
            isBuiltIn: category.isBuiltIn
        )
    }

    func apply(_ category: LedgerDomain.Category) {
        name = category.name
        typeCode = category.type.rawValue
        iconKey = category.iconKey
        colorKey = category.colorKey
        isBuiltIn = category.isBuiltIn
    }

    func domain() throws(LedgerError) -> LedgerDomain.Category {
        do {
            guard let type = TransactionType(rawValue: typeCode) else { throw LedgerError.invalidCategoryKey }
            return try LedgerDomain.Category(
                id: CategoryID(id),
                name: name,
                type: type,
                iconKey: iconKey,
                colorKey: colorKey,
                isBuiltIn: isBuiltIn
            )
        } catch {
            throw .corruptRecord(entity: "category", id: id)
        }
    }
}

extension TransactionRecord {
    convenience init(_ transaction: LedgerDomain.Transaction) {
        self.init(
            id: transaction.id.rawValue,
            minorUnits: transaction.amount.minorUnits,
            currencyCode: transaction.amount.currency.code,
            typeCode: transaction.type.rawValue,
            categoryID: transaction.categoryID.rawValue,
            details: transaction.details,
            dateKey: transaction.date.key,
            createdAtMillis: transaction.createdAt.millisecondsSince1970,
            updatedAtMillis: transaction.updatedAt.millisecondsSince1970
        )
    }

    func apply(_ transaction: LedgerDomain.Transaction) {
        minorUnits = transaction.amount.minorUnits
        currencyCode = transaction.amount.currency.code
        typeCode = transaction.type.rawValue
        categoryID = transaction.categoryID.rawValue
        details = transaction.details
        dateKey = transaction.date.key
        createdAtMillis = transaction.createdAt.millisecondsSince1970
        updatedAtMillis = transaction.updatedAt.millisecondsSince1970
    }

    func domain() throws(LedgerError) -> LedgerDomain.Transaction {
        do {
            guard let type = TransactionType(rawValue: typeCode) else { throw LedgerError.categoryTypeMismatch }
            return try LedgerDomain.Transaction(
                id: TransactionID(id),
                amount: Money(minorUnits: minorUnits, currency: Currency(code: currencyCode)),
                type: type,
                categoryID: CategoryID(categoryID),
                details: details,
                date: LedgerDate(key: dateKey),
                createdAt: Timestamp(millisecondsSince1970: createdAtMillis),
                updatedAt: Timestamp(millisecondsSince1970: updatedAtMillis)
            )
        } catch {
            throw .corruptRecord(entity: "transaction", id: id)
        }
    }
}

extension BudgetRecord {
    convenience init(_ budget: Budget) {
        self.init(
            id: budget.id.rawValue,
            categoryID: budget.categoryID.rawValue,
            monthKey: budget.month.key,
            currencyCode: budget.amount.currency.code,
            minorUnits: budget.amount.minorUnits
        )
    }

    func apply(_ budget: Budget) {
        categoryID = budget.categoryID.rawValue
        monthKey = budget.month.key
        currencyCode = budget.amount.currency.code
        minorUnits = budget.amount.minorUnits
    }

    func domain() throws(LedgerError) -> Budget {
        do {
            return try Budget(
                id: BudgetID(id),
                categoryID: CategoryID(categoryID),
                month: YearMonth(key: monthKey),
                amount: Money(minorUnits: minorUnits, currency: Currency(code: currencyCode))
            )
        } catch {
            throw .corruptRecord(entity: "budget", id: id)
        }
    }
}
