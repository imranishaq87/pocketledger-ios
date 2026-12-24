# Implementation plan, phases 2 to 5

Current state and next step: [handover.md](handover.md). Specification: [android-audit.md](android-audit.md). Design: [architecture.md](architecture.md). Each task ends with its check passing and no new warnings. Run only the listed check during a task; the full suite runs at the gates.

Short names for checks:

- **pkg** `swift test --package-path LedgerKit [--filter Name]`
- **app** `xcodebuild test -project PocketLedger.xcodeproj -scheme PocketLedger -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.3.1' -only-testing:PocketLedgerTests[/Suite]`
- **ui** the same with `-only-testing:PocketLedgerUITests[/Class]`
- **full** pkg, then the whole test plan on both destinations in architecture section 7, then `swiftlint --strict`

**Git rules for every task:** author Muhammad Imran Ishaq; no co-author or tool attribution in commits, code, documents or metadata. After each task, commit, add an annotated tag (`phase-N-task-N.M`) and push commit and tag. When a phase passes its gate, tag it `phase-N` and push.

## Phase 2: foundation

| Task | Scope and files | Acceptance criteria | Check |
| --- | --- | --- | --- |
| **2.1 Project** | `git init` with the identity above and the remote; `.gitignore`; `.swiftlint.yml` with the import rule; project, scheme, test plan and xcconfigs from the appendix; `LedgerKit` with empty targets; minimal app and one trivial test per target | Builds with no warnings. `-showBuildSettings` shows Swift 6, iOS 18.0 and warnings as errors. A new source file joins its target without a project edit. A deliberate data race and a forbidden import are both rejected (try, then revert). | `xcodebuild -list`; full |
| **2.2 Domain primitives** | `LedgerDomain`: ids, `LedgerDate`, `YearMonth`, `Timestamp`, `LedgerClock`, `LedgerError` | DAT-01, DAT-02, DAT-03, TXN-11 (lowercase id), TXN-23. Leap years, year limits, key and ISO round trips. Today is correct at UTC+14, UTC+5 (00:38) and UTC−11. A missing midnight is handled. | pkg `Date` |
| **2.3 Persistence foundation** | `LedgerData`: `LedgerSchemaV1`, `LedgerMigrationPlan`, `LedgerStore.open`, executor, `read`/`write`, `ChangeBroadcaster` | DB-01, DB-06, DB-08, DB-10. Data survives reopening a file store. A corrupt file throws and its bytes are unchanged. A failed write leaves no trace and sends no event. While a write is held for 300 ms, the main actor keeps running (test on the simulator). | pkg `Store` |
| **2.4 Design system** | `DesignSystem/`: colours, category style, components from architecture 6.8 except `CurrencyPicker` and `TransactionRow`; previews | THM-01 to THM-03, BUD-12, HOME-05 (bar). Every symbol exists on iOS 18.3 (test). Previews in light, dark and the largest text size. | app `DesignSystem` |
| **2.5 App shell** | `App/`: `LaunchModel`, `AppDependencies`, `RootView` with five placeholder tabs, `DayClock`, `AppearanceModel` and its store, debug launch arguments, `PrivacyInfo.xcprivacy`, `Localizable.xcstrings` | APP-01, APP-04, APP-05, NAV-01, DB-10 (recovery screen with Retry), SET-01, SET-04, DAT-05. Launch states are tested, including failure then retry. | app `Launch`, `Appearance`; ui launch test |

**Gate 2.** Full check on both simulators. Review: module boundaries, no suppressed concurrency diagnostics (`@unchecked Sendable`, `nonisolated(unsafe)`, `@preconcurrency`), no dependencies, project matches ADR 0003.

## Phase 3: domain and data

