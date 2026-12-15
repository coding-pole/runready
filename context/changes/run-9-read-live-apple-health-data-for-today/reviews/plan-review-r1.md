<!-- PLAN-REVIEW-REPORT -->
# Review of the live Apple Health data for Today plan

- **Plan**: context/changes/run-9-read-live-apple-health-data-for-today/plan.md
- **Plan sha256**: sha256:108d2382313549d1d056258bc52544ba910edf9ee53c45fbbbb261d1665b38be
- **Plan revision**: 1
- **Review round**: r1
- **Requirements sha256**: sha256:0b32b6cf3c10be90f306687abed4a6859d950694832e3c450d217d53f5fa19f6
- **Base**: 86c26f297c39b5e21843e669a21ab33a6bf4705e
- **Previous review**: none
- **Attempt**: plan-review-plan-review-a1
- **Mode**: Deep
- **Date**: 2026-12-14
- **Verdict**: REVISE
- **Findings**: 0 critical 2 warnings 3 observations
- **Blocking**: F1, F2

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | WARNING | F1: de-duplicating workouts by Health workout ID does not satisfy AC-9, because two copies of one run in HealthKit carry different IDs. |
| Lean Execution | PASS | Four phases, all tied to an AC; no "while we're here" additions. |
| Architectural Fitness | PASS | Layering, typed throws, dependency keys and the prohibited paths follow AGENTS.md. F4 is only a note on `#if` and the entitlement route. |
| Blind Spots | PASS | Read-denial ambiguity, empty history and failure/retry are covered. F5 lists two tie cases as an observation. |
| Plan Completeness | WARNING | F2: non-DEBUG builds have no defined planned workout. F3: P4 cannot build new files without `xcodegen generate`, and the project.yml change has no build check until P4. |

## Grounding

Grounding: 9/9 paths ✓, 12/12 symbols ✓, brief↔plan ✓

Paths checked at base `86c26f2`: `Packages/RunReadyKit/Sources/Data/Dependencies/UnavailableRecoveryInputsRepository.swift:5`, `.../Data/Dependencies/RecoveryInputsRepositoryKey.swift:4`, `.../Domain/Today/LoadTodayRecommendation.swift:3`, `.../Domain/Today/RecoveryInputsRepository.swift`, `.../Domain/DomainError.swift`, `RunReady/RunReadyApp.swift:15`, `RunReady/Navigation/AppRouter.swift`, `RunReady/Features/Today/TodayViewModel.swift`, `RunReady/Composition/A11yID.swift`. The M11 advisory paths (HealthReadings, assembler, tests, HealthAccess view and others) are new files created on purpose.

Symbols checked: `RecoveryHistory` (four `[SignalSample]` series, `Domain/Readiness/RecoveryHistory.swift`), `SignalSample` (`day`, `recordedAt`, `value`), `DailySeries.reduce` (last HRV/RHR sample per day by `recordedAt`, sums sleep and load), `CompletenessCheck.check`, `PersonalBaseline.compute` and its 14-day minimum, `RecommendationInputs` (non-optional `plannedWorkout`), `PlannedWorkout`, `DomainError.inputsUnavailable`, `AppClock` key, `LoadTodayRecommendation`, `TodayViewModel.State` (`failed`, `incompleteData`), project.yml (no entitlements and no Info.plist usage keys yet). Test dependencies: `DataTests` links `Data`, `Domain` and Dependencies only (`Package.swift`), and `ManualClock` is in `DataTests`, not `RunReadyTests`.

Deep verification (done inline): the riskiest claims were that the assembler can emit the existing `RecoveryHistory` for AC-7, AC-9 and AC-10 (it can: the 14-day check counts distinct days per signal through `DailySeries.reduce`), that `RecommendationInputs` can be built without a planned workout (it cannot, F2), and that Workout ID de-duplication gives AC-9 (it does not, F1). Blast radius: `RecoveryInputsRepositoryKey.liveValue` is read only by `TodayViewModel`; `Domain/Readiness/**` and `Domain/Recommendation/**` are prohibited and the plan needs no change in them.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation. |
| M2 | pass | No (UI) criteria, so no ui-qa rows. |
| M3 | pass | Automated mappings run in their step. |
| M4 | pass | AC-12 is named in P4. |
| M5 | pass | Every File path is inside scope. |
| M6 | skipped | First review round. |
| M7 | pass | Ticket and document pins match the snapshot. |
| M8 | pass | Every step has a runnable check and pending Progress. |
| M9 | pass | plan-brief.md exists. |
| M10 | pass | All four exclusions appear under What We're NOT Doing. |
| M11 | advisory | Ten paths do not exist at base; all are new files the plan creates. No wrong paths to existing code. |
| M12 | pass | NFR-1 and NFR-2 are cited in Technical Assumptions. |

## Prior Findings

None — first review round.

## Findings

### F1 — Workout de-duplication by ID does not deliver AC-9

