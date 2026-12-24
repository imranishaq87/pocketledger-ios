# PocketLedger iOS architecture

Native SwiftUI app with feature parity to the Android reference. Behaviour is specified by ID in [android-audit.md](android-audit.md); reasons for the main choices are in [adr/](adr/). Where this document and the audit's iOS column differ, the audit wins.

**Evidence.** API availability was checked against the iOS 26.1 SDK interfaces in Xcode 26.1. SwiftData behaviour marked *(probed)* was observed with throwaway command-line programs on the iOS 18.3 and 26.1 simulators and macOS 26.7; *(probed, macOS)* means macOS only. The Xcode project in the appendix has been syntax-checked but **not built**; task 2.1 proves it.

## 1. Baseline

| Item | Value |
| --- | --- |
| Deployment target | iOS 18.0, iPhone only, portrait and landscape (ADR 0001) |
| Language | Swift 6 mode, complete concurrency checking, warnings as errors |
| UI / state | SwiftUI, Observation. No Combine, no UIKit screens |
| Persistence | SwiftData, private to one module |
| Dependencies | None |
| Version | 0.1.0 (1) |

## 2. Structure and dependency rules

```
PocketLedger.xcodeproj
PocketLedger.xctestplan
Config/                     Base, Debug, Release, App, Tests, UITests .xcconfig
PocketLedger/               app target
  App/                      PocketLedgerApp, LaunchModel, AppDependencies, RootView, DayClock
  DesignSystem/             colours, category style, metrics, shared components
  Presentation/             LoadState, UserMessage, formatters, form inputs
  Features/Home|Activity|Editor|Budgets|Categories|Settings/
  Resources/                Assets.xcassets, Localizable.xcstrings, PrivacyInfo.xcprivacy
PocketLedgerTests/          Swift Testing: view models, formatters, composition
PocketLedgerUITests/        XCUITest: main workflows
LedgerKit/                  local Swift package
  Sources/LedgerDomain/     models, rules, CSV, services, repository protocols
  Sources/LedgerData/       SwiftData schema, migration plan, LedgerStore
  Tests/LedgerDomainTests/  Tests/LedgerDataTests/
```

| Module | May import | Must not import |
| --- | --- | --- |
| `LedgerDomain` | Foundation | SwiftUI, SwiftData, `LedgerData` |
| `LedgerData` | Foundation, SwiftData, Synchronization, `LedgerDomain` | SwiftUI |
| App: `Features`, `Presentation`, `DesignSystem` | SwiftUI, `LedgerDomain` | SwiftData, `LedgerData` |
| App: `App/` | everything above | SwiftData directly |

One package with two targets earns its place: the compiler enforces the domain and data boundaries, the two halves need different default isolation, and domain and data tests run with `swift test` on the Mac without a simulator, which matters on this Intel machine. Features stay as folders because splitting them would add access-control noise with no second consumer (ADR 0002). The app-target import rule is checked with a SwiftLint custom rule.

**Isolation.** The app target defaults to `MainActor`. The package is nonisolated by default. Both enable the approachable-concurrency features, so a nonisolated async function runs on its caller's actor; code that must leave the main actor does so by hopping to `LedgerStore` or by being marked `@concurrent`.

`LedgerKit/Package.swift`: tools version 6.2, platforms `.iOS(.v18)` and `.macOS(.v15)`, `swiftLanguageModes: [.v6]`, and on every target `.treatAllWarnings(as: .error)`, `.enableUpcomingFeature("NonisolatedNonsendingByDefault")`, `.enableUpcomingFeature("InferIsolatedConformances")`. Products: `LedgerDomain`, `LedgerData`.

## 3. Xcode project without a generator

The project file is written once by hand from the appendix and then left alone (ADR 0003).

- `objectVersion = 77` with `PBXFileSystemSynchronizedRootGroup`: files added to the three target folders join the target automatically, so adding source never edits the project.
- All build settings live in `Config/*.xcconfig`. The project's `buildSettings` stay empty.
- No `Info.plist`; it is generated from `INFOPLIST_KEY_*` settings.
- The shared scheme and test plan are committed.
- `Config/Signing.local.xcconfig` (git-ignored, optional include) holds `DEVELOPMENT_TEAM`. Simulator builds need no team.

If the hand-written file is rejected by Xcode, create an iOS App project named PocketLedger in Xcode, add the two test targets and the local package, move settings into the xcconfig files, and keep the same folder names. Nothing else in this document depends on how the file was produced.

## 4. Domain (`LedgerDomain`)

All types are `Sendable` value types with `public` access where the app needs them. Invalid values cannot be constructed: initialisers throw `LedgerError`.

### 4.1 Values

