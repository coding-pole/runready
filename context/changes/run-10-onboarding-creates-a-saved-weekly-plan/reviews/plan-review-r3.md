<!-- PLAN-REVIEW-REPORT -->
# Plan review r3: onboarding creates a saved weekly plan

- **Plan**: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md
- **Plan sha256**: sha256:ff8d8858217eab5ed692d22a7123017be0c75165fcb1b9d161dc3b6b7583d236
- **Plan revision**: 3
- **Review round**: r3
- **Requirements sha256**: sha256:5cb9078cce74f3eccf72900a352426eef5ec5f583dd197a9be614ad43a304a3b
- **Base**: 01b5de7f017ab0e7f0cc7b0c70e6898e004f28ee
- **Previous review**: reviews/plan-review-r2.md
- **Attempt**: plan-review-plan-review-a3
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 1 observations
- **Blocking**: F12

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Every AC-1 to AC-9 has a phase and a mapping row that tests it; the AC-5 evidence wording is a completeness issue (F12). |
| Lean Execution | PASS | F11 fixed: `LoadTodayRecommendation` unchanged (plan P3). |
| Architectural Fitness | PASS | Deviations stated with reasons; `DeepLink` and a dependency-free router. |
| Blind Spots | PASS | Stale week accepted (F7); P2 now builds the app (row 2.3). |
| Plan Completeness | WARNING | P9's Maestro and manual steps are not runnable as written (F12). |

## Grounding

Grounding: 8/8 paths ✓, 6/6 symbols ✓, brief↔plan ✓

Paths confirmed at base: `Domain/Today/PlannedWorkoutSource.swift`, `Domain/Health/AssembleRecoveryInputs.swift:19`, `Data/Dependencies/PlannedWorkoutSourceKey.swift`, `Data/Dependencies/LiveRecoveryInputsRepository.swift:11`, `RunReady/Composition/LaunchConfiguration.swift`, `RunReady/Features/Today/TodayViewModel.swift:100`, `.maestro/flows/today-demo.yaml`, `RunReadyTests/TodayLiveFakes.swift:46`. Symbols confirmed: sync `workout(for:)` protocol, `LivePlannedWorkoutSource.suppliesTestSession` (`LiveDependencies.swift:6`, `TodayLiveStatesTests.swift:118`), `DomainError` exhaustive mapping (`TodayViewModel.swift:100-109`), `.noTrainingPlan` throw (`AssembleRecoveryInputs.swift:19`), `LaunchConfiguration` `-demoMode` handling, the Try Demo tap in `today-demo.yaml:5`. Every implementer and caller of `PlannedWorkoutSource` found by grep is listed in P3/P4. Riskiest claim verified: the Maestro and relaunch evidence for AC-5 (F12).

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 validation. |
| M2 | pass | No UI criteria. |
| M3 | pass | Automated mappings run in their step. |
| M4 | pass | Manual step 9.3 is named in P9. |
| M5 | pass | All File paths inside scope. |
| M6 | pass | Step IDs stable against plan-history/plan-r1.md. |
| M7 | pass | Pins match the snapshot. |
| M8 | pass | Every step has a runnable check. |
| M9 | pass | plan-brief.md exists. |
| M10 | pass | Exclusions carried over. |
| M11 | advisory | All listed paths are new files created on purpose. |
| M12 | pass | NFR-1 and NFR-2 cited. |

## UI QA States

No ui-qa rows.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F7 | r1 | accepted | approvals/001-plan.json and 002-plan.json: "F7 stays accepted". Carried below as ACCEPTED. |
| F9 | r2 | resolved | P9 `today-demo.yaml`: launches with `-demoMode`, fixture assertions, no seeded plan; `launch.yaml` and `onboarding-demo.yaml` use the Welcome path. |
| F10 | r2 | resolved | P2 Automated Verification adds the app `xcodebuild ... test` command; Progress row 2.3. |
| F11 | r2 | resolved | P3 states `LoadTodayRecommendation` is not changed; the async source feeds `inputs.plannedWorkout` via `AssembleRecoveryInputs`. |

## Findings

### F7 — A saved week ends and the runner is stuck until RUN-11
- **Severity**: OBSERVATION
- **Impact**: LOW: acknowledged risk, owned by RUN-11.
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions, Phase 7 (P7)
- **Carried from**: r2 F7
- **Detail**: After the sketched week ends, Today shows the unscheduled state with no next session and nothing reaches onboarding again. The approver chose to keep this as is.
- **Fix**: Keep as is.
- **Decision**: ACCEPTED
- **Decided by**: approvals/002-plan.json

### F12 — AC-5 relaunch evidence and the Demo onboarding flow cannot run as written
- **Severity**: WARNING
- **Impact**: MEDIUM: step 9.3 can never pass in Demo Mode, and the `onboarding-demo` assertion may expect the wrong session, so the implementer must guess.
- **Dimension**: Plan Completeness
- **Location**: Phase 9 (P9), step 9.3; Acceptance Mapping AC-5
- **AC**: AC-5
- **Detail**: P9 runs `maestro test .maestro/flows` (Demo Mode, per the Testing Strategy) and asks to "quit and relaunch the app to confirm the saved plan's session shows on Today". In Demo the repository is an in-memory actor owned by the app root (P5, P7), so a relaunch loses the saved plan, and with `clearState: true` it starts clean. Live relaunch needs Welcome and HealthKit access, which Maestro flows do not cover (`.maestro/flows/launch.yaml` is Welcome only). Also, `onboarding-demo.yaml` "assert[s] Today and the planned session", but in Demo Today's workout comes from `DemoFixtureWorkoutSource` (the fixture), not the saved plan (P5), so the assertion must name the fixture session or it fails. The only real relaunch proof is the P4 container round trip and P8's temporary-store test.
- **Fix**: Reword 9.3 to a Maestro run of the Demo flows with no relaunch claim, and state that AC-5's relaunch evidence is P4 (`TrainingPlanRepositoryTests`, second container on the same URL) plus P8 (`TodayViewModelTests`, real source on a temporary store); optionally add a manual live relaunch on a device or simulator with Health access. Make `onboarding-demo.yaml` assert the fixture session on Today and the saved session on Week.
- **Decision**: PENDING
