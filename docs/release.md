# Release

## Versioning

Both numbers are set in `Config/Base.xcconfig`:

| Setting | Meaning | Rule |
| --- | --- | --- |
| `MARKETING_VERSION` | Version shown in Settings, now `0.1.0` | Semantic versioning |
| `CURRENT_PROJECT_VERSION` | Build number, now `1` | Increase for every build that is distributed |

Tag each release `vMAJOR.MINOR.PATCH`. The store schema has its own version, which changes only with the schema.

## Signing

- Bundle identifier: `com.imranishaq.pocketledger`.
- No development team is set in the repository. Simulator builds need none.
- For device and distribution builds, create `Config/Signing.local.xcconfig` (ignored by git):

```
DEVELOPMENT_TEAM = YOUR_TEAM_ID
```

Signing style is automatic. Do not commit the team file, certificates or profiles.

## Before a release

1. Set the version and build number.
2. Run the package tests, the full test plan on iOS 18.3 and 26.1 simulators, and `swiftlint --strict` (see [architecture.md](architecture.md), section 7).
3. Check that the app icon is present in `Assets.xcassets`.
4. Archive. Without a team, this checks the release build but produces an unsigned archive that cannot be distributed:

```bash
xcodebuild archive -project PocketLedger.xcodeproj -scheme PocketLedger \
  -destination 'generic/platform=iOS' -archivePath build/PocketLedger.xcarchive \
  CODE_SIGNING_ALLOWED=NO
```

To distribute, set the team, omit `CODE_SIGNING_ALLOWED=NO` and export from the Xcode Organizer.

The privacy manifest is `PocketLedger/Resources/PrivacyInfo.xcprivacy`. The build settings declare no non-exempt encryption. Review both if the app gains networking or new system APIs.

## Schema freeze

`LedgerSchemaV1` (1.0.0) may change until 0.1.0 ships. From then on it is frozen, and so is `LedgerKit/Tests/LedgerDataTests/Fixtures/ledger-v1.store`: never regenerate it. Currency decimal places are part of the stored data, so a currency is never removed or re-scaled.

## Migration steps

For every schema change after 0.1.0 (see [architecture.md](architecture.md), section 5.4):

1. Before changing code, produce a store file with the previous release and add it under `Tests/LedgerDataTests/Fixtures/`.
2. Add a complete `LedgerSchemaVN` with the same model class names and a higher version identifier.
3. Add it to `LedgerMigrationPlan.schemas`, with a stage from the previous version.
4. Point the record type aliases and `LedgerStore.open` at the new schema.
5. Add a test that migrates the fixture and compares every value.
6. For the first real migration, and any custom stage, copy the store together with its `-wal` and `-shm` files before opening it. This is not implemented yet.
7. Run the migration tests on macOS and on both simulators.

Never delete or recreate a store that fails to open. The app shows a recovery screen and leaves the file alone.

## Downgrade warning

**Do not install an older build over a newer one.** An older schema can open a newer store without an error and may drop the newer data. To withdraw a bad release, ship a fix with a higher version number. Tell testers not to go back to an earlier build. CSV export cannot restore a ledger, because there is no import.

## Performance

Measured with 10,000 transactions on the iOS 18.3 simulator (Intel Mac, Debug build): the screen models' own work takes about 110 ms for a search (just over the 100 ms target), 45 ms to clear a filter and 10 ms to change month. List drawing is not included and has not been measured, nor has a Release build on a device. The first load takes about 2.4 s behind a spinner, off the main thread. To repeat:

```bash
TEST_RUNNER_PERFORMANCE=1 xcodebuild test -project PocketLedger.xcodeproj -scheme PocketLedger -destination "platform=iOS Simulator,name=iPhone 16" -only-testing:PocketLedgerTests/PerformanceTests
```
