# 0006. SwiftData behind an actor with its own executor

Status: accepted, 24 December 2026

## Context

The product owner specified SwiftData. Models and contexts are not safe to share across actors, and database work should not block the interface.

## Decision

A single `LedgerStore` actor owns the `ModelContainer`, runs on a `DispatchSerialQueue` executor and uses a new `ModelContext` for each operation. Only domain values cross its boundary.

## Alternatives

- **`@ModelActor`:** in probes on iOS 18.3 and 26.1, work called from the main actor ran on the main thread and blocked it for the full 400 ms of the operation, even when the actor was created elsewhere.
- **Main-actor `mainContext` with `@Query`:** simplest, but blocks on large reads, ties views to storage, and makes cross-entity rules hard to test.
- **Plain actor on the shared pool:** also kept the main thread free, but puts blocking file access on the cooperative pool.
- **One actor per entity:** rules that span entities would no longer be atomic.

## Consequences

Rules that span entities are atomic because there is one serial writer and no suspension inside a write. A failed operation just discards its context. Every read maps rows to values: 10,000 rows took about 1.3 s on the iOS 18.3 simulator on this Intel Mac, off the main thread (measured again in task 5.3).