```swift
struct TransactionID: Hashable { let rawValue: String }   // also CategoryID, BudgetID; blank is rejected

struct Currency: Hashable {                // closed ISO 4217 table, section 4.2
    let code: String; let fractionDigits: Int
    init(code: String) throws(LedgerError) // trims, uppercases
    static let supported: [Currency]       // sorted by code
}

struct Money: Hashable {                   // MON-01
    let minorUnits: Int64; let currency: Currency
    func adding(_:) throws(LedgerError) -> Money
    func subtracting(_:) throws(LedgerError) -> Money
    func negated() throws(LedgerError) -> Money
}

struct LedgerDate: Hashable, Comparable {  // Gregorian y/m/d, years 1...9999, no zone
    init(year: Int, month: Int, day: Int) throws(LedgerError)
    init(_ date: Date, timeZone: TimeZone)
    func date(in timeZone: TimeZone) -> Date   // noon, never midnight
    var key: Int                               // yyyymmdd
    var iso8601: String                        // yyyy-MM-dd
}
struct YearMonth: Hashable, Comparable {   // key yyyymm; first, last, contains, previous?, next?
}
struct Timestamp: Hashable, Comparable { let millisecondsSince1970: Int64 }
```

- `Money` has no `+` or `-` operators: both can fail, and a throwing method makes that visible.
- Implement arithmetic with `addingReportingOverflow` and friends.
- `date(in:)` uses noon because midnight does not exist on some daylight-saving days (probed, macOS: São Paulo, 4 November 2018).
- `previous` and `next` are nil at the year limits.

### 4.2 Currency table

Decimal places define what a stored integer means, so they must never change underneath the data. Foundation's values follow CLDR, not ISO 4217 (PKR, IDR, LBP: 0 instead of 2), and differ between OS versions (HUF: 0 on macOS 26.7, 2 on both simulators; probed). The table is therefore source code (ADR 0004). Codes may be added later; entries are never removed or re-scaled.

- **0 decimals:** BIF CLP DJF GNF ISK JPY KMF KRW PYG RWF UGX VND VUV XAF XOF XPF
- **3 decimals:** BHD IQD JOD KWD LYD OMR TND
- **2 decimals:** AED AFN ALL AMD AOA ARS AUD AWG AZN BAM BBD BDT BMD BND BOB BRL BSD BTN BWP BYN BZD CAD CDF CHF CNY COP CRC CUP CVE CZK DKK DOP DZD EGP ERN ETB EUR FJD FKP GBP GEL GHS GIP GMD GTQ GYD HKD HNL HTG HUF IDR ILS INR IRR JMD KES KGS KHR KPW KYD KZT LAK LBP LKR LRD LSL MAD MDL MGA MKD MMK MNT MOP MRU MUR MVR MWK MXN MYR MZN NAD NGN NIO NOK NPR NZD PAB PEN PGK PHP PKR PLN QAR RON RSD RUB SAR SBD SCR SDG SEK SGD SHP SLE SOS SRD SSP STN SVC SYP SZL THB TJS TMT TOP TRY TTD TWD TZS UAH USD UYU UZS VED VES WST XCD XCG YER ZAR ZMW ZWG

That is 155 codes. Retired currencies, funds, metals and test codes are excluded.

### 4.3 Entities and rules

`Transaction`, `Category`, `Budget` hold the fields in audit section 10 with the types above; `Category.iconKey` and `colorKey` stay strings (CAT-06). Rules are pure functions:

| Function | Rules |
| --- | --- |
| `AmountParser.minorUnits(from:currency:)` | MON-04 to MON-08. A digit is a scalar whose general category is `.decimalNumber`, read with `wholeNumberValue`. Separators: `.` `,` `٫`. |
| `Money.plainText` | MON-09 without the code. Used by CSV and, with the locale separator, by form prefill. |
| `MonthSummary.make(month:transactions:categories:)` | HOME-02 to HOME-06 |
| `TransactionFilter.apply(to:categories:)` | ACT-02, ACT-03, ACT-05 to ACT-08. Text match: `range(of:options: [.caseInsensitive, .diacriticInsensitive])` with no locale. |
| `BudgetProgress.make(budget:transactions:)` | BUD-05 to BUD-10. Percent: `Int(clamping: Int128(spent) * 100 / Int128(amount))`. `Int128` needs iOS 18. |
| `Category.checkDeletion(transactions:budgets:)`, `checkUpdate(to:transactions:budgets:)` | CAT-08 to CAT-10, CAT-12, CAT-13 |
| `TransactionCSV.make(_:categories:)`, `fileName(for:)` | CSV-02 to CSV-11 |

Display order comparators for transactions (ACT-08), categories (CAT-01) and budgets (BUD-13) live beside their types so that every caller sorts the same way. Length limits use `utf16.count` to accept exactly what Android accepts.

### 4.4 Services

Three structs replace Android's nine use-case classes: `TransactionService`, `CategoryService`, `BudgetService`, each with `create(_ draft)`, `update(_ id, _ draft)`, `delete(_ id)`. They trim input, assign ids and timestamps and build validated entities. They receive repositories, `makeID: @Sendable () -> String` (lowercase UUID) and:

```swift
struct LedgerClock: Sendable {            // DAT-03: one definition of "today"
    var now: @Sendable () -> Date
    var timeZone: @Sendable () -> TimeZone   // live: .autoupdatingCurrent
    func today() -> LedgerDate; func timestamp() -> Timestamp
}
```

View models read through repositories and write through services.

### 4.5 Repository contracts

