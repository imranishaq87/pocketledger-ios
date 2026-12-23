# Android reference audit

Reference: `github.com/imranishaq87/pocketledger-android` at `251f352` (3 commits). All source, tests, Room schemas, migrations, manifest, Gradle files, README, screenshots, and the five reports deleted in `251f352` (read from `fc3ccb8`) were reviewed. The app was not built or run. Findings marked **inferred** come from reading code, not from observing the app.

**iOS column:** `R` = replicate. `D` = deviate, with the reason. IDs are stable; the plan and tests refer to them.

File names are unique, so rows cite `File:line`. Locations:

| Files | Folder |
| --- | --- |
| `Money`, `MoneyText`, `Transaction`, `Category`, `Budget`, `MonthSummary`, `TransactionCsv`, `Ids` | `domain/src/main/kotlin/com/example/pocketledger/domain/model/` |
| `LedgerUseCases`, `BudgetUseCases`; `LedgerException` | `domain/.../usecase/`; `domain/.../error/` |
| `*Dao`, `*Entity`, `BuiltInCategories`, `Mappers`, `Migration*`, `PocketLedgerDatabase`; `Room*Repository` | `data/src/main/kotlin/com/example/pocketledger/data/local/`; `data/.../repository/` |
| `*Screen`, `*ViewModel`, `ThemeStore`; `LedgerUi`; `PocketLedgerNavHost`; `LedgerModule` | `app/src/main/kotlin/com/example/pocketledger/feature/*/`; `ui/`; `navigation/`; `di/` |
| `PocketLedgerTheme` | `core/designsystem/src/main/kotlin/.../theme/` |

## 1. App shell and navigation

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| APP-01 | Fully offline. No permissions, network, accounts, analytics or ads. | `AndroidManifest.xml:1-22` | R |
| APP-02 | `allowBackup="true"`, so the OS may copy the database to the user's cloud backup. | `AndroidManifest.xml:6` | R: leave the store in the normal device backup. Do not claim that data can never leave the device. |
| APP-03 | Launcher icon is the platform placeholder. | `AndroidManifest.xml:8` | D: iOS needs its own icon. |
| APP-04 | Name `PocketLedger`, version `0.1.0`, build `1`, id `com.example.pocketledger`. | `app/build.gradle.kts:13-17` | R name and version. D id: placeholder domain. |
| APP-05 | All copy is hard-coded English. | all screens | R English only, but through a String Catalog. |
| NAV-01 | Five tabs in order: Home, Activity, Budgets, Categories, Settings. Starts on Home. | `PocketLedgerNavHost:35-45` | R |
| NAV-02 | Tapping any tab pops the editor and silently discards its input. | `PocketLedgerNavHost:94-102` | D: the editor is a sheet; unsaved changes need confirmation. |
| NAV-03 | The editor is a pushed screen. An empty id means create. | `PocketLedgerNavHost:68-85`, `PocketLedgerRoute:15` | D: modal sheet, the iOS convention for create/edit. |
| NAV-04 | The back stack, including an open editor, is saveable across process death. Editor field values are not. | `PocketLedgerNavHost:45`, `TransactionEditorViewModel:56-64` | D: restore the selected tab only; reopening a blank editor helps nobody. |
| NAV-05 | The editor closes itself after a successful save or delete. | `TransactionEditorScreen:60-62` | R |

