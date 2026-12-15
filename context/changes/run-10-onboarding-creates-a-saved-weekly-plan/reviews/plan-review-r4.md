<!-- PLAN-REVIEW-REPORT -->
# Plan review r4: onboarding creates a saved weekly plan

- **Plan**: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md
- **Plan sha256**: sha256:5cb94daa1b6745e9031329bdc32babd10ad445c0c057437889b8dc2788ae1a0d
- **Plan revision**: 4
- **Review round**: r4
- **Requirements sha256**: sha256:5cb9078cce74f3eccf72900a352426eef5ec5f583dd197a9be614ad43a304a3b
- **Base**: 01b5de7f017ab0e7f0cc7b0c70e6898e004f28ee
- **Previous review**: reviews/plan-review-r3.md
- **Attempt**: plan-review-plan-review-a4
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 4 observations
- **Blocking**: F13

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Every AC-1 to AC-9 has a phase and an automated mapping row that tests it. AC-5 now rests on P8 `TodayViewModelTests` plus P4 `TrainingPlanRepositoryTests`. |
| Lean Execution | PASS | No scope beyond the snapshot; Week is a minimal read-only list justified by AC-6. |
| Architectural Fitness | PASS | Layers, `*Record` types in Data, in-memory Demo store, dependency-free router, `DeepLink`. Deviations are stated. |
| Blind Spots | PASS | Observation only: a load failure at the launch gate sends a returning runner to onboarding, where a save replaces the stored plan (F15). |
| Plan Completeness | WARNING | P5 builds factories and a test for types that only exist in P6 and P8 (F13); P8 omits files that still use `isTestSession` (F14); stale Progress label (F16). |

## Grounding

Grounding: 12/12 paths ✓, 9/9 symbols ✓, brief↔plan ✓

Paths confirmed at base: `Domain/Today/PlannedWorkoutSource.swift:5`, `Domain/Health/AssembleRecoveryInputs.swift:19`, `Domain/Today/LoadTodayRecommendation.swift:27`, `Domain/DomainError.swift`, `Data/Dependencies/PlannedWorkoutSourceKey.swift`, `Data/Dependencies/LivePlannedWorkoutSource.swift`, `DemoData/DemoRecoveryHistory.swift:34`, `DemoData/DemoRecoveryInputsRepository.swift:28`, `RunReady/Navigation/AppRouter.swift`, `RunReady/Composition/DemoDependencies.swift`, `RunReady/RunReadyApp.swift`, `RunReadyTests/DemoCompositionTests.swift`. Symbols confirmed: sync `workout(for:)`, `plannedWorkoutSource` key, `isTestSession` uses (`TodayViewModel.swift:48`, `TodayView.swift:49,151,162`, `DemoDependencies.swift:16-32`, `LiveDependencies.swift:6`, `TodayLiveStatesTests.swift:13-118`), `DomainError` has no persistence cases yet, `Package.swift` already has `DemoDataTests` and `DataTests` targets, no `PersistenceError` exists. Riskiest claim verified: P5 factories and composition test against the P6/P8 build order (F13); Demo fixture workout lives in `DemoRecoveryHistory.swift:34` and `DemoRecoveryInputsRepository` supplies it directly, so `DemoFixtureWorkoutSource` is used by `ResolveTodaySession` only and must return the same workout (stated in P5).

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
| F7 | r1 | accepted | approvals/001-plan.json, 002-plan.json and 003-plan.json: "F7 stays accepted". Carried below as ACCEPTED. |
| F12 | r3 | resolved | Mapping AC-5 uses P8 `TodayViewModelTests` on a temporary store plus P4; P9 `onboarding-demo.yaml` asserts preview and Week, no Demo relaunch; 9.3 is optional and non-gating. A stale label remains (F16). |

## Findings