```swift
protocol TransactionRepository: Sendable {
    func transactions(in range: ClosedRange<LedgerDate>?) async throws(LedgerError) -> [Transaction]  // ACT-08 order
    func transaction(id: TransactionID) async throws(LedgerError) -> Transaction?
    func insert(_: Transaction) async throws(LedgerError)
    func update(_: Transaction) async throws(LedgerError)
    func delete(id: TransactionID) async throws(LedgerError)
}
// CategoryRepository: categories() in CAT-01 order, category(id:), insert, update, delete
// BudgetRepository: budgets(for: YearMonth), budget(id:), insert, update, delete
protocol LedgerChanges: Sendable { func changes() -> AsyncStream<Void> }
```

Contract, tested against the real store: inserting an existing id fails; updating or deleting a missing row fails with the not-found error; cross-entity rules (TXN-10, CAT-09, CAT-10, CAT-12, CAT-13, BUD-01, BUD-02) are checked inside the write; a failed call changes nothing. Android's `observeByCategory` is unused by its app and is not carried over.

Typed throws and closures: `map { try … }` infers `any Error`. Use a loop where that bites.

### 4.6 Errors

`LedgerError: Error, Equatable, Sendable` carries data, never copy: `invalidCurrency`, `currencyMismatch`, `amountOverflow`, `amount(AmountProblem)`, `transactionAmountNotPositive`, `descriptionTooLong`, `categoryTypeMismatch`, `invalidCategoryName`, `invalidCategoryKey`, `builtInCategoryDeletion`, `builtInCategoryTypeChange`, `categoryInUse(transactions:budgets:)`, `categoryTypeChangeInUse(transactions:budgets:)`, `categoryNotFound`, `transactionNotFound`, `budgetNegative`, `budgetRequiresExpenseCategory`, `duplicateBudget(YearMonth)`, `budgetNotFound`, `duplicateIdentifier`, `invalidDate`, `invalidTimestamps`, `corruptRecord(entity:id:)`, `storage(StorageProblem)`.

## 5. Data (`LedgerData`)

### 5.1 Schema

`LedgerSchemaV1: VersionedSchema` (1.0.0) contains three `@Model` classes. They are internal and never leave the module.

| Model | Properties | `#Index` |
| --- | --- | --- |
| `CategoryRecord` | id, name, typeCode, iconKey, colorKey: String; isBuiltIn: Bool | id |
| `TransactionRecord` | id, currencyCode, typeCode, categoryID, details: String; minorUnits, createdAtMillis, updatedAtMillis: Int64; dateKey: Int | id; dateKey; categoryID |
| `BudgetRecord` | id, categoryID, currencyCode: String; monthKey: Int; minorUnits: Int64 | id; monthKey; categoryID |

- Type codes are `INCOME` and `EXPENSE`. Enums are stored as strings because enum predicates are unreliable.
- Dates are integer keys, so range predicates are plain integer comparisons with no string collation involved (probed).
- `categoryID` is a scalar, not a relationship (ADR 0007).
- `Mapping.swift` converts both ways; an invalid row throws `corruptRecord` (DB-07).

### 5.2 `LedgerStore`

```swift
public actor LedgerStore {
    private let queue = DispatchSerialQueue(label: "ledger.store")
    public nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }
    private let container: ModelContainer
    private let broadcaster = ChangeBroadcaster()

    @concurrent public static func open(_ location: StoreLocation) async throws(LedgerError) -> LedgerStore
    private func read<T>(_ body: (ModelContext) throws -> T) throws(LedgerError) -> T
    private func write<T>(_ body: (ModelContext) throws -> T) throws(LedgerError) -> T
}
```

The three repository conformances are extensions in separate files. One actor owns all entities, so rules that span them are checked and written without suspension.

- **Not `@ModelActor`.** Called from the main actor, `@ModelActor` ran its work on the main thread and blocked it for the whole operation, even when the actor was created off the main thread (probed on 18.3 and 26.1). With the queue executor the main actor kept running (ADR 0006).
- **One `ModelContext` per operation**, autosave off. `write` validates, mutates, calls `save()` once, then broadcasts. On any error the context is discarded, so there is nothing to roll back (probed).
- Unknown errors become `storage`; `LedgerError` passes through (DB-06).
- `open` creates `Application Support/PocketLedger/`, opens `PocketLedger.store` with an explicit URL, the migration plan and `cloudKitDatabase: .none`, then inserts any missing built-in category without touching existing ones (DB-05). `StoreLocation` is `.applicationSupport`, `.file(URL)` or `.inMemory`.

### 5.3 SwiftData pitfalls and answers

