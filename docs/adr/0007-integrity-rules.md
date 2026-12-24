# 0007. Integrity enforced by the store, not by SwiftData constraints

Status: accepted, 24 December 2026

## Context

Room enforces unique budgets and restricts deletion of used categories. The SwiftData equivalents were probed on iOS 18.3, iOS 26.1 and macOS 26.7.

## Decision

Use neither `#Unique` nor relationships. Records hold scalar ids. `LedgerStore` checks existence, uniqueness, type and references in the same non-suspending write that makes the change.

## Alternatives

- **`#Unique`:** inserting a duplicate silently replaced the existing row, and an update that collided silently removed one. For financial data a visible duplicate is safer than a silent loss.
- **`@Relationship(deleteRule: .deny)`:** the save succeeded, deleted the category and cleared the reference on its transaction.
- **Both as a second line of defence:** they do not fail, they destroy data, so they are not a defence.

## Consequences

All writes must go through `LedgerStore`, which module privacy guarantees. The rules need thorough contract tests, since nothing beneath them will catch a mistake. If a future SwiftData release fixes these behaviours, this can be revisited.
