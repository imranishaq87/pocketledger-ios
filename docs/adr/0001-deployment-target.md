# 0001. Deployment target: iOS 18.0, iPhone only

Status: accepted, 24 December 2026

## Context

The app needs SwiftData, Observation and strict concurrency. The build machine has iOS 18.3 and 26.1 simulators.

## Decision

Deploy to iOS 18.0. iPhone only, portrait and landscape.

## Alternatives

- **iOS 17:** no `#Index`, `Int128`, `Mutex` or `Tab`, and no simulator installed to test the floor.
- **iOS 26:** newer SwiftUI, but it excludes every device still on 18 and nothing in the app needs it.
- **iPad as well:** Android has no tablet layout beyond a width cap, and it would double layout testing.

## Consequences

The floor is tested on 18.3.1; 18.0 to 18.2 are not covered locally. APIs newer than 18.0 need an availability check, so none are used: for example the `receipt.fill` symbol requires 18.2. Adding iPad later means changing one setting and doing layout work.