| Pitfall | Observed or known | Answer |
| --- | --- | --- |
| `#Unique` does not reject duplicates | A second budget for the same category and month replaced the first, with no error; moving a budget onto an occupied slot silently deleted one (probed) | No `#Unique`. The store checks before writing (ADR 0007). |
| `.deny` delete rule | The parent was deleted and the child's reference set to nil, with no error (probed) | No relationships. The store counts references. |
| `@ModelActor` threading | Above | Custom executor |
| Models are not `Sendable` | Compiler-enforced | Only domain values leave the actor. |
| Predicates | Limited expressions; enums and computed properties fail, some only at runtime | Predicates compare stored scalars with captured constants. Text search runs in the domain. |
| Opening a newer store with an older schema | Opened without error (probed), so an older build could run on newer data and drop fields | Old builds must not be installed over new ones; noted in release docs. |
| Corrupt file | Opening throws and leaves the file untouched (probed) | Recovery screen (DB-10) |
| Creating containers concurrently | Core Data crashed while generating index triggers in 5 of 30 parallel test runs | `LedgerStore.open` creates containers one at a time (none in 60 runs since) |
| Store errors are opaque | `loadIssueModelContainer` with no detail | Log the underlying error with `Logger`, mark it private, show general copy. |

### 5.4 Migrations

`LedgerMigrationPlan` starts with `[LedgerSchemaV1]` and no stages. Once 0.1.0 ships, V1 is frozen. Every later change adds a full `LedgerSchemaVN` with the same class names, a stage, a store file produced by the previous release under `Tests/LedgerDataTests/Fixtures/`, and a test that migrates that file and compares every value. The first real migration must also copy the store with its `-wal` and `-shm` files before opening it. There is no destructive fallback (ADR 0008).

### 5.5 How the UI learns of changes

`ChangeBroadcaster` is a `final class` guarding its continuations with `Mutex` (iOS 18). `changes()` yields once immediately and after every committed write, buffering only the newest event. Subscribers re-read what they need:

```swift
func observe() async { for await _ in changes.changes() { await reload() } }   // called from .task
```

This combines several entities without Combine, coalesces bursts, and stops with the view. `@Query` is not used because it would tie views to SwiftData (ADR 0009).

## 6. Presentation

### 6.1 State

```swift
enum LoadState<Value> { case loading, loaded(Value), failed(UserMessage) }
```

Empty is a property of loaded content, because each screen words it differently. A reload keeps showing the current content. Content carries the month or filter it was computed for; a result for a superseded selection is dropped. `failed` always offers Retry.

View models are `@Observable final class`, main-actor isolated, constructed with protocols and services, and free of SwiftUI imports.

| View model | Owns | Actions |
| --- | --- | --- |
| `LaunchModel` | opening / ready(`AppDependencies`) / failed | `start()`, retry |
| `HomeViewModel` | month, `LoadState<HomeContent>` | observe, previous, next, restore |
| `ActivityViewModel` | filter, `LoadState<ActivityContent>` (day sections, categories, whether the ledger is empty) | observe, set or clear filters, restore |
| `ExportModel` | document awaiting export, notice | prepare(all or filtered), finish(result) |
| `TransactionEditorViewModel` | `.new` or `.edit(id)`; loading / editing / missing / failed; fields; field error; isSaving; hasChanges | load, save, delete |
| `CategoriesViewModel`, `CategoryFormViewModel` | list; form fields, error, isSaving | observe; save, delete |
| `BudgetsViewModel`, `BudgetFormViewModel` | month and progress rows; form fields, error, isSaving | observe, previous, next; save, delete |
| `AppearanceModel` | System, Light, Dark | set |

Form view models are created for each presentation (TXN-19). `save()` returns at once if a save is running (TXN-18) and returns `true` only on success, when the sheet closes (CAT-15, BUD-19).

### 6.2 Navigation

`TabView` with the iOS 18 `Tab` API, one `NavigationStack` per tab. Symbols: `house`, `list.bullet.rectangle`, `chart.pie`, `square.grid.2x2`, `gearshape`. Editor and forms are `.sheet(item:)` with a route enum (`new`, `edit(id)`), Cancel and Save in the navigation bar, and a destructive Delete button at the end of the form. `interactiveDismissDisabled(hasChanges)`; Cancel with changes asks before discarding. Every delete uses `confirmationDialog` with the audited copy.

### 6.3 Restored state

`@SceneStorage` in the tab views: `selectedTab`, `home.month` and `budgets.month` (month keys), `activity.filter` (JSON string). The view passes the stored value to `restore(_:)` once and writes back on change; invalid values are ignored (HOME-12, ACT-13, BUD-04). As on Android, this is session state, not user data.

### 6.4 Composition root

`PocketLedgerApp` owns `LaunchModel`. It opens the store off the main thread, then builds `AppDependencies`: a struct with the repositories, services, changes, clock and `AppearanceModel`, plus factory methods for each view model. It is passed by initialiser to `RootView` and the tab screens. There is no container, singleton or service locator (ADR 0010).

`DayClock` publishes `today`, refreshed by `NSCalendarDayChanged`, a time-zone change and return to the foreground (DAT-05).

In `DEBUG` builds only, launch arguments `-ledger-in-memory` and `-ledger-now <ISO 8601>` select an in-memory store and a fixed clock for UI tests.

### 6.5 Settings

`AppearanceStore` is a small protocol over `UserDefaults` (key `appearance`). It is read synchronously before the first frame, so there is no flash (SET-04), and applied with `preferredColorScheme` at the root. Verify the change back to System on both simulators; it has misbehaved in past SwiftUI releases. `UserDefaults` requires reason `CA92.1` in `PrivacyInfo.xcprivacy`.

