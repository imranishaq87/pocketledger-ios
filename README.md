# PocketLedger for iOS

A personal ledger for iPhone: record income and expenses, set monthly budgets and see where the money went. Data is stored on the device, and is included in the device's normal backups. There is no account, sync or analytics.

| Home, light | Home, dark | Activity |
| --- | --- | --- |
| ![Home in light appearance](docs/screenshots/home-light.png) | ![Home in dark appearance](docs/screenshots/home-dark.png) | ![Activity list](docs/screenshots/activity.png) |

| Budgets | Categories | Editor |
| --- | --- | --- |
| ![Budgets for a month](docs/screenshots/budgets.png) | ![Category list](docs/screenshots/categories.png) | ![Transaction editor](docs/screenshots/editor.png) |

## Features

- **Home:** monthly balance, income and expenses, spending by category and the five most recent transactions.
- **Activity:** all transactions by day, with text search and filters for type, category and date range.
- **Budgets:** a monthly limit per expense category, showing what is spent and what is left or over.
- **Categories:** six built-in categories, plus your own with a choice of eight icons and eight colours.
- **Currencies:** 155 ISO 4217 currencies. Amounts are stored as integers, and totals in different currencies are never combined or converted.
- **CSV export:** everything, or the current filtered view. There is no import.
- **Appearance:** system, light or dark.

The interface is in English. It runs on iPhone only, in portrait and landscape.

## Requirements

- iOS 18.0 or later
- Xcode 26 or later (developed with Xcode 26.1)
- Optional: [SwiftLint](https://github.com/realm/SwiftLint)

There are no third-party package dependencies.

## Build and run

Open `PocketLedger.xcodeproj`, choose the `PocketLedger` scheme and an iPhone simulator, and run.

To run on a device, create `Config/Signing.local.xcconfig` (ignored by git):

```
DEVELOPMENT_TEAM = YOUR_TEAM_ID
```

## Tests

Domain and data tests, on the Mac (macOS 15 or later):

```bash
swift test --package-path LedgerKit
```

All tests, including app and UI tests, on a simulator:

```bash
xcodebuild test -project PocketLedger.xcodeproj -scheme PocketLedger \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.1'
```

Use any installed iPhone simulator. Lint:

```bash
swiftlint --strict
```

## Project layout

| Path | Contents |
| --- | --- |
| `LedgerKit/Sources/LedgerDomain` | Values, rules, services and CSV. Foundation only. |
| `LedgerKit/Sources/LedgerData` | SwiftData store and migration plan |
| `PocketLedger` | SwiftUI app |
| `PocketLedgerTests`, `PocketLedgerUITests` | App and UI tests |
| `Config` | All build settings |

The app is written in Swift 6 with SwiftUI, Observation and SwiftData.

## Documentation

- [Architecture](docs/architecture.md) and [decision records](docs/adr/)
- [Behaviour specification](docs/android-audit.md)
- [Release notes for maintainers](docs/release.md)

## Licence

No licence has been chosen yet. All rights are reserved.
