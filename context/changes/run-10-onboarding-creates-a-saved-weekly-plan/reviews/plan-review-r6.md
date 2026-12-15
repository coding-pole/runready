<!-- PLAN-REVIEW-REPORT -->
# Plan review r6: onboarding creates a saved weekly plan

- **Plan**: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md
- **Plan sha256**: sha256:70af1f9f3bc6eb32638c99a03df3ed9619eb74b30fad89935f12434ca9317e6c
- **Plan revision**: 6
- **Review round**: r6
- **Requirements sha256**: sha256:5cb9078cce74f3eccf72900a352426eef5ec5f583dd197a9be614ad43a304a3b
- **Base**: 01b5de7f017ab0e7f0cc7b0c70e6898e004f28ee
- **Previous review**: reviews/plan-review-r5.md
- **Attempt**: plan-review-plan-review-a6
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 3 observations
- **Blocking**: F18

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Every AC-1 to AC-9 has a phase and an automated mapping row that tests it. |
| Lean Execution | PASS | Week is a minimal read-only list justified by AC-6; no scope beyond the snapshot. |
| Architectural Fitness | PASS | Layers, `*Record` types in Data, in-memory Demo store, dependency-free router, `DeepLink`; deviations are stated. |
| Blind Spots | WARNING | P8 makes Today resolve the session through the `plannedWorkoutSource` dependency, which existing live and error test setups never set (F18). |
| Plan Completeness | PASS | Steps are runnable; one observation on the store URL injection point (F19). |

## Grounding

Grounding: 14/14 paths ✓, 10/10 symbols ✓, brief↔plan ✓

Paths confirmed at base: `RunReady/Composition/DemoDependencies.swift:15-32`, `RunReady/Composition/LiveDependencies.swift:6`, `RunReady/Features/Today/TodayView.swift:148,152,162`, `RunReady/Features/Today/TodayViewModel.swift:48-61,100`, `RunReady/RunReadyApp.swift:19-22`, `RunReadyTests/DemoCompositionTests.swift:12,28`, `RunReadyTests/TodayViewModelTests.swift:11`, `RunReadyTests/WelcomeFlowTests.swift:21`, `RunReadyTests/TodayLiveStatesTests.swift:13-20,90,118`, `RunReadyTests/TodayLiveFakes.swift:46`, `RunReadyTests/TodayTestFakes.swift`, `Packages/RunReadyKit/Tests/DomainTests/AssembleRecoveryInputsTests.swift:22`, `Packages/RunReadyKit/Sources/Data/Dependencies/PlannedWorkoutSourceKey.swift:5,17`, `.maestro/flows/today-demo.yaml`. Symbols confirmed: `todayViewModel(fixture:)`, `todayViewModel(error:isTestSession:)`, `apply(_:fixture:)`, `suppliesTestSession`, `isTestSession`, `PlannedWorkoutSource`, `plannedWorkoutSource` key and its `NoPlannedWorkoutSource` testValue, `appClock` key, `DemoTrainingPlan`-free DemoData (no conformer to change). Riskiest claim verified: the P8 Today flow against the existing live test helper `liveViewModel` (`RunReadyTests/TodayLiveStatesTests.swift:13-20`) and the error factory (`DemoDependencies.swift:26-33`), which override only `recoveryInputsRepository` (F18). The F17 repair is confirmed: all six `apply`/`todayViewModel` callers are listed in P5.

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
| F17 | r5 | resolved | P5 now lists `RunReadyTests/WelcomeFlowTests.swift` (line 21) and `RunReadyTests/TodayLiveStatesTests.swift` (line 90), and Current State Analysis carries a per-step caller inventory. |
| F16 | r4 | accepted | approvals/005-plan.json: "F16 and F7 stay accepted". Carried below as ACCEPTED. |
| F7 | r1 | accepted | approvals/005-plan.json: "F16 and F7 stay accepted". Carried below as ACCEPTED. |

## Findings

### F18 — P8 Today resolves the session through a dependency that existing live and error setups leave unset
- **Severity**: WARNING
- **Impact**: MEDIUM: the P8 full-suite check fails, and the implementer must guess how to wire the source.
- **Dimension**: Blind Spots
- **Location**: Phase 8 (P8), `RunReady/Features/Today/TodayViewModel.swift`, `RunReadyTests/TodayLiveStatesTests.swift`, `RunReady/Composition/DemoDependencies.swift`
- **AC**: AC-6
- **Detail**: P8 makes `TodayViewModel` call `ResolveTodaySession` first, with `.noPlan` mapped to the `noTrainingPlan` state. The source comes from `@Dependency(\.plannedWorkoutSource)`, whose `testValue` is `NoPlannedWorkoutSource` (`PlannedWorkoutSourceKey.swift:6`, which answers no plan). The live test helper `liveViewModel` (`TodayLiveStatesTests.swift:13-20`) and the error factory `todayViewModel(error:isTestSession:)` (`DemoDependencies.swift:26-33`) override only the clock, `recoveryInputsRepository` and the decider. Those cases (health guidance, read failure then success, ready, no-plan) would all resolve `.noPlan` before reaching the repository and fail or change meaning. P8 lists `TodayLiveStatesTests` only for removing `isTestSession`, and P5 gives `plannedWorkoutSource` only to the fixture factories, so the error factory and the live helper have no source.
- **Fix**: In P8 state that `TodayViewModel` reads `@Dependency(\.plannedWorkoutSource)` and that the live test helper and the error factory set `plannedWorkoutSource` (for example `FixedPlannedWorkoutSource` or `DemoFixtureWorkoutSource`) so `.scheduled` is reached; list `TodayLiveStatesTests.swift` lines 13-20 for that, and say which state the existing `.noPlan` expectation at line 98 keeps.
- **Decision**: PENDING

### F19 — The store URL injection point is only implied
- **Severity**: OBSERVATION
- **Impact**: LOW: the implementer can infer it, but P5 and P8 tests depend on it.
- **Dimension**: Plan Completeness
- **Location**: Phase 4 (P4), `LiveTrainingPlanRepository.swift`, `PlanStore.swift`; Phase 5 (P5) `DemoCompositionTests`; Phase 8 (P8) `TodayViewModelTests`
- **Detail**: The P5 AC-8 test and the P8 AC-5 test build a `LiveTrainingPlanRepository` on a temporary on-disk store from the app test target. P4 says `PlanStore` takes a store URL but does not say the repository's public `init` accepts one.
- **Fix**: Add to P4 that `LiveTrainingPlanRepository.init(storeURL:)` is public, with a default for live.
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
- **Decided by**: approvals/005-plan.json

### F7 — A saved week ends and the runner is stuck until RUN-11
- **Severity**: OBSERVATION
- **Impact**: LOW: acknowledged risk, owned by RUN-11.
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions, Phase 7 (P7)
- **Carried from**: r1 F7
- **Detail**: After the sketched week ends, Today shows the unscheduled state with no next session and nothing reaches onboarding again. The approver chose to keep this as is.
- **Fix**: Keep as is.
- **Decision**: ACCEPTED
- **Decided by**: approvals/005-plan.json