### 6.6 CSV export

`CSVDocument: FileDocument` is a `nonisolated struct` holding UTF-8 `Data`. The menu action snapshots the rows into a document and presents:

```swift
.fileExporter(isPresented:, document:, contentTypes: [.commaSeparatedText], defaultFilename:,
              onCompletion:, onCancellation:)      // this overload is available from iOS 17
```

Cancellation is silent. Success and failure produce a dismissible notice that is also announced to VoiceOver.

### 6.7 Formatting and localisation

- English only. All copy is in `Localizable.xcstrings`; counts use plural variations.
- Amounts: `Decimal.FormatStyle.Currency(code:).presentation(.isoCode).precision(.fractionLength(currency.fractionDigits))`, giving `USD 12.50` or `12,50 USD` by locale. Convert minor units to `Decimal` with an exponent, never through `Double`. Always pass the precision, or CLDR's decimals apply.
- Dates: `Date.FormatStyle` with an explicit **Gregorian** calendar, the current locale and the current zone. Date pickers get the same calendar, because months in the ledger are Gregorian (DAT-02).
- `UserMessage(LedgerError)` is the only place that turns errors into copy. For example, `categoryInUse(transactions: 0, budgets: 1)` reads "This category is used by a budget. Delete the budget first."

### 6.8 Design system

Native structure (inset grouped lists, toolbars, sheets, system materials) with a small brand layer. Text styles only, never fixed sizes. On iOS 26 the standard components pick up the new appearance by themselves; no `glassEffect` calls and no opt-out.

| Token | Light | Dark |
| --- | --- | --- |
| Accent, income | `1B6B4A` | `8FCBAA` |
| Expense | `9C3B2E` | `F0B4AA` |
| amber | `A06C0C` | `E0AE4A` |
| blue | `2F6F9F` | `7FB2DB` |
| slate | `5C6B73` | `A3B1B8` |
| gray | `6E6E6E` | `B0B0B0` |
| green | `1B6B4A` | `8FCBAA` |
| teal | `1F7A74` | `7CC7C0` |
| red | `9C3B2E` | `F0B4AA` |
| purple | `6A4C93` | `BBA3DD` |

On a 16% tint of itself over white or `1C221E`, each category colour has at least 3.7:1 contrast; income and expense text have at least 6.5:1.

| Icon key | SF Symbol | Icon key | SF Symbol |
| --- | --- | --- | --- |
| utensils | `fork.knife` | briefcase | `briefcase.fill` |
| car | `car.fill` | wallet | `wallet.pass.fill` |
| receipt | `doc.text.fill` | tag | `tag.fill` |
| circle | `circle.fill` | gift | `gift.fill` |

Fallback: `square.grid.2x2`, green. `receipt.fill` is not used because it needs iOS 18.2.

Shared components: `MonthPager`, `CategoryBadge`, `AmountText`, `TransactionRow`, `CurrencySummaryCard`, `ProgressBar`, `NoticeBanner`, `LoadStateView`, `CurrencyPicker`. Accessibility: each row and card is one VoiceOver element (HOME-13, ACT-10), colour never carries meaning alone, side-by-side amounts stack at accessibility text sizes, targets are at least 44 pt.

## 7. Testing

| Level | Tool | Covers |
| --- | --- | --- |
| Domain | Swift Testing, `swift test` | every rule in audit sections 3 to 9; parameterised tables; time zones UTC+14 to UTC−11; leap years; overflow |
| Data | Swift Testing with real SwiftData; files for reopen, corruption and migration, in-memory otherwise | contracts in 4.5, duplicates, atomicity, seeding, change events |
| View models | Swift Testing in the app target, in-memory `LedgerStore`; a failing repository fake only for error paths | state transitions, stale results, double save, restore |
| UI | XCUITest, in-memory store, fixed clock | create, edit, delete, filter, budget, category, theme, relaunch |

Rules: the Android assertions listed in audit section 12 are ported with the same inputs. No test asserts a mock's own behaviour. No sleeps; wait for a state. A test found wrong is corrected against the audit, not loosened.

`swift test` on macOS is the fast loop. It does not replace the simulator run, because SwiftData ships with the OS: at each gate the whole test plan runs on iOS 18.3 and 26.1.

```bash
swift test --package-path LedgerKit
xcodebuild test -project PocketLedger.xcodeproj -scheme PocketLedger \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.3.1'      # floor
xcodebuild test -project PocketLedger.xcodeproj -scheme PocketLedger \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.1'        # current
swiftlint --strict
```

SwiftLint runs as a command, not a build phase.

## Appendix: project files

`PocketLedger.xcodeproj/project.pbxproj`. Checked with `plutil -lint`; every identifier resolves. Xcode may reformat it on first save.

