---
requirements_sha256: "sha256:48f60cb43d4e2320d6962847261db6ddb48fdc2f8d988d1442a435fe6d105e7a"
base_sha: "7dc0aebd8baef8464a3d0508f69c474bad3ff179"
research_sha256: null
ticket: "linear:RUN-5"
docs: {"context/product/prd.md": "sha256:84587991284c4d7989a1a04dc8b609085a354b3efa6959aa198b1ed7b35af97c", "context/product/releases/mvp.md": "sha256:98afc6d53cb5e2e823b3aafc1aa9c189c0224b12db83537a574441e4d578dcca"}
plan_revision: 1
---

# Plan for the onboarding profile

## Overview

The answers of the onboarding interview (goal, workouts per week, available days) become one validated, Sendable value, `OnboardingProfile`, in the Domain target. Nothing in the app validates them today. Nothing is rollout-sensitive: the new type has no caller yet.

## Current State Analysis

The Domain target has `Availability`, a set of weekday numbers (`Packages/RunReadyKit/Sources/Domain/Readiness/Availability.swift:3`), and `LocalDay` with `weekday(in:)` (`Packages/RunReadyKit/Sources/Domain/LocalDay.swift:21`). There is no type for the interview answers and no validation. Errors in this codebase are one typed enum per boundary with typed throws (architecture D-12).

## Desired End State

`OnboardingProfile` is built through a throwing initializer that refuses an empty set of available days, a weekday outside 1 to 7, zero workouts per week, and more workouts per week than available days. It exposes an `Availability` value so the existing readiness code can use it unchanged. It imports Foundation only (architecture D-1, D-2).

## What We're NOT Doing

- No SwiftUI view and no onboarding screen.
- No persistence (SwiftData) and no HealthKit access.
- No weekly availability interview (a separate capability).

## Implementation Approach

One test-first phase (P1, `tdd`). Weekdays use the `Calendar` weekday numbering that `Availability` and `LocalDay.weekday(in:)` already use. The goal is a closed enum; the PRD names a goal as part of the interview (FR-001) but gives no list, so the plan adopts a provisional set (see Technical Assumptions). Validation order: available days not empty, every weekday in 1 to 7, workouts per week at least 1, workouts per week not above the number of available days.

## Scope

```yaml
allowed: ["Packages/RunReadyKit/Sources/Domain/Onboarding/**", "Packages/RunReadyKit/Tests/DomainTests/OnboardingProfileTests.swift"]
requires_approval: ["Packages/RunReadyKit/Package.swift", "project.yml"]
prohibited: ["RunReady/**", "RunReadyWatch/**", "Packages/RunReadyKit/Sources/Data/**", "Packages/RunReadyKit/Sources/DemoData/**", "Packages/RunReadyKit/Sources/Domain/Readiness/**", "Packages/RunReadyKit/Sources/Domain/Recommendation/**", ".swiftlint.yml"]
```

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit` | A valid profile is created and exposes goal, workouts per week and available days |
| AC-2 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit` | No available day throws the typed error for missing days |
| AC-3 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit` | More workouts than available days throws the typed mismatch error with both numbers |
| AC-4 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit` | Zero workouts per week throws the typed error |
| AC-5 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit` | The type lives in Domain, imports only Foundation, and the whole package check passes |

## Phase 1: OnboardingProfile and its validation

Skill: tdd

Write `OnboardingProfileTests` first, so the targeted run is red before any production code, then add the Domain code until it is green.

**File**: `Packages/RunReadyKit/Tests/DomainTests/OnboardingProfileTests.swift`
**Intent**: Swift Testing tests for the five acceptance criteria: a valid profile, no available day, more workouts than available days, zero workouts, and a weekday outside 1 to 7.
**Contract**: tests construct `OnboardingProfile(goal:workoutsPerWeek:availableWeekdays:)` and compare thrown `OnboardingProfileError` values.

**File**: `Packages/RunReadyKit/Sources/Domain/Onboarding/OnboardingGoal.swift`
**Intent**: A closed `String`-backed, `Sendable`, `Codable`, `CaseIterable` enum of the provisional goals.
**Contract**: `public enum OnboardingGoal: String, Sendable, Codable, CaseIterable, Equatable`.

**File**: `Packages/RunReadyKit/Sources/Domain/Onboarding/OnboardingProfileError.swift`
**Intent**: The typed error of this boundary (architecture D-12).
**Contract**: `public enum OnboardingProfileError: Error, Sendable, Equatable` with `noAvailableDays`, `invalidWeekday(Int)`, `noWorkoutsPerWeek` and `moreWorkoutsThanAvailableDays(workoutsPerWeek: Int, availableDays: Int)`.

**File**: `Packages/RunReadyKit/Sources/Domain/Onboarding/OnboardingProfile.swift`
**Intent**: The validated value. A throwing initializer checks the rules in this order: available days not empty, every weekday in 1 to 7, workouts per week at least 1, workouts per week not above the number of available days. It exposes `availability` as the existing `Availability` type.
**Contract**: `public struct OnboardingProfile: Sendable, Equatable` with `init(goal: OnboardingGoal, workoutsPerWeek: Int, availableWeekdays: Set<Int>) throws(OnboardingProfileError)`, read-only properties `goal`, `workoutsPerWeek`, `availableWeekdays`, and `var availability: Availability`. Imports Foundation only.

#### Automated Verification

- The targeted test for the new file goes red first and green after: `sh -c 'm=$(basename "$(dirname "$1")"); xcrun swift test --package-path Packages/RunReadyKit --filter "^$m\."' _ Packages/RunReadyKit/Tests/DomainTests/OnboardingProfileTests.swift`.
- The whole package check passes with `xcrun swift test --package-path Packages/RunReadyKit`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Testing Strategy

Test-first at the Domain boundary: one test per acceptance criterion plus the out-of-range weekday, asserting the exact typed error. No test touches the clock, storage or the network. The whole package check proves nothing else regressed.

## Technical Assumptions

- Goal values are a provisional closed set until the product owner states them: `generalFitness`, `raceTraining`, `returnToRunning`. The PRD names the goal but lists no values. Changing the set later is a one-file change. Risk: low.
- Weekday numbers follow `Calendar.component(.weekday, ...)` (1 to 7), as the existing `Availability` and `LocalDay.weekday(in:)` do.
- "Workouts per week within the available days" is read as workouts per week not above the number of available days (one workout per available day at most).

## Rollout and Rollback

Not applicable: the new type has no caller, so nothing changes at runtime. Rollback is reverting the pull request.

## References

- Frozen requirements: `context/changes/run-5-onboarding-answers-become-a-validated-profile/handoff/requirements.md` (ticket `linear:RUN-5`), `context/product/releases/mvp.md` epic E-1, `context/product/prd.md` (FR-001).
- `context/tech/architecture.md` (D-1, D-12), `Packages/RunReadyKit/Sources/Domain/Readiness/Availability.swift`, `Packages/RunReadyKit/Sources/Domain/LocalDay.swift`.

## Progress

### Phase 1: OnboardingProfile and its validation

#### Automated

- [x] 1.1 Targeted OnboardingProfileTests go red, then green — 532cb28
- [x] 1.2 Whole package check passes — 532cb28
- [x] 1.3 Lint and format pass — 532cb28
