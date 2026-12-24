# Handover

Read this first. Open the other documents only for the task in hand.

Last updated: 24 December 2026.

## Where the project stands

| Phase | State |
| --- | --- |
| 1 Audit and architecture | Done, tag `phase-1` |
| 2 Foundation | Done, tag `phase-2` (tasks tagged `phase-2-task-2.1` to `2.5`) |
| 3 Domain and data | Done, tag `phase-3` (tasks tagged `phase-3-task-3.1` to `3.9`) |
| 4 Screens | Done, tag `phase-4` (tasks tagged `phase-4-task-4.1` to `4.10`). |
| 5 Quality and release | Done, tag `phase-5` (tasks tagged `phase-5-task-5.1` to `5.6`). The owner approved the app icon and release 0.1.0 (tag `v0.1.0`) on 24 December 2026 |

All screens are built. The owner approved the design direction on 24 December 2026.

## Start here

Release 0.1.0 is approved. Waiting on the owner before it can be distributed: an Apple signing team and a licence. See [release.md](release.md).

The version 1 store has now shipped as 0.1.0: never regenerate `ledger-v1.store`, and change the schema only through a new version.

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

- Phase 4 gate: the whole test plan (package, app and 7 UI tests) passed on iOS 18.3 and 26.1; lint clean; Release simulator build passed.
- Not done: a hand walkthrough of the parity table on an iOS 26 simulator, and a manual CSV save to Files there (both done on 18.3).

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
- Creating two `ModelContainer`s at once crashes Core Data. Tests that build one directly must use `LedgerStore.opening`.
- `Tests/LedgerDataTests/Fixtures/ledger-v1.store` must not be regenerated once 0.1.0 has shipped.
- On iOS 26 the keyboard's Done bar takes touches across the full width; UI tests must dismiss the keyboard before tapping below it.
- UI tests pass `-ApplePersistenceIgnoreState YES` so restored state from an earlier run cannot leak in.
- `CoreData: error` lines in package test output come from the corrupt-file test.
- `AppearanceModel` is owned by `PocketLedgerApp`, not `AppDependencies` as architecture 6.4 describes. Task 4.8 has to pass it to Settings.

## Known gaps

- ADR 0010 stays "proposed": view models take `AppDependencies` rather than single protocols.
- The launch failure screen has no UI test.
- Speed is measured only for the screen models in a Debug simulator build; search takes about 110 ms against a 100 ms target.
- Text size and clipping are checked from `ScreenTourTests` screenshots, not by the automated audit. VoiceOver has not been tried by hand.

## Open decisions

Work is proceeding on the recommended defaults in the plan's open questions.

- PKR, IDR and similar use two decimals (ISO 4217), as recommended. Changing this after release needs a data migration.
- Before distribution: signing team (bundle id is `com.imranishaq.pocketledger`) and licence.
