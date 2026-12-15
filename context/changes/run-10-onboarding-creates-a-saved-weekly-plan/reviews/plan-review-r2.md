<!-- PLAN-REVIEW-REPORT -->
# Plan review r2: onboarding creates a saved weekly plan

- **Plan**: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md
- **Plan sha256**: sha256:286fa8a64869b69c262abf964182cf0d36e9e9adf6eb28c15c2db64f99786c08
- **Plan revision**: 2
- **Review round**: r2
- **Requirements sha256**: sha256:5cb9078cce74f3eccf72900a352426eef5ec5f583dd197a9be614ad43a304a3b
- **Base**: 01b5de7f017ab0e7f0cc7b0c70e6898e004f28ee
- **Previous review**: reviews/plan-review-r1.md
- **Attempt**: plan-review-plan-review-a2
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 3 observations
- **Blocking**: F9

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Every AC-1 to AC-9 has a phase and a mapping row that tests it; AC-5 and AC-8 now run real-store checks (P8, P5). |
| Lean Execution | PASS | The one lean point is minor (F11). |
| Architectural Fitness | PASS | Deviations (top-level phases, hand-written actor) are stated with reasons; `DeepLink` added. |
| Blind Spots | PASS | Stale week accepted by the approver (F7); P2 build gap is minor (F10). |
| Plan Completeness | WARNING | The Maestro Demo flow is ambiguous (F9). |

## Grounding

Grounding: 10/10 paths ✓, 7/7 symbols ✓, brief↔plan ✓

Paths confirmed at base: `Domain/Today/LoadTodayRecommendation.swift`, `Domain/Health/AssembleRecoveryInputs.swift:19`, `Domain/DomainError.swift`, `RunReady/Features/Today/TodayViewModel.swift:100`, `RunReady/Navigation/AppRouter.swift`, `RunReady/Composition/DemoDependencies.swift`, `RunReady/Composition/LiveDependencies.swift:6`, `Packages/RunReadyKit/Package.swift:23`, `.maestro/flows/today-demo.yaml`, `RunReadyTests/DemoCompositionTests.swift`. Symbols confirmed: `plannedWorkout` in `RecommendationInputs.swift:7`, `DemoRecoveryHistory.swift:34`, `suppliesTestSession` use, exhaustive `DomainError` switch (`TodayViewModel.swift:100-114`), `AppRouter.Phase` (no dependencies), `DataTests`/`DemoDataTests` targets. Every new-file path in M11 is a deliberate new file. Riskiest claims verified: (1) Demo fixture workouts survive through `DemoFixtureWorkoutSource` since Demo inputs come from the fixture (`DemoRecoveryHistory.swift:34`); (2) the new `DomainError` cases break the exhaustive switch in `TodayViewModel` unless P2 maps them, which the plan does; (3) the Welcome to Try Demo flow in `.maestro/flows/today-demo.yaml` changes once Try Demo enters onboarding.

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
| M11 | advisory | All listed paths are new files the plan creates on purpose; no wrong path to existing code. |
| M12 | pass | NFR-1 and NFR-2 cited. |

## UI QA States

No ui-qa rows.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F1 | r1 | resolved | Demo fixture workouts kept via `DemoFixtureWorkoutSource` (P3 `LoadTodayRecommendation`, P5); decided in approvals/001-plan.json. |
| F2 | r1 | resolved | P5 `DemoDependencies` takes one repository per factory; app root owns it (P7 `RunReadyApp.swift`); composition test in P5 `DemoCompositionTests` (b). |
| F3 | r1 | resolved | P7 `LaunchGateViewModel` and `LaunchGateViewModelTests`; router stays dependency-free. |
| F4 | r1 | resolved | Acceptance Mapping AC-5 now runs `TodayViewModelTests` on a real saved-plan source and cites P4 and the P9 manual step. |
| F5 | r1 | resolved | Acceptance Mapping AC-8 runs `DemoCompositionTests` (c): demo save then live temp-store load is nil. |
| F6 | r1 | resolved | P7 adds `DeepLink.swift`, `DeepLinkTests`, and states the phase deviation as deliberate. |
| F7 | r1 | accepted | approvals/001-plan.json: "F7 keep as is (RUN-11 scope)". Carried below as ACCEPTED. |
| F8 | r1 | resolved | P4 `LiveTrainingPlanRepository` builds its container lazily, `PlanStore` throws `PersistenceError`, unusable-URL test in `TrainingPlanRepositoryTests`. |

## Findings

### F7 — A saved week ends and the runner is stuck until RUN-11
- **Severity**: OBSERVATION
- **Impact**: LOW: acknowledged risk, owned by RUN-11.
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions, Phase 7 (P7)
- **Carried from**: r1 F7
- **Detail**: After the sketched week ends, Today shows the unscheduled state with no next session and nothing reaches onboarding again. The approver chose to keep this as is.
- **Fix**: Keep as is.
- **Decision**: ACCEPTED
- **Decided by**: approvals/001-plan.json

### F9 — Maestro `today-demo` adaptation still says "seeded plan"
- **Severity**: WARNING
- **Impact**: MEDIUM: an implementer reading P9 may seed a Demo plan, which undoes the F1 decision, or leave a flow that no longer reaches Today.
- **Dimension**: Plan Completeness
- **Location**: Phase 9 (P9)
- **Detail**: P9 says `today-demo.yaml` adapts to "the new Demo entry (`-demoMode` seeded plan)". P7 and Technical Assumptions say `-demoMode` has no seeded plan and keeps the fixture workout. The existing flow taps Try Demo on Welcome and asserts Today (`.maestro/flows/today-demo.yaml:4-9`), but P7 makes Try Demo enter onboarding, so the flow fails unless it is rewritten to use `-demoMode` or to finish onboarding first. The plan does not say which.
- **Fix**: Reword P9: `today-demo.yaml` launches with `-demoMode` (fixture workout, no seeded plan) and keeps its Keep assertions; `launch.yaml` and `onboarding-demo.yaml` use the Welcome path.
- **Decision**: PENDING

### F10 — P2 edits the app target without a check that builds it
- **Severity**: OBSERVATION
- **Impact**: LOW: a broken app target would only surface in P3.
- **Dimension**: Blind Spots
- **Location**: Phase 2 (P2)
- **Detail**: P2 adds `DomainError` cases and a mapping in `RunReady/Features/Today/TodayViewModel.swift` "to keep each checkpoint building", because `TodayViewModel` switches exhaustively on `DomainError` (`TodayViewModel.swift:100-114`). P2's Automated Verification runs only package tests, so that claim is never checked.
- **Fix**: Add the app `xcodebuild ... test` command to P2, as P3 and P4 do.
- **Decision**: PENDING

### F11 — `LoadTodayRecommendation` gets a second workout lookup
- **Severity**: OBSERVATION
- **Impact**: LOW: extra surface, same result.
- **Dimension**: Lean Execution
- **Location**: Phase 3 (P3)
- **Detail**: P3 adds the source to `LoadTodayRecommendation.init` and replaces `inputs.plannedWorkout`, but `AssembleRecoveryInputs` already reads the same source (`AssembleRecoveryInputs.swift:19`) and the Demo fixture's inputs carry the same workout (`DemoRecoveryHistory.swift:34`). `ComputeDailyRecommendation` still receives `inputs.plannedWorkout` (`ComputeDailyRecommendation.swift:22`), so the decider and the adjustment could see different workouts if the two differ.
- **Fix**: Leave `LoadTodayRecommendation` unchanged and let the already-async source feed `inputs.plannedWorkout`.
- **Decision**: PENDING
