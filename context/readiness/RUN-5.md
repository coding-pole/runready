# Onboarding answers become a validated profile

## Outcome

The answers of the onboarding interview (goal, workouts per week, available days) are held as one validated domain value that the rest of the app can rely on.

## Scope

A Sendable `OnboardingProfile` value in the Domain target with validation (workouts per week within the available days, at least one available day, a known goal), typed errors, and Swift Testing tests. No UI, no storage, no HealthKit.

## Exclusions

* No SwiftUI view, no onboarding screen.
* No persistence (SwiftData) and no HealthKit access.
* No weekly availability interview (a separate capability).

## Acceptance Criteria

* **AC-1** An onboarding profile with a known goal, at least one available day and a number of workouts per week not greater than the number of available days is created and exposes those three values *(verify: test)*
* **AC-2** A profile with no available day is refused with a typed error naming the missing days *(verify: test)*
* **AC-3** A profile that asks for more workouts per week than it has available days is refused with a typed error naming the mismatch *(verify: test)*
* **AC-4** A profile with zero workouts per week is refused with a typed error *(verify: test)*
* **AC-5** The `OnboardingProfile` type lives in the Domain target, imports only Foundation, and the package check `xcrun swift test --package-path Packages/RunReadyKit` passes *(verify: test)*

## Technical Notes

Goal is a small closed set of options (for example a Swift enum); the PRD names the goal as part of the onboarding interview (FR-001). Follows architecture decisions D-1 and D-12 (typed errors per boundary). Source: releases/mvp.md#e-1, prd.md.

## Open Questions

None.

```cp-meta
epic: E-3
dependencies: []
doc_refs: ["releases/mvp.md#e-3"]
design_refs: []
light_candidate: false
```
