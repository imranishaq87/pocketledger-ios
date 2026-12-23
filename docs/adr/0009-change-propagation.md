# 0009. Change events instead of `@Query` or Combine

Status: proposed, 23 December 2026

## Context

Screens combine transactions, categories and budgets and must refresh after any write, as Room flows do on Android.

## Decision

The store exposes `changes() -> AsyncStream<Void>`, which yields once on subscription and after each commit, keeping only the newest pending event. View models re-read inside `.task`.

## Alternatives

- **`@Query`:** needs SwiftData in views and cannot express the domain calculations.
- **A stream per query:** several streams would have to be merged, which needs Combine or another package.
- **`ModelContext.didSave`:** exposes storage details, while the store already knows when it has committed.
- **`Observations`:** requires iOS 26.

## Consequences

One simple mechanism that is easy to test. Any write refreshes the visible screen even if unrelated, which is acceptable at this scale because hidden tabs do not observe.
