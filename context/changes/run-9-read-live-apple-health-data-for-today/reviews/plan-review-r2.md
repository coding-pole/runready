<!-- PLAN-REVIEW-REPORT -->
# Review of the live Apple Health data for Today plan, revision 2

- **Plan**: context/changes/run-9-read-live-apple-health-data-for-today/plan.md
- **Plan sha256**: sha256:ca6cbff53c6b07520437ac1cd14b529fa1a8e5605e045446938175e5c2f924bb
- **Plan revision**: 2
- **Review round**: r2
- **Requirements sha256**: sha256:0b32b6cf3c10be90f306687abed4a6859d950694832e3c450d217d53f5fa19f6
- **Base**: 86c26f297c39b5e21843e669a21ab33a6bf4705e
- **Previous review**: reviews/plan-review-r1.md
- **Attempt**: plan-review-plan-review-a2
- **Mode**: Deep
- **Date**: 2026-12-14
- **Verdict**: SOUND
- **Findings**: 0 critical 0 warnings 2 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Every AC-1 to AC-12 maps to a phase and a check. AC-9 now uses an overlap rule with different IDs (P1, Acceptance Mapping). F7 notes AC-6 is checked only at the Domain level. |
| Lean Execution | PASS | Four phases, each tied to ACs. The `PlannedWorkoutSource` is needed because `RecommendationInputs.plannedWorkout` is non-optional. |
| Architectural Fitness | PASS | Pure Domain assembly, HealthKit only in Data behind `#if canImport(HealthKit)`, typed throws, dependency keys, prohibited paths untouched, entitlement through `project.yml`. |
| Blind Spots | PASS | Read-denial ambiguity, empty history, failure and retry, DEBUG-only plan and day rollover are covered. F6 lists one overlap tie case. |
| Plan Completeness | PASS | Each step names files, contracts and runnable checks. P3 now regenerates and builds, and P4 regenerates first. |

## Grounding

Grounding: 9/9 paths ✓, 9/9 symbols ✓, brief↔plan ✓

Paths checked at base `86c26f2`: `Packages/RunReadyKit/Sources/Data/Dependencies/UnavailableRecoveryInputsRepository.swift`, `.../Data/Dependencies/RecoveryInputsRepositoryKey.swift:5`, `.../Domain/Today/LoadTodayRecommendation.swift:3`, `.../Domain/Today/RecoveryInputsRepository.swift`, `.../Domain/DomainError.swift:4`, `RunReady/RunReadyApp.swift:15`, `RunReady/Navigation/AppRouter.swift`, `RunReady/Features/Today/TodayViewModel.swift`, `RunReady/Composition/A11yID.swift`. The M11 advisory paths are new files the plan creates on purpose (`Domain/Health` does not exist yet).

Symbols checked: `DailySeries.reduce` (last HRV and resting HR sample per day by `recordedAt`, sums sleep and load, drops exact duplicates), `RecoveryHistory`, `CompletenessCheck`, `RecommendationInputs`, `LoadTodayRecommendation`, `DomainError.inputsUnavailable` (only used by tests and `UnimplementedRecoveryInputsRepository`, so adding cases breaks no exhaustive switch), `TodayViewModel.State` (`failed`, `incompleteData`), `project.yml` (no entitlements or Health keys yet; the app target already links Domain, Data, DemoData and Dependencies). `ManualClock` exists only in `DataTests`, but `RunReadyTests` already has `DemoClock` and `TodayTestFakes.swift`.

Deep verification (inline): the riskiest claims were that the load sum in `DailySeries.reduce` suits the assembler's de-duplicated output (it does; the assembler emits one sample per surviving workout), that adding `DomainError` cases is safe (it is, no exhaustive switch exists), and that the project already links what P3 and P4 need (it does). Blast radius: `RecoveryInputsRepositoryKey.liveValue` is read only by `TodayViewModel`.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation. |
| M2 | pass | No (UI) criteria, so no ui-qa rows. |
| M3 | pass | Automated mappings run in their step. |
| M4 | pass | AC-12 is named in P4. |
| M5 | pass | Every File path is inside scope. |
| M6 | pass | Step IDs are stable against plan-history/plan-r1.md. |
| M7 | pass | Ticket and document pins match the snapshot. |
| M8 | pass | Every step has a runnable check and pending Progress. |
| M9 | pass | plan-brief.md exists. |
| M10 | pass | All four exclusions appear under What We're NOT Doing. |
| M11 | advisory | Ten paths do not exist at base; all are new files the plan creates. No wrong paths to existing code. |
| M12 | pass | NFR-1 and NFR-2 are cited in Technical Assumptions. |

## UI QA States

No ui-qa rows.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F1 | r1 | resolved | Overlap-based de-duplication with the ID as secondary guard, Phase 1 `RecoveryHistoryAssembler`; AC-9 mapping uses different IDs over the same 30 minutes. Approver note approvals/001-plan.json. |
| F2 | r1 | resolved | Optional `PlannedWorkoutSource`, DEBUG test session, non-DEBUG `noTrainingPlan` and a "no training plan yet" state, Phase 2 and Phase 4; AC-12 on a signed Debug build (Technical Assumptions). |
| F3 | r1 | resolved | Entitlement defined through `project.yml`; `xcodegen generate` and iOS build in P3 checks; generate first in P4. |
| F4 | r1 | resolved | Adapter-independent `HealthReadType` constant under `#if canImport(HealthKit)`, Phase 3. |
| F5 | r1 | resolved | Technical Assumptions keep the `DailySeries` rule; `HealthDataError.unavailable` maps to `healthUnavailable` and the guidance state, Phase 2 and Phase 4. |

## Findings

### F6 — Overlap rule leaves chained and equal-length overlaps undecided

- **Severity**: OBSERVATION
- **Impact**: LOW — a tie case the implementer can settle in the test; it does not hold up approval.
- **Dimension**: Blind Spots
- **Location**: Phase 1 (`RecoveryHistoryAssembler`)
- **AC**: AC-9
- **Detail**: "Overlap by more than half of the shorter one count once, keeping the longer" does not say what happens when two runs have equal length, or when A overlaps B and B overlaps C but A and C do not. The result then depends on processing order. AC-9 itself (two copies of the same run) is covered either way.
- **Fix**: Sort workouts by start time and then ID before the pass, keep the first on equal length, and add one test with a chain of three runs.
- **Decision**: PENDING

### F7 — AC-6 is verified only at the Domain level

- **Severity**: OBSERVATION
- **Impact**: LOW — a test-coverage note; the guidance state already shows no sample data.
- **Dimension**: End-State Alignment
- **Location**: Acceptance Mapping (AC-6 to P2) and Phase 4 tests
- **AC**: AC-6
- **Detail**: AC-6 is about what Today displays for an empty history. The Overview says an empty read shows "incomplete data plus Health access guidance", Phase 2 throws `healthUnavailable`, and Phase 4 maps that to a guidance state. The P2 test proves only the throw. `TodayLiveStatesTests` lists AC-1, AC-3, AC-4, AC-11 and the no-plan state, not AC-6.
- **Fix**: Pick one wording for the empty state, and add AC-6 to the P4 `TodayLiveStatesTests` case that asserts no category, suggestion or sample workout is shown.
- **Decision**: PENDING