- **Severity**: WARNING
- **Impact**: MEDIUM — the approver must choose a duplicate rule before P1 tests are written; a wrong rule double-counts load on real devices while the tests pass.
- **Dimension**: End-State Alignment
- **Location**: Implementation Approach and Phase 1 (`RecoveryHistoryAssembler`, `RecoveryHistoryAssemblerTests`)
- **AC**: AC-9
- **Detail**: The plan de-duplicates "by Health workout ID" and maps AC-9 to "two copies of one workout ID contribute 30 minutes". The AC speaks of two copies of the same run. In HealthKit, copies of one run (Watch plus iPhone app, or a third-party source) are separate `HKWorkout` objects with distinct UUIDs, so ID-based de-duplication never merges them, and a test with a shared ID proves nothing about real data. The plan names no rule for same start time, overlap or source.
- **Fix**: Decide the duplicate rule in the plan, for example workouts of the same start day whose intervals overlap by more than half the shorter one count once (keeping the longer), with the test using two different IDs over the same 30 minutes. Keep the ID check as a secondary guard.
- **Decision**: PENDING

### F2 — No planned workout is defined for non-DEBUG builds

- **Severity**: WARNING
- **Impact**: MEDIUM — the approver must decide what Release and TestFlight builds do before implementation, or P2 and P4 will guess.
- **Dimension**: Plan Completeness
- **Location**: Technical Assumptions (test-session workout), Phase 2 (`AssembleRecoveryInputs`), Phase 3 (`LiveRecoveryInputsRepository`)
- **AC**: AC-2
- **Detail**: `AssembleRecoveryInputs` takes a `PlannedWorkout` through `init`, and `RecommendationInputs.plannedWorkout` is not optional (`Domain/Recommendation/RecommendationInputs.swift:5`); the plan also forbids changing `Domain/Recommendation/**`. The workout is compiled only under `#if DEBUG`, and the plan says Release builds "show no live workout". It never says what the live repository returns or what Today shows then (a throw mapped to `failed`, an empty state, or a compile-time gap). Today's flow always carries a workout through `LoadTodayRecommendation` (`Domain/Today/LoadTodayRecommendation.swift:25`). Which build AC-12 runs on is also unstated.
- **Fix**: State the Release behavior as a decision (for example a clear "no plan yet" state or the same fixed session, labeled), say which state AC-12 is checked on, and add one test or preview for it.
- **Decision**: PENDING

### F3 — P4 check needs project regeneration, and the project.yml change has no early build check

- **Severity**: OBSERVATION
- **Impact**: LOW — a runner or implementer ordering note that should not hold up approval.
- **Dimension**: Plan Completeness
- **Location**: Phase 3 (`project.yml`, `RunReady/RunReady.entitlements`) and Phase 4 Automated Verification
- **Detail**: New files under `RunReady/Features` and `RunReadyTests` only enter the generated project after `xcodegen generate` (profile `bootstrap`), and P4's check does not say so. The HealthKit entitlement and `NSHealthShareUsageDescription` are added in P3, whose checks are package tests only, so a bad entitlement or key surfaces first in P4. AGENTS.md also says `project.yml` is the only place entitlements are defined, while the plan lists a hand-written entitlements file as well.
- **Fix**: Define the entitlement through `project.yml` (`entitlements:` or `CODE_SIGN_ENTITLEMENTS`) and add `xcodegen generate` plus an iOS build to P3's checks.
- **Decision**: PENDING

### F4 — HealthKit code compiled for the macOS package test run

- **Severity**: OBSERVATION
- **Impact**: LOW — a compile risk for P3, solvable by the implementer.
- **Dimension**: Architectural Fitness
- **Location**: Phase 3 (`LiveHealthDataRepository`, `HealthAuthorizationTests`)
- **AC**: AC-8
- **Detail**: The package declares macOS 27 (`Package.swift:6`) and `swift test` runs there, while the plan guards with `#if canImport(HealthKit)` and AGENTS.md specifies `#if os(iOS)` for iOS-only Data code. AC-8 asserts the exact `HKObjectType` read set, so the tests also need HealthKit types on macOS.
- **Fix**: Keep the type set in an adapter-independent constant that tests can compare without a running store, and pick one guard form, noting which the macOS test run needs.
- **Decision**: PENDING

### F5 — Two tie cases left undecided

- **Severity**: OBSERVATION
- **Impact**: LOW — small behavior choices, not approval blockers.
- **Dimension**: Blind Spots
- **Location**: Phase 1 (`RecoveryHistoryAssembler`) and Phase 2 (`HealthDataError`)
- **Detail**: Several HRV or resting heart rate samples on one day are reduced by `DailySeries.reduce` to the last by `recordedAt` (`Domain/Readiness/DailySeries.swift`); the plan does not say whether that is intended for HRV. `HealthDataError.unavailable` (for example `HKHealthStore.isHealthDataAvailable()` false) has no mapping to a Today state; only `readFailed` is mapped to `healthReadFailed`.
- **Fix**: Add one line in Technical Assumptions for each: the per-day sample rule, and that `unavailable` maps to `failed` or to the Health access guidance.
- **Decision**: PENDING
