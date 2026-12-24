# 0004. Integer money with an embedded ISO 4217 table

Status: accepted, 24 December 2026

## Context

A stored integer has a meaning only together with the currency's number of decimals. Android asks the platform, which gives different answers in JVM tests and on devices. Foundation has the same problem: it reports 0 decimals for PKR, IDR and LBP where ISO says 2, and HUF is 0 on macOS 26.7 but 2 on the iOS 18.3 and 26.1 simulators. If an OS update changed a value, every stored amount in that currency would appear 100 times larger or smaller.

## Decision

Store `Int64` minor units and an ISO code. Decimals and valid codes come from a constant table of 155 active ISO 4217 currencies in `LedgerDomain`. The decimals match JDK 21, which the Android unit tests run on. All arithmetic is overflow-checked. Formatting always passes the table's precision.

## Alternatives

- **Foundation or ICU decimals:** unstable, as above.
- **`Decimal` storage:** allows amounts finer than the currency and needs rounding rules; the requirement is integer minor units.
- **Storing the decimals on each row:** also safe, but redundant while the table never re-scales an entry.

## Consequences

Behaviour is identical on every OS version and in every test. The table needs an occasional manual addition. Users of PKR, IDR and similar currencies can enter two decimals, which Android devices probably refuse (CUR-03). Retired currencies and arbitrary codes are rejected.
