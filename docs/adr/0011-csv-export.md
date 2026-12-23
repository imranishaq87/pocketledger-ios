# 0011. Reference CSV format with the native exporter

Status: proposed, 23 December 2026

## Context

Exports should match Android so that files from both platforms can be processed the same way.

## Decision

Reproduce the format byte for byte (CSV-02 to CSV-10) as a pure domain function, and save it with SwiftUI's `fileExporter`. Spreadsheet formulas are not neutralised by default.

## Alternatives

- **RFC 4180 line endings or a BOM:** may help some spreadsheet versions, but breaks equality with Android.
- **Prefixing cells that start with `=`, `+`, `-` or `@`:** protects someone opening a file from another person, but alters descriptions such as "-20% sale". All text here is typed by the device's owner.
- **Share sheet:** Android saves a document; `fileExporter` is the direct equivalent.

## Consequences

Exact-string tests are shared in substance with Android. Non-ASCII text may display wrongly in spreadsheet programs that assume a legacy encoding, as on Android. If the product owner wants neutralisation (Q3), it is one change in the cell function.
