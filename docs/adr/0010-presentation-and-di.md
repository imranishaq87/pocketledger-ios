# 0010. Observable view models and initialiser injection

Status: proposed, 23 December 2026

## Context

MVVM with Observation and dependency injection is required, without third-party frameworks.

## Decision

`@Observable` main-actor view models that hold a `LoadState` and receive protocols and services through their initialisers. `AppDependencies`, built once at launch, creates them. Form view models live only as long as their sheet.

## Alternatives

- **A DI container or service locator:** hides dependencies and fails at run time.
- **Injecting through `EnvironmentValues`:** needs default values and cannot be used in a view model's initialiser.
- **Intent enums and a reducer, as on Android:** more ceremony than direct methods for screens this small.
- **One class per use case:** nine Android classes become three services.

## Consequences

Dependencies are visible and checked at compile time. Per-presentation form models avoid the Android defects TXN-18 and TXN-19. `AppDependencies` must stay a plain factory.