## 2. Home

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| HOME-01 | Month pager, previous/next, no lower or upper bound. Opens on the current month. | `DashboardViewModel:46,84-89`, `DashboardScreen:68-74` | R, bounded to years 1–9999. |
| HOME-02 | One card per currency present in the month, sorted by code: Balance, Income, Expenses. | `MonthSummary:36-43`, `DashboardScreen:90-97` | R |
| HOME-03 | Balance = income − expenses in that currency; a negative balance uses the expense colour. | `MonthSummary:10`, `LedgerUi:193-201` | R |
| HOME-04 | "Spending": expense total per (category, currency), sorted by **category id**, then currency. | `MonthSummary:44-50` | D: sort by currency, amount descending, name, id. Id order is meaningless to a user and random for custom categories. |
| HOME-05 | Spending bar = amount ÷ largest category spend **in the same currency**. | `DashboardScreen:101-111` | R. Floating point is for drawing only. |
| HOME-06 | "Recent": five newest rows **of the selected month**, in TXN order (ACT-08), grouped under day labels. | `MonthSummary:34,51`, `DashboardScreen:119-149` | R |
| HOME-07 | Tapping a recent row opens it in the editor. | `DashboardScreen:138-146` | R |
| HOME-08 | Empty month: "No activity in {month}" / "Income and expenses for this month will appear here, each currency kept separate." plus "Nothing recorded this month yet." under Recent. | `DashboardScreen:82-89,119-127` | R the first message. Drop the redundant second. |
| HOME-09 | The Spending section is hidden when there are no expenses. | `DashboardScreen:98` | R |
| HOME-10 | "Add transaction" is always reachable once loaded. | `DashboardScreen:151-158` | R as a toolbar button and an empty-state action. |
| HOME-11 | Spinner while loading. Failure shows the raw message or "Could not load this month". | `DashboardViewModel:61-71`, `DashboardScreen:75-81` | D: friendly message and Retry. Android's `catch` ends the flow, so the screen cannot recover while it stays open. |
| HOME-12 | Selected month survives process death (`dashboard_month`). An invalid stored value falls back to the current month. | `DashboardViewModel:91-103` | R |
| HOME-13 | The card is read as "Balance X. Income Y. Expenses Z." | `LedgerUi:189` | R |
| HOME-14 | Unknown category falls back to name "Category", icon `circle`, colour `gray`. | `DashboardScreen:106-113,139-144` | R |