| Task | Scope and files | Acceptance criteria | Check |
| --- | --- | --- | --- |
| **3.1 Money and currency** | `Currency` table, `Money` | MON-01 to MON-03, CUR-01 to CUR-05. Tests pin the full table (155 codes and decimals). `MoneyTest` cases ported. | pkg `Money` |
| **3.2 Amount text** | `AmountParser`, `plainText` | MON-04 to MON-09 (plain form). Every message case; `.5`, `12.`, `.`, `1,234` for USD and KWD, `٫`, Arabic digits, `Int64.max`. | pkg `Amount` |
| **3.3 Entities** | `Transaction`, `Category`, `Budget`, category rules, display order | TXN-06, TXN-09, TXN-10, CAT-01, CAT-05 to CAT-10, CAT-12 to CAT-14, BUD-03, BUD-13. `TransactionRulesTest` ported. Lengths 280/281 and 40/41, including emoji. | pkg `Entity` |
| **3.4 Summary and filter** | `MonthSummary`, `TransactionFilter` | HOME-02 to HOME-06, HOME-14, ACT-02, ACT-03, ACT-05 to ACT-08, MON-11, CUR-05. `FinanceRulesTest` ported. | pkg `Summary` |
| **3.5 Budget progress** | `BudgetProgress` | BUD-05 to BUD-10, MON-11. Exactly 100%, 0 of 0, zero budget, near-`Int64.max` values. | pkg `Budget` |
| **3.6 CSV** | `TransactionCSV` | CSV-02 to CSV-11. `TransactionCsvTest` strings ported unchanged; PKR and KWD decimals; CR; a cell starting with `=`. | pkg `CSV` |
| **3.7 Repositories** | `LedgerStore` extensions, `Mapping`, seeding | DB-03 to DB-05, DB-07, DB-09, CAT-03, CAT-08 to CAT-10, CAT-12, CAT-13, CAT-17, TXN-10, TXN-14, BUD-01, BUD-02, BUD-20, ACT-08. `LedgerRepositoryTest` and `MapperTest` ported. Two concurrent inserts of the same budget give one success and one `duplicateBudget`. A renamed built-in keeps its name after reopening. | pkg `Repository` |
| **3.8 Services** | `TransactionService`, `CategoryService`, `BudgetService` | TXN-06, TXN-11, TXN-12, TXN-14, CAT-04, BUD-02, BUD-22. `LedgerUseCaseTest` ported, run against the in-memory store. | pkg `Service` |
| **3.9 Migration** | Committed V1 fixture with known rows, test-only V2 and plan | DB-02. The fixture opens with the shipping plan and every value matches. The test V2 adds a field and keeps all rows. | pkg `Migration`; app target run on both simulators |

**Gate 3.** Full check. Review: each contract in architecture 4.5 has a test against the real store; no rule lives in the data layer alone; the V1 schema is final (last chance to change it without a migration).

## Phase 4: screens and workflows

| Task | Scope and files | Acceptance criteria | Check |
| --- | --- | --- | --- |
| **4.1 Presentation base** | `LoadState`, `LoadStateView`, `UserMessage`, amount and date formatters, `TransactionRow`, `CurrencyPicker` | MON-09, MON-10, DAT-02, DAT-04, ACT-10, HOME-13, ERR-01. Copy exists for every `LedgerError`. Formatters tested for en_US, de_DE, ar_EG and ur_PK, and with a non-Gregorian device calendar. | app `Presentation` |
| **4.2 Editor** | `Features/Editor/` | NAV-02, NAV-03, NAV-05, TXN-01 to TXN-09, TXN-13, TXN-15 to TXN-22, DAT-06, ERR-02. Two concurrent saves create one row. Two successive presentations share no state. | app `Editor` |
| **4.3 Activity** | `Features/Activity/` list, search, filters | ACT-01 to ACT-15, TXN-14 (row deleted elsewhere). A result for an old filter is dropped. | app `Activity` |
| **4.4 Export** | `ExportModel`, `CSVDocument`, menu | CSV-01, CSV-07 to CSV-09, CSV-12 to CSV-14, ACT-16. The filtered export equals the visible rows. | app `Export`; manual save to Files on both simulators |
| **4.5 Home** | `Features/Home/` | HOME-01 to HOME-14. Rapid month taps end on the right month. | app `Home` |
| **4.6 Categories** | `Features/Categories/` list and form | CAT-01, CAT-02, CAT-04 to CAT-17, ERR-02. A failed save keeps the sheet and its input. | app `Categories` |
| **4.7 Budgets** | `Features/Budgets/` list and form | BUD-01, BUD-04, BUD-06, BUD-11 to BUD-21, ERR-02 | app `Budgets` |
| **4.8 Settings** | `Features/Settings/` | SET-01 to SET-03, APP-02 (wording). Dark to System follows the device on both simulators. | app `Settings`; manual |
| **4.9 Restoration** | `@SceneStorage` wiring | NAV-04, HOME-12, ACT-13, BUD-04, DAT-05. Invalid stored values are ignored. | app `Restore`; ui relaunch test |
| **4.10 Workflows** | `PocketLedgerUITests/` | Create, edit and delete a transaction; two currencies stay separate on Home; search and filter; custom category created, blocked from deletion, then deleted; budget goes over; theme persists across relaunch; export sheet opens and cancels. | ui |

