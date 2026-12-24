# Handover

Read this first. Open the other documents only for the task in hand.

Last updated: 24 December 2026.

## Where the project stands

| Phase | State |
| --- | --- |
| 1 Audit and architecture | Done, tag `phase-1` |
| 2 Foundation | Done, tag `phase-2` (tasks tagged `phase-2-task-2.1` to `2.5`) |
| 3 Domain and data | Done, tag `phase-3` (tasks tagged `phase-3-task-3.1` to `3.9`) |
| 4 Screens | Not started. **Next: task 4.1** |
| 5 Quality and release | Not started |

The app launches to five tabs with empty screens. The design gallery has been checked on an iOS 18.3 simulator in light, dark and the largest text size (`phase-2-design-review`). The owner approved this design direction on 24 December 2026.

## Start here

1. Task 4.1 in [implementation-plan.md](implementation-plan.md): `UserMessage` for every `LedgerError`, amount and date formatters, `TransactionRow`, `CurrencyPicker`. Build rows on `TitleAmountLayout`.
2. Then 4.2, the transaction editor. Show each screen on a simulator as it is built.

## Rules from the owner

- Native SwiftUI, Swift 6 with complete concurrency checking. Fix diagnostics, never suppress them. No third-party dependencies.
- The design must be polished, smooth and its own. The owner does not like the Android design, so do not copy its look. Behaviour still follows the audit.
- After each task: run its check, commit, add an annotated tag `phase-N-task-N.M`, push commit and tag. After a phase passes its gate, tag `phase-N`.
- Commits are authored by Muhammad Imran Ishaq, with no co-author lines or tool attribution anywhere.
- The Android repository is read-only reference. The iOS repository is public.

## Commands

```bash
swift test --package-path LedgerKit
```

```bash
xcodebuild test -project PocketLedger.xcodeproj -scheme PocketLedger -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.3.1'
```

```bash
xcodebuild test -project PocketLedger.xcodeproj -scheme PocketLedger -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.1'
```

```bash
swiftlint --strict
```

Last results:

- Phase 3 gate: full test plan on iOS 18.3 and 26.1 (98 tests in the plan's three unit bundles, plus the UI test) and lint passed. A Release simulator build passed before the gate review fixes.
- 84 package tests on macOS passed.

## Built so far

- `LedgerKit/Sources/LedgerDomain`: values, money, amount parsing, entities and rules, month summary, filter, budget progress, CSV, repository protocols, three services.
- `LedgerKit/Sources/LedgerData`: schema V1, `LedgerStore` with all three repositories and built-in seeding, V1 fixture and migration tests.
- `PocketLedger/App`: launch and recovery, composition root, tabs, `DayClock`, appearance.
- `PocketLedger/DesignSystem`: theme, category styles, shared components, debug gallery.
- `PocketLedger/Presentation`: `LoadState` and `UserMessage` only.

## Things that will catch you out

- Foundation calendars, ISO 8601 included, switch to Julian before October 1582. `LedgerDate` does its own Gregorian arithmetic. Date pickers and formatters (tasks 4.1, 4.2) still use Foundation, so very old dates would display differently unless the picker range is limited.
- The app target defaults to `MainActor`. Value types used off the main actor, or in test arguments, need `nonisolated`.
- In `LedgerStore`, capturing the `body` closure inside another closure fails concurrency checking. Keep `do`/`catch` directly in `read` and `write`.
- `PocketLedgerTests` does not link `LedgerData`. Get an in-memory store through `AppDependencies.open(LaunchOptions(usesInMemoryStore: true))`.
- `minimumScaleFactor` on its own shrinks text that has room; see `AmountText` for the `ViewThatFits` pattern.
- Command-line builds do not update `Localizable.xcstrings`. Add new keys by hand.
- `AppDependencies` still exposes only `changes` and `clock`: Phase 4 has to add the repositories and services.
- Creating two `ModelContainer`s at once crashes Core Data. Tests that build one directly must use `LedgerStore.opening`.
- `Tests/LedgerDataTests/Fixtures/ledger-v1.store` must not be regenerated once 0.1.0 has shipped.
- `CoreData: error` lines in package test output come from the corrupt-file test.
- `AppearanceModel` is owned by `PocketLedgerApp`, not `AppDependencies` as architecture 6.4 describes. Task 4.8 has to pass it to Settings.

## Carried over from the Phase 2 review

- Very large amounts may still truncate at accessibility text sizes. Rows with a title and an amount must use `TitleAmountLayout`.
- Launch: delay the spinner briefly and crossfade to the content.
- `DayClock` is not yet passed to any screen (Phase 4).
- The launch failure screen has no UI test.
- ADRs other than 0003 still say "proposed" (task 5.5).

## Open decisions

Work is proceeding on the recommended defaults in the plan's open questions.

- PKR, IDR and similar use two decimals (ISO 4217), as recommended. Changing this after release needs a data migration.
- Before distribution: signing team (bundle id is `com.imranishaq.pocketledger`) and licence.
- Phase 5: app icon approval.