```
// !$*UTF8*$!
{
	archiveVersion = 1;
	classes = {};
	objectVersion = 77;
	objects = {
		B10000000000000000000002 /* LedgerDomain in Frameworks */ = {isa = PBXBuildFile; productRef = B10000000000000000000001;};
		B10000000000000000000004 /* LedgerData in Frameworks */ = {isa = PBXBuildFile; productRef = B10000000000000000000003;};
		B10000000000000000000007 /* PocketLedgerTests proxy */ = {isa = PBXContainerItemProxy; containerPortal = B10000000000000000000005; proxyType = 1; remoteGlobalIDString = B10000000000000000000006; remoteInfo = PocketLedger;};
		B10000000000000000000008 /* PocketLedgerTests dependency */ = {isa = PBXTargetDependency; target = B10000000000000000000006; targetProxy = B10000000000000000000007;};
		B10000000000000000000009 /* PocketLedgerUITests proxy */ = {isa = PBXContainerItemProxy; containerPortal = B10000000000000000000005; proxyType = 1; remoteGlobalIDString = B10000000000000000000006; remoteInfo = PocketLedger;};
		B1000000000000000000000A /* PocketLedgerUITests dependency */ = {isa = PBXTargetDependency; target = B10000000000000000000006; targetProxy = B10000000000000000000009;};
		B1000000000000000000000B /* PocketLedger.app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = PocketLedger.app; sourceTree = BUILT_PRODUCTS_DIR;};
		B1000000000000000000000C /* PocketLedgerTests.xctest */ = {isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = PocketLedgerTests.xctest; sourceTree = BUILT_PRODUCTS_DIR;};
		B1000000000000000000000D /* PocketLedgerUITests.xctest */ = {isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = PocketLedgerUITests.xctest; sourceTree = BUILT_PRODUCTS_DIR;};
		B1000000000000000000000E /* Base.xcconfig */ = {isa = PBXFileReference; lastKnownFileType = text.xcconfig; path = Base.xcconfig; sourceTree = "<group>";};
		B1000000000000000000000F /* Debug.xcconfig */ = {isa = PBXFileReference; lastKnownFileType = text.xcconfig; path = Debug.xcconfig; sourceTree = "<group>";};
		B10000000000000000000010 /* Release.xcconfig */ = {isa = PBXFileReference; lastKnownFileType = text.xcconfig; path = Release.xcconfig; sourceTree = "<group>";};
		B10000000000000000000011 /* App.xcconfig */ = {isa = PBXFileReference; lastKnownFileType = text.xcconfig; path = App.xcconfig; sourceTree = "<group>";};
		B10000000000000000000012 /* Tests.xcconfig */ = {isa = PBXFileReference; lastKnownFileType = text.xcconfig; path = Tests.xcconfig; sourceTree = "<group>";};
		B10000000000000000000013 /* UITests.xcconfig */ = {isa = PBXFileReference; lastKnownFileType = text.xcconfig; path = UITests.xcconfig; sourceTree = "<group>";};
		B10000000000000000000014 /* LedgerKit */ = {isa = PBXFileReference; lastKnownFileType = wrapper; path = LedgerKit; sourceTree = "<group>";};
		B10000000000000000000015 /* PocketLedger.xctestplan */ = {isa = PBXFileReference; lastKnownFileType = text; path = PocketLedger.xctestplan; sourceTree = "<group>";};
		B10000000000000000000016 /* PocketLedger folder */ = {isa = PBXFileSystemSynchronizedRootGroup; path = PocketLedger; sourceTree = "<group>";};
		B10000000000000000000017 /* PocketLedgerTests folder */ = {isa = PBXFileSystemSynchronizedRootGroup; path = PocketLedgerTests; sourceTree = "<group>";};
		B10000000000000000000018 /* PocketLedgerUITests folder */ = {isa = PBXFileSystemSynchronizedRootGroup; path = PocketLedgerUITests; sourceTree = "<group>";};
		B10000000000000000000019 /* Config */ = {isa = PBXGroup; children = (B1000000000000000000000E, B1000000000000000000000F, B10000000000000000000010, B10000000000000000000011, B10000000000000000000012, B10000000000000000000013,); path = Config; sourceTree = "<group>";};
		B1000000000000000000001A /* Products */ = {isa = PBXGroup; children = (B1000000000000000000000B, B1000000000000000000000C, B1000000000000000000000D,); name = Products; sourceTree = "<group>";};
		B1000000000000000000001B /* Root */ = {isa = PBXGroup; children = (B10000000000000000000016, B10000000000000000000017, B10000000000000000000018, B10000000000000000000014, B10000000000000000000019, B10000000000000000000015, B1000000000000000000001A,); sourceTree = "<group>";};
		B1000000000000000000001C /* PocketLedger Sources */ = {isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;};
		B1000000000000000000001D /* PocketLedger Frameworks */ = {isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (B10000000000000000000002, B10000000000000000000004,); runOnlyForDeploymentPostprocessing = 0;};
		B1000000000000000000001E /* PocketLedger Resources */ = {isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;};
		B10000000000000000000006 /* PocketLedger target */ = {isa = PBXNativeTarget; buildConfigurationList = B1000000000000000000001F; buildPhases = (B1000000000000000000001C, B1000000000000000000001D, B1000000000000000000001E,); buildRules = (); dependencies = (); fileSystemSynchronizedGroups = (B10000000000000000000016,); name = PocketLedger; packageProductDependencies = (B10000000000000000000001, B10000000000000000000003,); productName = PocketLedger; productReference = B1000000000000000000000B; productType = "com.apple.product-type.application";};
		B10000000000000000000020 /* PocketLedgerTests Sources */ = {isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;};
		B10000000000000000000021 /* PocketLedgerTests Frameworks */ = {isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;};
		B10000000000000000000022 /* PocketLedgerTests Resources */ = {isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;};
		B10000000000000000000024 /* PocketLedgerTests target */ = {isa = PBXNativeTarget; buildConfigurationList = B10000000000000000000023; buildPhases = (B10000000000000000000020, B10000000000000000000021, B10000000000000000000022,); buildRules = (); dependencies = (B10000000000000000000008,); fileSystemSynchronizedGroups = (B10000000000000000000017,); name = PocketLedgerTests; productName = PocketLedgerTests; productReference = B1000000000000000000000C; productType = "com.apple.product-type.bundle.unit-test";};
		B10000000000000000000025 /* PocketLedgerUITests Sources */ = {isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;};
		B10000000000000000000026 /* PocketLedgerUITests Frameworks */ = {isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;};
		B10000000000000000000027 /* PocketLedgerUITests Resources */ = {isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;};
		B10000000000000000000029 /* PocketLedgerUITests target */ = {isa = PBXNativeTarget; buildConfigurationList = B10000000000000000000028; buildPhases = (B10000000000000000000025, B10000000000000000000026, B10000000000000000000027,); buildRules = (); dependencies = (B1000000000000000000000A,); fileSystemSynchronizedGroups = (B10000000000000000000018,); name = PocketLedgerUITests; productName = PocketLedgerUITests; productReference = B1000000000000000000000D; productType = "com.apple.product-type.bundle.ui-testing";};
		B10000000000000000000005 /* Project */ = {isa = PBXProject; attributes = {BuildIndependentTargetsInParallel = 1; LastSwiftUpdateCheck = 2610; LastUpgradeCheck = 2610; TargetAttributes = {B10000000000000000000006 = {CreatedOnToolsVersion = 26.1;}; B10000000000000000000024 = {CreatedOnToolsVersion = 26.1; TestTargetID = B10000000000000000000006;}; B10000000000000000000029 = {CreatedOnToolsVersion = 26.1; TestTargetID = B10000000000000000000006;};};}; buildConfigurationList = B1000000000000000000002A; developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en, Base,); mainGroup = B1000000000000000000001B; minimizedProjectReferenceProxies = 1; packageReferences = (B1000000000000000000002B,); preferredProjectObjectVersion = 77; productRefGroup = B1000000000000000000001A; projectDirPath = ""; projectRoot = ""; targets = (B10000000000000000000006, B10000000000000000000024, B10000000000000000000029,);};
		B1000000000000000000002C /* Project Debug */ = {isa = XCBuildConfiguration; baseConfigurationReference = B1000000000000000000000F; buildSettings = {}; name = Debug;};
		B1000000000000000000002D /* Project Release */ = {isa = XCBuildConfiguration; baseConfigurationReference = B10000000000000000000010; buildSettings = {}; name = Release;};
		B1000000000000000000002A /* Project configs */ = {isa = XCConfigurationList; buildConfigurations = (B1000000000000000000002C, B1000000000000000000002D,); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;};
		B1000000000000000000002E /* PocketLedger Debug */ = {isa = XCBuildConfiguration; baseConfigurationReference = B10000000000000000000011; buildSettings = {}; name = Debug;};
		B1000000000000000000002F /* PocketLedger Release */ = {isa = XCBuildConfiguration; baseConfigurationReference = B10000000000000000000011; buildSettings = {}; name = Release;};
		B1000000000000000000001F /* PocketLedger configs */ = {isa = XCConfigurationList; buildConfigurations = (B1000000000000000000002E, B1000000000000000000002F,); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;};
		B10000000000000000000030 /* PocketLedgerTests Debug */ = {isa = XCBuildConfiguration; baseConfigurationReference = B10000000000000000000012; buildSettings = {}; name = Debug;};
		B10000000000000000000031 /* PocketLedgerTests Release */ = {isa = XCBuildConfiguration; baseConfigurationReference = B10000000000000000000012; buildSettings = {}; name = Release;};
		B10000000000000000000023 /* PocketLedgerTests configs */ = {isa = XCConfigurationList; buildConfigurations = (B10000000000000000000030, B10000000000000000000031,); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;};
		B10000000000000000000032 /* PocketLedgerUITests Debug */ = {isa = XCBuildConfiguration; baseConfigurationReference = B10000000000000000000013; buildSettings = {}; name = Debug;};
		B10000000000000000000033 /* PocketLedgerUITests Release */ = {isa = XCBuildConfiguration; baseConfigurationReference = B10000000000000000000013; buildSettings = {}; name = Release;};
		B10000000000000000000028 /* PocketLedgerUITests configs */ = {isa = XCConfigurationList; buildConfigurations = (B10000000000000000000032, B10000000000000000000033,); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;};
		B1000000000000000000002B /* LedgerKit package */ = {isa = XCLocalSwiftPackageReference; relativePath = LedgerKit;};
		B10000000000000000000001 /* LedgerDomain */ = {isa = XCSwiftPackageProductDependency; productName = LedgerDomain;};
		B10000000000000000000003 /* LedgerData */ = {isa = XCSwiftPackageProductDependency; productName = LedgerData;};
	};
	rootObject = B10000000000000000000005;
}
```

