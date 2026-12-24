# 0008. Versioned schema with real store fixtures

Status: accepted, 24 December 2026

## Context

iOS has no earlier releases, so Room's versions 1 to 3 are not relevant history. Later versions must never lose data.

## Decision

Start at `LedgerSchemaV1` with all three entities and an explicit, empty migration plan. V1 is frozen at the first release. Each later version adds a schema, a stage, a store file made by the previous release, and a test that migrates the file and compares every value. Custom migrations copy the store files first. If opening fails, show a recovery screen and leave the file alone.

## Alternatives

- **Reproducing Room's history:** migrations that no device would ever run.
- **Unversioned models with automatic migration:** works until the first change it cannot infer, and by then shipped stores have no version to migrate from.
- **Deleting the store on failure:** unacceptable for financial records.

## Consequences

Phase 3 commits a V1 fixture and proves the mechanism with a test-only V2; a custom stage that kept its rows was probed on both simulators. Opening a newer store with older code does not fail, so builds must not be downgraded over newer data.