4.1 comes first. 4.2 comes before 4.3 and 4.5; the rest are independent.

**Gate 4.** Full check. Review: walk through the parity table on a simulator; view and view-model size; no copy outside the String Catalog; no arithmetic in views.

## Phase 5: quality and release

| Task | Scope | Acceptance criteria | Check |
| --- | --- | --- | --- |
| **5.1 Accessibility** | All screens | `performAccessibilityAudit()` passes per tab in light and dark. Main workflows work with VoiceOver and at the largest text size. Contrast as in architecture 6.8. | ui `Accessibility`; manual notes |
| **5.2 Devices** | iPhone SE (3rd gen) and 16 Pro Max on 18.3; 13 mini, 17 and 17 Pro Max on 26.1 | THM-04. No clipped text or unreachable control in portrait or landscape; keyboard never hides Save or the focused field. | screenshots reviewed |
| **5.3 Performance** | 10,000 generated transactions | Home and Activity stay responsive with no main-thread stall over 100 ms. If filtering causes one, move it to a `@concurrent` function. Record the figures. | Instruments; app `Performance` |
| **5.4 Release assets** | App icon, accent colour, privacy manifest, release build | APP-03, APP-04. Archive for a generic device succeeds without warnings (unsigned unless a team is set). Launch arguments are absent from Release. | `xcodebuild archive … CODE_SIGNING_ALLOWED=NO` |
| **5.5 Documentation** | `README.md`, `docs/screenshots/`, `docs/release.md` | Every README claim checked against code. Release notes cover versioning, signing, schema freeze and the downgrade warning. ADR status set to accepted. Licence per Q5. | read-through; links |
| **5.6 Parity sign-off** | This plan's table | Every audit ID is marked done, or deviates as the audit says. | full, twice from a clean checkout |

**Gate 5.** All checks pass from a clean clone with zero warnings. The product owner approves the release.

## Parity traceability

Every audit ID, with the task that delivers it (and the task that shows it on screen).

| Audit IDs | Tasks |
| --- | --- |
| APP-01, APP-05 | 2.5 |
| APP-02 | 4.8 |
| APP-03 | 5.4 |
| APP-04 | 2.5, 5.4 |
| NAV-01 | 2.5 |
| NAV-02, NAV-03, NAV-05 | 4.2 |
| NAV-04 | 4.9 |
| HOME-01, HOME-07, HOME-08, HOME-09, HOME-10, HOME-11 | 4.5 |
| HOME-02, HOME-03, HOME-04, HOME-06, HOME-14 | 3.4, 4.5 |
| HOME-05 | 2.4, 3.4, 4.5 |
| HOME-12 | 4.5, 4.9 |
| HOME-13 | 4.1, 4.5 |
| TXN-01, TXN-02, TXN-03, TXN-04, TXN-05, TXN-07, TXN-08, TXN-13, TXN-15, TXN-16, TXN-17, TXN-18, TXN-19, TXN-20, TXN-21, TXN-22 | 4.2 |
| TXN-06 | 3.3, 3.8, 4.2 |
| TXN-09 | 3.3, 4.2 |
| TXN-10 | 3.3, 3.7 |
| TXN-11 | 2.2, 3.8 |
| TXN-12 | 3.8 |
| TXN-14 | 3.7, 3.8, 4.3 |
| TXN-23 | 2.2 |
| ACT-01, ACT-04, ACT-09, ACT-11, ACT-12, ACT-14, ACT-15 | 4.3 |
| ACT-02, ACT-03, ACT-05, ACT-06, ACT-07 | 3.4, 4.3 |
| ACT-08 | 3.4, 3.7, 4.3 |
| ACT-10 | 4.1, 4.3 |
| ACT-13 | 4.3, 4.9 |
| ACT-16 | 4.4 |
| CAT-01, CAT-05, CAT-06, CAT-07, CAT-14 | 3.3, 4.6 |
| CAT-02, CAT-11, CAT-15, CAT-16 | 4.6 |
| CAT-03 | 3.7 |
| CAT-04 | 3.8, 4.6 |
| CAT-08, CAT-09, CAT-10, CAT-12, CAT-13 | 3.3, 3.7, 4.6 |
| CAT-17 | 3.7, 4.6 |
| BUD-01, BUD-20 | 3.7, 4.7 |
| BUD-02 | 3.7, 3.8 |
| BUD-03 | 3.3 |
| BUD-04 | 4.7, 4.9 |
| BUD-05, BUD-07, BUD-08, BUD-09, BUD-10 | 3.5 |
| BUD-06 | 3.5, 4.7 |
| BUD-11, BUD-14, BUD-15, BUD-16, BUD-17, BUD-18, BUD-19, BUD-21 | 4.7 |
| BUD-12 | 2.4, 4.7 |
| BUD-13 | 3.3, 4.7 |
| BUD-22 | 3.8 |
| MON-01, MON-02, MON-03 | 3.1 |
| MON-04, MON-05, MON-06, MON-07, MON-08 | 3.2 |
| MON-09 | 3.2, 4.1 |
| MON-10 | 4.1 |
| MON-11 | 3.4, 3.5 |
| CUR-01, CUR-02, CUR-03, CUR-04 | 3.1 |
| CUR-05 | 3.1, 3.4 |
| DAT-01, DAT-03 | 2.2 |
| DAT-02 | 2.2, 4.1 |
| DAT-04 | 4.1 |
| DAT-05 | 2.5, 4.9 |
| DAT-06 | 4.2 |
| CSV-01, CSV-12, CSV-13, CSV-14 | 4.4 |
| CSV-02, CSV-03, CSV-04, CSV-05, CSV-06, CSV-10, CSV-11 | 3.6 |
| CSV-07, CSV-08, CSV-09 | 3.6, 4.4 |
| DB-01, DB-06, DB-08 | 2.3 |
| DB-02 | 3.9 |
| DB-03, DB-04, DB-05, DB-07, DB-09 | 3.7 |
| DB-10 | 2.3, 2.5 |
| SET-01 | 2.5, 4.8 |
| SET-02, SET-03 | 4.8 |
| SET-04 | 2.5 |
| THM-01, THM-02, THM-03 | 2.4 |
| THM-04 | 5.2 |
| ERR-01 | 4.1 |
| ERR-02 | 4.2, 4.6, 4.7 |