`Config/Base.xcconfig` (Debug and Release start with `#include "Base.xcconfig"`):

```
#include? "Signing.local.xcconfig"
SDKROOT = iphoneos
SUPPORTED_PLATFORMS = iphoneos iphonesimulator
IPHONEOS_DEPLOYMENT_TARGET = 18.0
TARGETED_DEVICE_FAMILY = 1
SUPPORTS_MACCATALYST = NO
SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO
MARKETING_VERSION = 0.1.0
CURRENT_PROJECT_VERSION = 1
SWIFT_VERSION = 6.0
SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor
SWIFT_APPROACHABLE_CONCURRENCY = YES
SWIFT_TREAT_WARNINGS_AS_ERRORS = YES
SWIFT_EMIT_LOC_STRINGS = YES
LOCALIZATION_PREFERS_STRING_CATALOGS = YES
GENERATE_INFOPLIST_FILE = YES
PRODUCT_NAME = $(TARGET_NAME)
CODE_SIGN_STYLE = Automatic
ENABLE_USER_SCRIPT_SANDBOXING = YES
ALWAYS_SEARCH_USER_PATHS = NO
CLANG_ENABLE_MODULES = YES
```

| File | Settings |
| --- | --- |
| `Debug` | `ONLY_ACTIVE_ARCH = YES`, `ENABLE_TESTABILITY = YES`, `SWIFT_OPTIMIZATION_LEVEL = -Onone`, `SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG`, `DEBUG_INFORMATION_FORMAT = dwarf` |
| `Release` | `SWIFT_COMPILATION_MODE = wholemodule`, `SWIFT_OPTIMIZATION_LEVEL = -O`, `DEBUG_INFORMATION_FORMAT = dwarf-with-dsym`, `VALIDATE_PRODUCT = YES` |
| `App` | `PRODUCT_BUNDLE_IDENTIFIER` (question Q1), `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`, `ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor`, `ENABLE_PREVIEWS = YES`, `LD_RUNPATH_SEARCH_PATHS = $(inherited) @executable_path/Frameworks`, `INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES`, `INFOPLIST_KEY_UILaunchScreen_Generation = YES`, `INFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight`, `INFOPLIST_KEY_LSApplicationCategoryType = public.app-category.finance`, `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO` |
| `Tests` | app identifier + `.tests`, `TEST_HOST = $(BUILT_PRODUCTS_DIR)/PocketLedger.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/PocketLedger`, `BUNDLE_LOADER = $(TEST_HOST)` |
| `UITests` | app identifier + `.uitests`, `TEST_TARGET_NAME = PocketLedger`, `SWIFT_DEFAULT_ACTOR_ISOLATION = nonisolated` (test methods are marked `@MainActor`) |

