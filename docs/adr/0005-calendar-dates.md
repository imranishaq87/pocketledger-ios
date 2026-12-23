# 0005. Calendar dates as value types with integer keys

Status: proposed, 23 December 2026

## Context

A transaction belongs to a day, not an instant. Storing a `Date` would move transactions across days and months when the user travels. Android uses `LocalDate` but computes today in UTC (DAT-03).

## Decision

`LedgerDate` and `YearMonth` are Gregorian value types without a zone, stored as `yyyymmdd` and `yyyymm` integers. Conversion to `Date` happens only at pickers and formatters, at noon in the device zone. Today comes from an injected clock using the device zone.

## Alternatives

- **`Date` at midnight UTC or local:** shifts with the zone, and local midnight does not always exist.
- **ISO strings, as in Room:** correct, but string range predicates depend on store collation.
- **`DateComponents`:** optional fields and no useful ordering.

## Consequences

Month boundaries are integer comparisons. Users of other calendars see Gregorian months, as on Android. Room's text dates differ in form only; no data is shared between the platforms.
