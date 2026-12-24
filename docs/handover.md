# Handover

Read this first. Open the other documents only for the task in hand.

Last updated: 24 December 2026.

## Where the project stands

| Phase | State |
| --- | --- |
| 1 Audit and architecture | Done, tag `phase-1` |
| 2 Foundation | Done, tag `phase-2` (tasks tagged `phase-2-task-2.1` to `2.5`) |
| 3 Domain and data | Tasks 3.1 and 3.2 done (`phase-3-task-3.1`, `3.2`). **Next: 3.3** |
| 4 Screens | Not started |
| 5 Quality and release | Not started |

The app launches to five tabs with empty screens. The design gallery has been checked on an iOS 18.3 simulator in light, dark and the largest text size (`phase-2-design-review`). **The owner's verdict on the look is still to come.**

## Start here

1. Ask the owner what to change in the design, if they have not said. Debug builds show the gallery with the launch argument `-design-gallery`.
2. Task 3.3 in [implementation-plan.md](implementation-plan.md): entities, category rules and display order.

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

- Phase 2 gate: package tests, the full test plan on both simulators, lint and a Release simulator build passed.
- After the gate review fixes: app and UI tests on 18.3 and lint passed. Not re-run on 26.1.
- After the design fixes: app and UI tests on 18.3 passed.
- Task 3.2: 30 package tests on macOS and lint passed. Domain tasks 3.1 and 3.2 have not been run on a simulator.

## Built so far

- `LedgerKit/Sources/LedgerDomain`: identifiers, `LedgerDate`, `YearMonth`, `Timestamp`, `LedgerClock`, `LedgerError`, `LedgerChanges`, `Currency`, `Money`, `AmountParser`.
- `LedgerKit/Sources/LedgerData`: schema V1, empty migration plan, `LedgerStore` (open, `read`, `write`, change events). No repositories and no category seeding yet (task 3.7).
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

- **Settle before Gate 3:** PKR, IDR and similar use two decimals (ISO 4217). This is now in the currency table and fixes what stored amounts mean.
- Before distribution: signing team (bundle id is `com.imranishaq.pocketledger`) and licence.
- Phase 5: app icon approval.