`PocketLedgerTests` imports `LedgerDomain` but does not link it; linking would duplicate the static library already inside the host app.

`PocketLedger.xctestplan`:

```json
{
  "configurations": [{ "id": "6B0E3C52-7D0B-4C57-9A55-0D8C1B7E1A01", "name": "Default", "options": {} }],
  "defaultOptions": { "testTimeoutsEnabled": true },
  "testTargets": [
    { "target": { "containerPath": "container:LedgerKit", "identifier": "LedgerDomainTests", "name": "LedgerDomainTests" } },
    { "target": { "containerPath": "container:LedgerKit", "identifier": "LedgerDataTests", "name": "LedgerDataTests" } },
    { "target": { "containerPath": "container:PocketLedger.xcodeproj", "identifier": "B10000000000000000000024", "name": "PocketLedgerTests" } },
    { "target": { "containerPath": "container:PocketLedger.xcodeproj", "identifier": "B10000000000000000000029", "name": "PocketLedgerUITests" } }
  ],
  "version": 1
}
```

`PocketLedger.xcodeproj/xcshareddata/xcschemes/PocketLedger.xcscheme`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2610" version="1.7">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
    <BuildActionEntries>
      <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
        <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="B10000000000000000000006" BuildableName="PocketLedger.app" BlueprintName="PocketLedger" ReferencedContainer="container:PocketLedger.xcodeproj"/>
      </BuildActionEntry>
    </BuildActionEntries>
  </BuildAction>
  <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES">
    <TestPlans><TestPlanReference reference="container:PocketLedger.xctestplan" default="YES"/></TestPlans>
  </TestAction>
  <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">
    <BuildableProductRunnable runnableDebuggingMode="0">
      <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="B10000000000000000000006" BuildableName="PocketLedger.app" BlueprintName="PocketLedger" ReferencedContainer="container:PocketLedger.xcodeproj"/>
    </BuildableProductRunnable>
  </LaunchAction>
  <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO"/>
  <AnalyzeAction buildConfiguration="Debug"/>
  <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
```