## 3. Transactions: rules and editor

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| TXN-01 | Type is Expense or Income; a new transaction starts as Expense. | `TransactionEditorViewModel:69`, `TransactionEditorScreen:121-132` | R |
| TXN-02 | Amount is free text with a decimal keyboard; rules in MON-04 to MON-08. | `TransactionEditorScreen:138-146` | R |
| TXN-03 | Currency is a free-text field, uppercased while typing, default `USD`. There is no list and no preference. | `TransactionEditorViewModel:71,126`, `TransactionEditorScreen:147-153` | R default. D input: searchable currency list, so an invalid code cannot be entered. |
| TXN-04 | Only categories of the current type are offered. The first in list order (CAT-01) is preselected, so a new expense starts as **Bills**. | `TransactionEditorViewModel:40,86-91` | R |
| TXN-05 | Changing type selects the first category of the new type; switching back does not restore the earlier choice. | `TransactionEditorViewModel:118-124` | R |
| TXN-06 | Description is optional, trimmed on save, may contain newlines, at most 280 UTF-16 units. Error: "Description must be at most 280 trimmed characters". | `Transaction:22-24,46`, `LedgerUseCases:35,62` | R limit (UTF-16). Friendlier copy. |
| TXN-07 | Date defaults to today (but see DAT-03). Past and future dates are allowed without limit. | `TransactionEditorViewModel:74` | R |
| TXN-08 | Saving without a category: "Choose a category". With none available: "No {expense\|income} categories yet. Create one first." | `TransactionEditorViewModel:139-142`, `TransactionEditorScreen:156-161` | R |
| TXN-09 | Amount must be > 0: "Transaction amount must be a positive number of minor units". | `Transaction:19-21` | R rule. D copy: "Enter an amount greater than zero." |
| TXN-10 | Category must exist and match the transaction type. Checked in the use case and again inside the write transaction. | `Transaction:36-43`, `LedgerUseCases:27-40`, `RoomTransactionRepository:27-50` | R |
| TXN-11 | Create: lowercase UUID id; `createdAt == updatedAt == now`, truncated to milliseconds. | `LedgerUseCases:26-43`, `UuidIdGenerator:7` | R (Swift's `uuidString` is uppercase, so lowercase it). |
| TXN-12 | Update keeps id and `createdAt`; `updatedAt = max(now, createdAt)`. | `LedgerUseCases:51-70` | R |
| TXN-13 | Delete is offered only when editing and asks: "Delete transaction?" / "This removes the transaction from this device." / Delete, Cancel. | `TransactionEditorScreen:70-83,98-102` | R |
| TXN-14 | Updating or deleting a missing row fails with "Transaction {id} was not found". | `RoomTransactionRepository:44-57` | R rule, without the id in the copy. |
| TXN-15 | Titles "Add transaction" / "Edit transaction". Save exists in the toolbar and as "Save transaction". | `TransactionEditorScreen:89,97,186-191` | R titles. D: one Save in the navigation bar. |
| TXN-16 | Editing an id that no longer exists shows "Transaction was not found" above a still-active default form. | `TransactionEditorViewModel:96-98` | D: unavailable state with no form. |
| TXN-17 | Errors are inline and clear on the next edit of any field. | `TransactionEditorViewModel:118-129` | R |
| TXN-18 | **No in-flight guard.** Two quick taps on Save launch two creates and store two transactions. | `TransactionEditorViewModel:136-175` | D: Save is disabled while saving. |
| TXN-19 | **Editor state is reused between openings (inferred).** `koinViewModel` is given no key, and `NavDisplay` no ViewModel-store decorator, so the instance belongs to the Activity. After one successful save, `saved` stays true and the next opening closes at once; opening row B after row A can show A. | `TransactionEditorScreen:58-62`, `PocketLedgerNavHost:69-90` | D: a new view model per presentation. |
| TXN-20 | Edit prefills the plain amount without grouping or code, e.g. `12.50`. | `TransactionEditorViewModel:104,191-194` | R, using the locale's decimal separator (MON-05 accepts both). |
| TXN-21 | Back discards edits without asking. | `TransactionEditorScreen:91-95` | D: confirm when there are changes. |
| TXN-22 | A database error while loading the editor is not caught and would crash. | `TransactionEditorViewModel:83-113` | D: failed state with Retry. |
| TXN-23 | Timestamps with sub-millisecond precision, or `updatedAt < createdAt`, are rejected. | `Transaction:25-33` | R; precision is enforced by the type. |

## 4. Activity: list, search, filters

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| ACT-01 | Screen and tab are titled "Activity". Live search, prompt "Search description or category". | `TransactionsScreen:110,156-163` | R with the native search field. |
| ACT-02 | Query is trimmed and matched as a substring of description **or** category name, ignoring case. Diacritics matter. | `MonthSummary:64,71-78` | R, and also ignore diacritics (native expectation; matches a superset). |
| ACT-03 | Type filter: All, Income, Expense. | `TransactionsScreen:164-168` | R |
| ACT-04 | "More filters" reveals category and dates, and stays open while any of them is set. Single category; tapping it again clears it. Categories of both types are offered. | `TransactionsScreen:169-186` | R semantics, in a native filter sheet or menu with an active indicator. |
| ACT-05 | From and To dates are inclusive; each has its own clear action ("Clear From", "Clear To"). | `MonthSummary:69-70`, `TransactionsScreen:187-188`, `LedgerUi:406-408` | R |
| ACT-06 | From later than To is accepted and silently matches nothing. | `TransactionsViewModel:101-112` | D: limit each picker by the other. The filter function still returns nothing for a reversed range. |
| ACT-07 | All filters combine with AND. | `MonthSummary:65-80` | R |
| ACT-08 | Order: date descending, then `createdAt` descending. Ties are unspecified in SQL. | `MonthSummary:94-96`, `TransactionDao:24-27` | R, with id ascending as a final tie-break. |
| ACT-09 | Rows are grouped by day under the DAT-04 label. | `TransactionsScreen:201-222` | R |
| ACT-10 | Row: title = description, or category name if blank; subtitle = "{category} · {d MMM}", or just the date; expenses are prefixed `−` (U+2212). Read as "{title}, {amount}". | `LedgerUi:292-329` | R |
| ACT-11 | Tap opens the editor. Add button. | `TransactionsScreen:135-142,218` | R |
| ACT-12 | "No matching transactions" / "Add a transaction or clear the search and filters." is shown even when the ledger is empty. | `TransactionsScreen:193-200` | D: separate "no transactions yet" from "no matches", the latter with Clear Filters. |
| ACT-13 | Text, type, category, from, to survive process death. Unparseable values are ignored. | `TransactionsViewModel:129-155` | R |
| ACT-14 | If the filtered category is deleted, the filter keeps matching nothing and no chip shows it. | `TransactionsViewModel:72-91` | D: drop the category filter when the category is gone. |
| ACT-15 | Loading spinner, but no error path: a read failure is uncaught. `error` is always null. | `TransactionsViewModel:73-92` | D: failed state with Retry. |
| ACT-16 | Export notices are a banner that stays until replaced. | `TransactionsScreen:190` | D: dismissible, announced to VoiceOver. |

## 5. Categories

Built-ins (`BuiltInCategories:7-14`), all `builtIn = true`:

| Id | Name | Type | Icon | Colour |
| --- | --- | --- | --- | --- |
| `cat_expense_food` | Food | EXPENSE | `utensils` | `amber` |
| `cat_expense_transport` | Transport | EXPENSE | `car` | `blue` |
| `cat_expense_bills` | Bills | EXPENSE | `receipt` | `slate` |
| `cat_expense_other` | Other | EXPENSE | `circle` | `gray` |
| `cat_income_salary` | Salary | INCOME | `briefcase` | `green` |
| `cat_income_other` | Other income | INCOME | `wallet` | `teal` |

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| CAT-01 | Sections Expense then Income; `ORDER BY type, name` with binary (case-sensitive) collation. | `CategoryDao:24`, `CategoriesScreen:119-132` | R grouping. D: case-insensitive localized name order, then id. |
| CAT-02 | Row shows badge, name and "{Expense\|Income} · {Built-in\|Custom}". Tap edits. | `CategoriesScreen:216-244` | R |
| CAT-03 | The six built-ins above, with exact ids. | `BuiltInCategories:7-14` | R |
| CAT-04 | New category defaults: Expense, icon `tag`, colour `green`, empty name, not built-in. | `CategoriesScreen:70`, `LedgerUseCases:85-96` | R |
| CAT-05 | Name is trimmed on save, 1–40 UTF-16 units. Error: "Category name must be 1 to 40 trimmed characters". | `Category:16-18,28` | R rule, friendlier copy. |
| CAT-06 | Icon and colour keys must match `^[a-z0-9_]{1,32}$`. | `Category:19-29` | R |
| CAT-07 | Icons offered: utensils, car, receipt, circle, briefcase, wallet, tag, gift. Colours: amber, blue, slate, gray, green, teal, red, purple. | `CategoriesScreen:56-57` | R |
| CAT-08 | Built-ins: name, icon and colour are editable; type is not ("Built-in categories keep their original type"); deletion is refused ("Built-in categories cannot be deleted"). | `Category:33-52`, `CategoriesScreen:146-153,190` | R |
| CAT-09 | A custom category's type can change only while no transaction uses it. | `Category:53-55`, `RoomCategoryRepository:25-38` | R |
| CAT-10 | **Type change ignores budgets.** A custom expense category with a budget and no transactions can become income, leaving a budget on an income category, displayed as "Category". | `RoomCategoryRepository:30-31`, `BudgetsViewModel:69` | D: budgets also block a type change. |
| CAT-11 | Delete asks: "Delete category?" / "Unused custom categories can be deleted. A category that still has transactions is kept." | `CategoriesScreen:198-211` | R; also mention budgets. |
| CAT-12 | Deletion is blocked while transactions exist. | `Category:37-39` | R |
| CAT-13 | **Wrong reason for budgets.** Only the foreign key blocks deletion when a budget exists; the message says "still used by transactions". | `RoomCategoryRepository:45-53` | D: check budgets explicitly and say so. |
| CAT-14 | Duplicate names are allowed. | no check exists | R |
| CAT-15 | The dialog closes before the save finishes. On failure the input is lost and the error appears above the list. | `CategoriesScreen:73-80` | D: stay open until success, error inline. |
| CAT-16 | Empty text "No categories yet" / "Built-in categories appear after the ledger is created." | `CategoriesScreen:116-118` | D: unreachable, since built-ins cannot be deleted. Treat as a failed state. |
| CAT-17 | Renames and icon or colour edits appear everywhere immediately, including in CSV. | names are joined at read time | R |

## 6. Budgets

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| BUD-01 | At most one budget per category per month, **regardless of currency**. Error: "This category already has a budget for {yyyy-MM}". | `BudgetEntity:20`, `RoomBudgetRepository:57-59` | R, with a formatted month. |
| BUD-02 | Expense categories only: "Budgets apply to expense categories only". | `BudgetUseCases:59-67` | R |
| BUD-03 | Amount ≥ 0; zero is allowed. "Budget amount cannot be negative". | `Budget:22-24` | R |
| BUD-04 | Own month pager, independent of Home. Survives process death (`budget_month`). | `BudgetsViewModel:56,80-92` | R |
| BUD-05 | Spent = expenses with the same category, month **and currency**. | `Budget:51-60` | R |
| BUD-06 | Remaining = amount − spent; may be negative. | `Budget:61` | R |
| BUD-07 | Percent = `spent × 100 ÷ amount`, truncated. Zero budget: 0 if nothing is spent, otherwise none. | `Budget:62-72` | R |
| BUD-08 | Over budget only when spent **>** amount; exactly 100% is not over. | `Budget:78` | R |
| BUD-09 | If `spent × 100` overflows, percent is null and the bar says "Over budget" even when it is not. | `Budget:65-70`, `LedgerUi:427,442` | D: 128-bit intermediate, so percent is absent only for a zero budget. |
| BUD-10 | Percent is narrowed with `toInt()` and wraps above 2,147,483,647%, giving nonsense such as a negative percent. | `Budget:70` | D: 64-bit, clamped. |
| BUD-11 | Card: "{spent} of {amount}", "{n}% used" or "Over budget", then "Left {x}" or "Over by {x}". Tap or Edit opens it. | `BudgetsScreen:129-172` | R |
| BUD-12 | Bar is clamped to 0–100%, full when there is no percent, expense colour when over. | `LedgerUi:426-440` | R; state is also given as text. |
| BUD-13 | Ordered by category id. | `BudgetDao:24` | D: category name, then id. |
| BUD-14 | Caption "Spending counts expense transactions in the budget currency only." | `BudgetsScreen:119-125` | R |
| BUD-15 | Empty: "No budgets for {month}" / "Add a monthly budget for an expense category." | `BudgetsScreen:126-128` | R |
| BUD-16 | Form: category, amount, currency. Defaults: first expense category, empty amount, `USD`. Category and currency can be edited; the month is the one on screen. | `BudgetsScreen:180-219`, `BudgetsViewModel:94-104` | R |
| BUD-17 | Delete asks: "Delete budget?" / "The category and its transactions stay. Only this month's budget is removed." | `BudgetsScreen:193-206` | R |
| BUD-18 | Save with no category does nothing and says nothing. | `BudgetsScreen:223` | D: "Choose a category". |
| BUD-19 | The dialog closes before the save finishes; input is lost on failure. | `BudgetsScreen:69-77` | D: as CAT-15. |
| BUD-20 | Missing budget: "Budget {id} was not found". Missing category: "Category {id} was not found". | `RoomBudgetRepository:26-55`, `BudgetUseCases:38-39` | R rule, no ids in copy. |
| BUD-21 | An error message stays through month changes until the next successful write. Read failures are uncaught. | `BudgetsViewModel:57,94-120` | D: errors belong to the form; reads have a failed state. |
| BUD-22 | Budgets are per month only; nothing is copied or rolled over. | no such code | R |

## 7. Money and currency

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| MON-01 | Amount = signed 64-bit minor units + currency code. No floating-point arithmetic. | `Money:12-16` | R |
| MON-02 | Add and subtract need equal currencies ("Cannot combine USD with EUR") and are overflow-checked ("Money arithmetic overflowed"). | `Money:17-40` | R |
| MON-03 | Negating the minimum value fails instead of wrapping. | `Money:21-28` | R |
| MON-04 | Parsing order: trim; empty or leading `+`/`-` → "Enter a positive amount"; more than one separator → "Enter one decimal separator"; non-digit → "Amount can contain only digits and a decimal separator"; too many decimals → "Use at most {n} decimal places for {code}"; too large → "Amount is too large". | `MoneyText:28-61` | R order and rules. |
| MON-05 | Both `.` and `,` are **decimal** separators; grouping is unsupported. `1,234` fails for USD but means 1.234 for KWD. `.5`, `12.` and `.` (zero) parse. | `MoneyText:34-39` | R; also accept `٫` (U+066B), which the iOS decimal pad produces in Arabic locales. |
| MON-06 | No rounding anywhere. Excess decimals are rejected, even trailing zeros (`1.000` USD). | `MoneyText:43-47` | R |
| MON-07 | Any Unicode decimal digit is accepted (`Char.isDigit`). | `MoneyText:40` | R |
| MON-08 | Overflow is detected in the multiply, the add and the integer parse. | `MoneyText:48-60` | R |
| MON-09 | Display is `{-}{whole}.{fraction} {CODE}`: always a dot, no grouping, e.g. `12.50 USD`. | `MoneyText:9-26` | D for display only: locale-aware separators, ISO code kept. The plain form remains for CSV. |
| MON-10 | Rows use `−` (U+2212); balances use `-`. | `LedgerUi:301`, `MoneyText:25` | D: one locale-provided minus sign. |
| MON-11 | **Aggregates bypass the typed error.** `summarizeMonth` and `budgetProgress` call `Math.addExact` directly, so overflow throws `ArithmeticException`: Home shows "long overflow"; Budgets crashes. | `MonthSummary:90`, `Budget:59` | D: always the typed overflow error and a failed state. |
| CUR-01 | Codes are trimmed and uppercased before use. | `Money:44` | R |
| CUR-02 | **Validation differs between tests and device.** The JVM uses the JDK's ISO table. Android's `Currency.getInstance` only checks for three ASCII letters (`android-34` platform source, `java/util/Currency.java:270-321`, `android/icu/util/Currency.java:284-306`), so `ABC` is accepted. | `Money:45-49` | D: closed ISO 4217 table in the domain. |
| CUR-03 | **Decimal places differ too.** On a device they come from ICU, not ISO. JDK gives PKR, IDR, HUF, LBP 2; the ICU data in Foundation on this Mac gives 0. A PKR amount with paisa is therefore probably rejected on Android devices while JVM tests accept it (**inferred** from the platform source; not run on a device). | `MoneyText:63-71` | D: exponents from the embedded ISO table (ADR 0004). |
| CUR-04 | A negative digit count (pseudo-currencies) is treated as 0. | `MoneyText:70` | D: such codes are not accepted. |
| CUR-05 | Currencies are never converted or combined, in totals, spending bars or budgets. | `MonthSummary:37-50`, `Budget:57` | R |

## 8. Dates

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| DAT-01 | A transaction date is a calendar date with no time or zone, stored as `yyyy-MM-dd`. It never shifts when the zone changes. | `Transaction:14`, `Mappers:46,60` | R |
| DAT-02 | A month is its first to last day inclusive, ISO (Gregorian) calendar, leap years included. | `MonthSummary:98-103` | R |
| DAT-03 | **"Today" is computed in UTC** for the default transaction date, default months and the CSV file name, but in the device zone for labels. In UTC+5 between 00:00 and 05:00 a new transaction is dated yesterday; in the Americas in the evening, tomorrow. `docs/screenshots/home.png`, taken at 00:38, shows "Yesterday" beside "15 Dec". | `LedgerModule:32`; uses at `TransactionEditorViewModel:74`, `DashboardViewModel:46`, `BudgetsViewModel:56`, `TransactionsViewModel:119`; labels at `DashboardScreen:129`, `TransactionsScreen:201` | D: device time zone everywhere. |
| DAT-04 | Labels: Today, Yesterday, else `EEEE, d MMM`; rows `d MMM`; month `MMMM yyyy`; names in the device language. No year, so old rows are ambiguous. | `LedgerUi:96-108` | D: locale order; add the year when it is not the current year. |
| DAT-05 | "Today" is evaluated when the list is composed; nothing refreshes it at midnight. | `DashboardScreen:129` | D: refresh on day change and on return to foreground. |
| DAT-06 | Pickers convert through UTC epoch days, without off-by-one errors. | `LedgerUi:411-418` | R outcome: convert through the device zone at noon. |

## 9. CSV export

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| CSV-01 | Menu: "Export all" and "Export current view" (the filtered list). System picker, `text/csv`. | `TransactionsScreen:65,113-131` | R with `fileExporter`. |
| CSV-02 | Header: `Transaction ID,Date,Type,Amount,Currency,Category,Description` | `TransactionCsv:11-19` | R exactly |
| CSV-03 | Row: id, `yyyy-MM-dd`, `INCOME`/`EXPENSE`, amount, code, category name, description. | `TransactionCsv:20-29` | R exactly |
| CSV-04 | Amount is unsigned with a dot and the currency's decimals, no grouping or code: `12.99`, `1000` (JPY). | `TransactionCsv:43-47` | R; decimals follow the ISO table. |
| CSV-05 | A field is quoted only if it contains `,` `"` LF or CR; quotes are doubled. | `TransactionCsv:37-41` | R exactly |
| CSV-06 | LF line endings, one trailing LF, UTF-8 without BOM. | `TransactionCsv:20,32-34`, `TransactionsScreen:88` | R exactly |
| CSV-07 | File name `pocketledger_transactions_{yyyy-MM-dd}.csv`, export date. | `TransactionCsv:5` | R, local date (DAT-03). |
| CSV-08 | Both exports use ACT-08 order. | `TransactionDao:24-27`, `TransactionsViewModel:117` | R |
| CSV-09 | An empty export is the header line only and still succeeds. | `TransactionCsv:31` | R |
| CSV-10 | A missing category gives an empty field. | `TransactionCsv:27` | R |
| CSV-11 | **No formula neutralisation.** Cells starting with `=`, `+`, `-`, `@` are written as they are, and a spreadsheet may evaluate them. | `TransactionCsv:37-41` | R by default: the user types all the data, and prefixing would corrupt it. Product owner question Q3. |
| CSV-12 | Cancelling shows "Export cancelled". | `TransactionsScreen:69` | D: silent; the user knows they cancelled. |
| CSV-13 | Success: "Exported {n} transactions" (also for 1). Failure: "Could not open the export file" / "Could not write the export file"; a partial file may remain. | `TransactionsScreen:84-93` | R, with correct plurals. The system writes the file. |
| CSV-14 | The CSV is built when the menu item is tapped and held in memory only. If the process dies while the picker is open, the chosen file stays empty with no message. | `TransactionsScreen:66-68`, `TransactionsViewModel:116-127` | R snapshot at tap. The defect does not apply: `fileExporter` receives the document up front. |

## 10. Persistence

Room, `pocketledger.db`, version 3 (`3.json`, identity hash `63836299fbe25617b3fea42ed9ba53f8`). All columns NOT NULL.

| Table | Columns | Constraints |
| --- | --- | --- |
| `categories` | id, name, type, iconKey, colorKey TEXT; builtIn INTEGER | PK id |
| `transactions` | id, currencyCode, type, categoryId, description, transactionDate TEXT; minorUnits, createdAtEpochMillis, updatedAtEpochMillis INTEGER | PK id; FK categoryId RESTRICT; indexes on categoryId and transactionDate |
| `budgets` | id, categoryId, yearMonth, currencyCode TEXT; minorUnits INTEGER | PK id; FK categoryId RESTRICT; unique (categoryId, yearMonth) |

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| DB-01 | Schema above. | `3.json`, `PocketLedgerDatabase:8-12` | R logically |
| DB-02 | 1→2 drops an unreleased probe table, creates two tables and seeds built-ins. 2→3 adds budgets and keeps all rows. No destructive fallback. | `Migration1To2:10-27`, `Migration2To3:6-15` | D: iOS starts at its own version 1 with all three entities. The policy (explicit, tested, never destructive) is R. |
| DB-03 | A referenced category cannot be deleted at database level. | `TransactionEntity:10-18`, `BudgetEntity:10-18` | R outcome, enforced in the store (ADR 0007). |
| DB-04 | Check-then-write runs in one database transaction. | `Room*Repository`, `withTransaction` | R |
| DB-05 | Built-ins are seeded once, at creation or migration. | `BuiltInCategories:16-41` | R, idempotent on open; user edits are never overwritten. |
| DB-06 | SQLite errors become `PersistenceException`; domain errors pass through. | `RoomTransactionRepository:80-90` | R |
| DB-07 | A stored row that fails validation fails the whole read. | `Mappers:26-79` | R: skipping it would make totals silently wrong. Shown as a failed state. |
| DB-08 | Screens update automatically after any write. | DAO `Flow` queries | R |
| DB-09 | Inserting an existing id fails (`ABORT`). | `TransactionDao:12` and the other DAOs | R |
| DB-10 | No handling if the database cannot be opened. | `PocketLedgerDatabase:23-27` | D: recovery screen with Retry. Never delete the store. |

## 11. Settings and appearance

| ID | Behaviour | Source | iOS |
| --- | --- | --- | --- |
| SET-01 | Theme System, Light or Dark; default System; persisted (`theme_mode`); unknown value → System; applies immediately. Title "Appearance" / "Choose how PocketLedger looks on this device." | `ThemeStore:10-28`, `SettingsScreen:77-111` | R |
| SET-02 | About card: "Transactions, categories, and budgets stay on this device. Amounts keep the currency you enter, and totals are never mixed." | `SettingsScreen:63-76` | R |
| SET-03 | "Version 0.1.0" is a literal. | `SettingsScreen:70` | D: read from the bundle. |
| SET-04 | The stored theme loads asynchronously, so a cold start can flash the system theme. | `MainActivity:22` | D: read synchronously before the first frame. |
| THM-01 | Green and paper palette with separate light and dark schemes. Income = primary green, expense = error red. | `PocketLedgerTheme:23-97`, `LedgerUi:90-94` | R brand and semantic colours; system backgrounds and materials. |
| THM-02 | Eight category colours, identical in light and dark. In dark mode, computed icon contrast on the badge is 2.1–2.7:1 for all but amber; amber is 2.6:1 in light. | `LedgerUi:66-76` | D: light and dark variants, at least 3:1. |
| THM-03 | Icon keys map to Material symbols; unknown → generic category icon; unknown colour → green. | `LedgerUi:75,78-88` | R with SF Symbols. |
| THM-04 | Rotation is supported; content width is capped (840/640/560 dp). | `DashboardScreen:62` and others | R: iPhone portrait and landscape with readable width. |
| ERR-01 | Domain messages are shown raw, including UUIDs and enum names ("Category 7f3c… is still used by transactions"). | `LedgerException:12-62` | D: typed errors, mapped to copy in Presentation. |
| ERR-02 | Every destructive action is confirmed. | TXN-13, CAT-11, BUD-17 | R |

## 12. What the Android tests assert

| Suite (tests) | Asserts |
| --- | --- |
| `MoneyTest` (6) | MON-01 to MON-03, CUR-01; `US` is rejected |
| `TransactionRulesTest` (5) | TXN-09, TXN-10, CAT-09, CAT-12 |
| `FinanceRulesTest` (6) | HOME-02, HOME-03, HOME-06, ACT-02, ACT-05, ACT-07; parse `12.99` USD and `1000` JPY; BUD-05 to BUD-08; CAT-08 |
| `TransactionCsvTest` (5) | CSV-02 to CSV-07, CSV-09, CSV-10, with exact strings |
| `LedgerUseCaseTest` (4) | TXN-06 trim, TXN-10 to TXN-12, TXN-14 |
| `MapperTest` (3) | round trips; DB-07 |
| `DashboardViewModelTest` (3) | HOME-01, HOME-02, HOME-12 |
| `TransactionsViewModelTest` (1) | CSV-01, CSV-07, ACT-13 |
| `TransactionEditorViewModelTest` (1) | TXN-08, MON-04 (decimals) |
| `AppModuleTest` (1) | a leftover class only |
| Device: `LedgerRepositoryTest` (4), `ProbeMigrationTest` (1), `BudgetMigrationTest` (1) | DB-02 to DB-04, ACT-08, CAT-08, CAT-12, TXN-10, BUD-01, BUD-20 |

Not covered: any UI, a successful editor save, budgets and categories view models, theme, real file export, time zones other than UTC, and overflow in aggregates. The Phase 5 report states that the CSV picker was never completed on a device and the release build was never launched.

## 13. README and reports versus code

| Claim | Code |
| --- | --- |
| README, CSV export: "On the Transactions screen" | The screen is titled "Activity" (`TransactionsScreen:110`). |
| README, Money: ISO code "from `java.util.Currency`" | On devices any three letters pass (CUR-02). |
| README, Features: only transactions block category deletion | Budgets block it too, with the wrong message (CAT-13). |
| README, Money: only a zero budget with spending has no percent | Overflow also removes it (BUD-09). |
| README, intro and Settings: data stays on the device | Cloud backup is enabled (APP-02). |
| Phase 3 report: built-ins can be deleted when unused | Superseded; the code refuses (CAT-08). |
| Phase 1 and 2 reports: stored preferred currency and selected month in DataStore | Never built; theme is the only preference. |

## 14. Limitations and licences

No transfers, accounts, receipts, recurring items, currency conversion, CSV import, default-currency setting or budget rollover. None of these is in scope for iOS.

The repository has no licence or notice file. The only licence text is the Apache-2.0 header in the Gradle wrapper scripts. No Android code, font or icon asset is reused on iOS and there are no iOS dependencies, so no third-party notice is needed.
