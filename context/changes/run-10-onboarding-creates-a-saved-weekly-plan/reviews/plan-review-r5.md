<!-- PLAN-REVIEW-REPORT -->
# Plan review r5: onboarding creates a saved weekly plan

- **Plan**: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md
- **Plan sha256**: sha256:5c800662a7969a51ace9c04c835ca4f95d246b5cd50e1f8e7b8e8c55580b204c
- **Plan revision**: 5
- **Review round**: r5
- **Requirements sha256**: sha256:5cb9078cce74f3eccf72900a352426eef5ec5f583dd197a9be614ad43a304a3b
- **Base**: 01b5de7f017ab0e7f0cc7b0c70e6898e004f28ee
- **Previous review**: reviews/plan-review-r4.md
- **Attempt**: plan-review-plan-review-a5
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 2 observations
- **Blocking**: F17

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Every AC-1 to AC-9 has a phase and an automated mapping row that tests it. AC-5 rests on P8 `TodayViewModelTests` plus P4 `TrainingPlanRepositoryTests`. |
| Lean Execution | PASS | No scope beyond the snapshot; Week is a minimal read-only list justified by AC-6. |
| Architectural Fitness | PASS | Layers, `*Record` types in Data, in-memory Demo store, dependency-free router, `DeepLink`; deviations are stated. |
| Blind Spots | PASS | The launch gate now has a failed state with retry (P7), so a load error no longer reaches onboarding. |
| Plan Completeness | WARNING | P5 changes the Demo factory signatures but omits two existing callers in test files that P5's own check compiles (F17). |

## Grounding

Grounding: 12/12 paths ✓, 9/9 symbols ✓, brief↔plan ✓

Paths confirmed at base: `RunReady/Composition/DemoDependencies.swift`, `RunReady/Composition/LiveDependencies.swift:6`, `RunReady/Features/Today/TodayView.swift:148-162`, `RunReady/Features/Today/TodayViewModel.swift:48-61`, `RunReady/RunReadyApp.swift:19-22`, `RunReadyTests/DemoCompositionTests.swift:12,28`, `RunReadyTests/TodayViewModelTests.swift:11`, `RunReadyTests/WelcomeFlowTests.swift:21`, `RunReadyTests/TodayLiveStatesTests.swift:90`, `Packages/RunReadyKit/Sources/Domain/Health/AssembleRecoveryInputs.swift:19`, `Packages/RunReadyKit/Sources/Data/Dependencies/PlannedWorkoutSourceKey.swift:5`, `Packages/RunReadyKit/Sources/Data/Dependencies/LiveRecoveryInputsRepository.swift:11`. Symbols confirmed: `DemoDependencies.todayViewModel(fixture:)` callers, `todayViewModel(error:isTestSession:)`, `apply(_:fixture:)`, `LivePlannedWorkoutSource.suppliesTestSession`, `isTestSession`, sync `workout(for:)`, `plannedWorkoutSource` key, `LiveRecoveryInputsRepository` default source, `DemoRecoveryInputsRepository` supplying the workout. Riskiest claim verified: P5 signature change against every caller of the Demo Today factories (F17); the F13 split (P5 Today factory only, onboarding in P6, week in P8) now compiles at each step.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 validation. |
| M2 | pass | No UI criteria. |
| M3 | pass | Automated mappings run in their step. |
| M4 | pass | No manual mappings. |
| M5 | pass | All File paths inside scope. |
| M6 | pass | Step IDs stable against plan-history/plan-r1.md. |
| M7 | pass | Pins match the snapshot. |
| M8 | pass | Every step has a runnable check. |
| M9 | pass | plan-brief.md exists. |
| M10 | pass | Exclusions carried over. |
| M11 | advisory | Listed missing paths are new files created on purpose. |
| M12 | pass | NFR-1 and NFR-2 cited. |

## UI QA States

No ui-qa rows.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F13 | r4 | resolved | P5 now builds only `apply`, the Today factories and tests (a) to (c) at repository level; onboarding factory in P6 (`DemoDependencies.swift`, `DemoCompositionTests.swift`) and week factory in P8. |
| F14 | r4 | resolved | P8 lists `DemoDependencies.swift`, `LiveDependencies.swift`, the `TodayView` previews and `TodayLiveStatesTests.swift`. |
| F15 | r4 | resolved | P7 `LaunchGateViewModel` has a `failed` result with `launch.retry`, never reaches onboarding after a failed load, and `LaunchGateViewModelTests` covers it. |
| F16 | r4 | accepted | approvals/004-plan.json: "F16: accept; the row title is fixed by the checker, and the phase text governs." Carried below as ACCEPTED. |
| F7 | r1 | accepted | approvals/004-plan.json: "F7 stays accepted". Carried below as ACCEPTED. |

## Findings

### F17 — P5 changes the Demo factory signatures but misses two existing callers
- **Severity**: WARNING
- **Impact**: MEDIUM: the P5 composition check builds the whole app test target, so it fails to compile until the implementer finds the missed files and edits outside the listed files.
- **Dimension**: Plan Completeness
- **Location**: Phase 5 (P5), `RunReady/Composition/DemoDependencies.swift`; Acceptance Mapping AC-8
- **AC**: AC-8
- **Detail**: P5 makes `apply` and the Today factories take the demo repository, with "no factory creates its own repository" and existing callers passing it explicitly. At base `RunReadyTests/WelcomeFlowTests.swift:21` and `RunReadyTests/TodayLiveStatesTests.swift:90` call `DemoDependencies.todayViewModel(fixture:)`. P5 lists `TodayViewModelTests.swift`, `DemoCompositionTests.swift`, `TodayView.swift` and `RunReadyApp.swift`, but not these two. `WelcomeFlowTests` is adapted only in P7 and `TodayLiveStatesTests` is not listed in P5, so the P5 `-only-testing` run cannot compile.
- **Fix**: Add `RunReadyTests/WelcomeFlowTests.swift` and `RunReadyTests/TodayLiveStatesTests.swift` to P5 with the intent "pass a fresh `DemoTrainingPlanRepository()` to the factory call".
- **Decision**: PENDING

### F16 — Progress row 9.3 still describes a gating relaunch check
- **Severity**: OBSERVATION
- **Impact**: LOW: wording only.
- **Dimension**: Plan Completeness
- **Location**: Progress, row 9.3
- **Carried from**: r4 F16
- **Detail**: Row 9.3 reads "Maestro flows pass with relaunch (AC-5)", while P9 Manual Verification says the relaunch is optional and non-gating. The approver accepted this and said the phase text governs.
- **Fix**: Keep as is.
- **Decision**: ACCEPTED
- **Decided by**: approvals/004-plan.json

### F7 — A saved week ends and the runner is stuck until RUN-11
- **Severity**: OBSERVATION
- **Impact**: LOW: acknowledged risk, owned by RUN-11.
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions, Phase 7 (P7)
- **Carried from**: r1 F7
- **Detail**: After the sketched week ends, Today shows the unscheduled state with no next session and nothing reaches onboarding again. The approver chose to keep this as is.
- **Fix**: Keep as is.
- **Decision**: ACCEPTED
- **Decided by**: approvals/004-plan.json