### F13 — P5 builds factories and a test for types created in P6 and P8
- **Severity**: WARNING
- **Impact**: MEDIUM: the P5 checkpoint cannot compile and its AC-8 check cannot run, so the implementer must reorder phases on their own.
- **Dimension**: Plan Completeness
- **Location**: Phase 5 (P5), `RunReady/Composition/DemoDependencies.swift` and `RunReadyTests/DemoCompositionTests.swift`; Acceptance Mapping AC-8
- **AC**: AC-8
- **Detail**: P5 adds `onboardingViewModel` and `weekViewModel` factories to `DemoDependencies` and a composition test (b) that reads through the Onboarding and Week factories. `OnboardingViewModel` is created in P6 and `WeekViewModel` in P8, so neither exists at P5 (`RunReady/Features` holds only HealthAccess, Today, Welcome at base). The AC-8 check `-only-testing:RunReadyTests/DemoCompositionTests` builds the whole app test target, so it fails to compile. P5 also asserts "Every factory ... takes the demo repository", which depends on those factories.
- **Fix**: In P5 keep only `apply` and `todayViewModel` taking the shared demo repository, plus tests (a) and (c), and test (b) against the Today factory and the repository directly. Add the onboarding and week factories, and the cross-factory test (b), in P6 and P8 respectively, each with its own check.
- **Decision**: PENDING

### F14 — P8 omits files that still use the removed test-session flag
- **Severity**: OBSERVATION
- **Impact**: LOW: a compile break an implementer will find, but the file list should be complete.
- **Dimension**: Plan Completeness
- **Location**: Phase 8 (P8), Phase 4 (P4)
- **Detail**: P8 removes `isTestSession` from `TodayViewModel` and `TodayView`. At base `DemoDependencies.swift:16-32` and `LiveDependencies.swift:6` pass it, `TodayView.swift:151-162` previews pass it, and `TodayLiveStatesTests.swift:13-118` assert it. P8 lists `TodayView` and `TodayLiveStatesTests` but not `DemoDependencies.swift`, `LiveDependencies.swift` or the `TodayView` previews; P4 only passes `false` in `LiveDependencies`.
- **Fix**: Add `RunReady/Composition/DemoDependencies.swift` and `RunReady/Composition/LiveDependencies.swift` to P8 with the intent "drop the `isTestSession` parameter", and name the `TodayView` previews.
- **Decision**: PENDING

### F15 — A launch-gate load failure can lead to overwriting a saved plan
- **Severity**: OBSERVATION
- **Impact**: LOW: a rare store error, but the effect is silent loss of the runner's plan.
- **Dimension**: Blind Spots
- **Location**: Phase 7 (P7), `LaunchGateViewModel.swift`
- **Detail**: A load error at launch counts as `newRunner`. A returning runner with a saved plan and a transient store error then sees Welcome and onboarding, and a save replaces the stored plan (P2: "Saving replaces the previous plan").
- **Fix**: Treat a load error as its own gate result with a retry, or accept it explicitly in Technical Assumptions.
- **Decision**: PENDING

### F16 — Progress row 9.3 still describes a gating relaunch check
- **Severity**: OBSERVATION
- **Impact**: LOW: wording only.
- **Dimension**: Plan Completeness
- **Location**: Progress, row 9.3
- **Detail**: Row 9.3 reads "Maestro flows pass with relaunch (AC-5)", while P9 Manual Verification says the relaunch is optional and non-gating and AC-5 is proven by automated checks.
- **Fix**: Reword to "Maestro flows pass; optional live relaunch check".
- **Decision**: PENDING

### F7 — A saved week ends and the runner is stuck until RUN-11
- **Severity**: OBSERVATION
- **Impact**: LOW: acknowledged risk, owned by RUN-11.
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions, Phase 7 (P7)
- **Carried from**: r1 F7
- **Detail**: After the sketched week ends, Today shows the unscheduled state with no next session and nothing reaches onboarding again. The approver chose to keep this as is.
- **Fix**: Keep as is.
- **Decision**: ACCEPTED
- **Decided by**: approvals/003-plan.json
