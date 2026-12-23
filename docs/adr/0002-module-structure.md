# 0002. App target plus one local package

Status: proposed, 23 December 2026

## Context

The domain must stay independent of SwiftUI and SwiftData. Android uses four Gradle modules.

## Decision

One local package, `LedgerKit`, with targets `LedgerDomain` and `LedgerData`. Features, presentation and design system are folders in the app target.

## Alternatives

- **Everything in the app target:** the boundaries would be convention only, every test would need a simulator, and pure logic would inherit main-actor default isolation.
- **A package per feature or for the design system:** more manifests and `public` annotations, with a single consumer.

## Consequences

The compiler enforces the main boundaries, and domain and data tests run on macOS in seconds. The cost is `public` on package API. SwiftLint covers the remaining rule: features must not import `LedgerData` or SwiftData.