## Risks

| Risk | Effect | Response |
| --- | --- | --- |
| The hand-written project does not open | Phase 2 blocked | 2.1 comes first; fallback is creating the project in Xcode |
| SwiftData behaves differently between iOS versions | Data errors on one version | Contract tests on 18.3 and 26.1 at each gate; no reliance on its constraints |
| SwiftData mapping is slow for large ledgers | Slow Activity screen | Runs off the main thread; Home reads one month; measured in 5.3 |
| V1 schema mistake found after release | A migration is needed early | Schema review at Gate 3; fixture tests |
| Intel Mac: slow simulators | Long feedback loop | `swift test` for most logic; one simulator per task, both at gates |
| `preferredColorScheme` does not return to System | Wrong appearance | Manual check in 4.8 on both versions |
| System file dialog is hard to automate | Export regression missed | Unit tests cover the bytes; the save is checked by hand in 4.4 |

## Open questions for the product owner

Work can start on the recommended defaults. Q1 is needed before distribution; Q2 before Gate 3.

| # | Question | Recommendation |
| --- | --- | --- |
| Q1 | Bundle identifier and signing team? Android's `com.example` id is a placeholder. | `com.imranishaq.pocketledger`, team left unset until distribution |
| Q2 | Should PKR, IDR and similar currencies accept two decimals, as ISO 4217 says, although Android devices probably allow none? | Yes. This fixes the meaning of stored amounts, so changing it after release needs a data migration. |
| Q3 | Should CSV export neutralise text that a spreadsheet could run as a formula? | No, keep files identical to Android |
| Q4 | Keep `USD` as the default currency, or use the device region's currency? | Keep `USD` for parity |
| Q5 | Which licence for the public repository? Android has none. | Add none until decided; all rights are then reserved |
| Q6 | App icon: supply artwork, or approve a simple original one in phase 5? | Simple original icon, submitted for approval |

## Deviations recorded at sign-off

| Audit ID | What differs |
| --- | --- |
| CAT-16 | An empty category list shows empty sections rather than a failed state. Built-ins cannot be deleted, so it cannot be reached. |
| TXN-07 | Date pickers start in 1583, because Foundation shows earlier dates in the Julian calendar. |
| MON-10 | Negative amounts always use the minus sign U+2212, whatever the locale. |
