<!-- PLAN-REVIEW-REPORT -->
# Plan review r7: onboarding creates a saved weekly plan

- **Plan**: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md
- **Plan sha256**: sha256:0ca62be644ce3073d4ec650e2bc9ece1154adcfd8a3ea79ea73e2c8174f50dfa
- **Plan revision**: 7
- **Review round**: r7
- **Requirements sha256**: sha256:5cb9078cce74f3eccf72900a352426eef5ec5f583dd197a9be614ad43a304a3b
- **Base**: 01b5de7f017ab0e7f0cc7b0c70e6898e004f28ee
- **Previous review**: reviews/plan-review-r6.md
- **Attempt**: plan-review-plan-review-a7
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 3 observations
- **Blocking**: F20

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Every AC-1 to AC-9 has a phase and an automated mapping row that exercises it; the week-bound shortfall follows the snapshot Technical Notes. |
| Lean Execution | PASS | Week is a minimal read-only list justified by AC-6; no scope beyond the snapshot. |
| Architectural Fitness | PASS | Layers, `*Record` types in Data, in-memory Demo store, dependency-free router, `DeepLink`; deviations (hand-written lazy actor, top-level phases) are stated. |
| Blind Spots | PASS | One low-impact observation on the throwing behavior of the new source methods (F21); the regeneration gap is filed under Plan Completeness (F20). |
| Plan Completeness | WARNING | The dependency audit and caller inventory are thorough, but the regeneration step is missing (F20). |

## Grounding

Grounding: 14/14 paths ✓, 11/11 symbols ✓, brief↔plan ✓

Paths confirmed at base: `RunReady/Composition/DemoDependencies.swift:15-33`, `RunReady/Composition/LiveDependencies.swift:6`, `RunReady/Composition/LaunchConfiguration.swift`, `RunReady/Features/Today/TodayView.swift:148,152,162`, `RunReady/Features/Today/TodayViewModel.swift:100`, `RunReady/RunReadyApp.swift:19-22`, `RunReadyTests/TodayLiveStatesTests.swift:13-20,90,98,118`, `RunReadyTests/TodayViewModelTests.swift:10-11,31,36,92,154`, `RunReadyTests/DemoCompositionTests.swift:12,28`, `RunReadyTests/WelcomeFlowTests.swift:21`, `RunReadyTests/AppSmokeTests.swift:6`, `RunReadyTests/TodayLiveFakes.swift:46`, `Packages/RunReadyKit/Sources/Data/Dependencies/PlannedWorkoutSourceKey.swift:5-17`, `Packages/RunReadyKit/Tests/DomainTests/AssembleRecoveryInputsTests.swift:22`. Symbols confirmed: `PlannedWorkoutSource.workout(for:)`, `LivePlannedWorkoutSource.suppliesTestSession`, `NoPlannedWorkoutSource`, `RecoveryInputsRepositoryKey` reading `\.plannedWorkoutSource`, `LiveRecoveryInputsRepository` default source, `DemoRecoveryInputsRepository`, `DomainError` cases, `AppRouter.Phase`, `LaunchConfiguration.initialPhase`, `FixedPlannedWorkoutSource`, `project.yml` `sources: [RunReady]` and `[RunReadyTests]`.

Riskiest claims checked: (1) every Today setup that the P8 `plannedWorkoutSource` dependency change breaks is listed (live helper, error factory, three `withDependencies` blocks, line 98 no-plan case), verified against the callers grep; (2) `LiveTrainingPlanRepository.init(storeURL:)` is public and reachable from `RunReadyTests`; (3) the AC-3 sketch rule gives Monday and Friday; (4) the new app and test files are visible to `xcodebuild` (they are not, see F20). Done by the reviewer directly, with no separate worker.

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
| M11 | advisory | Listed missing paths are new files created on purpose; existing paths are correct. |
| M12 | pass | NFR-1 and NFR-2 cited. |

## UI QA States

No ui-qa rows.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F18 | r6 | resolved | Dependency key audit (plan.md line 79) and P8 steps name `TodayLiveStatesTests.liveViewModel`, `todayViewModel(error:)`, the three `TodayViewModelTests` blocks and line 98. |
| F19 | r6 | resolved | P4 `LiveTrainingPlanRepository` declares `public init(storeURL: URL)`; the reachability list repeats it. |
| F16 | r4 | accepted | approvals/006-plan.json: "F16 and F7 stay accepted". Carried below as ACCEPTED. |
| F7 | r1 | accepted | approvals/006-plan.json: "F16 and F7 stay accepted". Carried below as ACCEPTED. |

## Findings

### F20 — New app and test files are never added to the generated Xcode project
- **Severity**: WARNING
- **Impact**: MEDIUM: the P6, P7 and P8 `-only-testing` checks can fail with unknown tests or missing types, and the implementer must guess the fix.
- **Dimension**: Plan Completeness
- **Location**: Phase 6 (P6), Phase 7 (P7), Phase 8 (P8) Automated Verification
- **AC**: AC-1
- **Detail**: `RunReady.xcodeproj` is generated and git-ignored; `project.yml` lists `sources: [RunReady]` and `sources: [RunReadyTests]`, so a file added later is not in the project until `xcodegen generate` runs again. P6 adds `OnboardingViewModel.swift` and `OnboardingViewModelTests.swift`, P7 adds views, `DeepLink`, `LaunchGate*` and three test files, and P8 adds `Week*` and `WeekViewModelTests`. Each check is an `xcodebuild ... -only-testing:RunReadyTests/<NewSuite>` run. The plan never says to regenerate the project (grep for `xcodegen` in plan.md finds nothing). The `cp-implement` bootstrap rule only runs the profile bootstrap when dependencies are missing in a fresh worktree (`.claude/skills/cp-implement/SKILL.md:74`), not after new files appear. Package-only phases (P1 to P5) are unaffected because SwiftPM picks up new files itself.
- **Fix**: In P6, P7 and P8, state that the step runs `xcodegen generate` (the profile bootstrap) after adding files and before the `xcodebuild` check, and list it as part of each Automated Verification; `project.yml` stays unchanged.
- **Decision**: PENDING

### F21 — Throwing behavior of `nextWorkout(after:)` and `hasPlan()` is undecided
- **Severity**: OBSERVATION
- **Impact**: LOW: P3 is test-first, so the fake source in `ResolveTodaySessionTests` fixes the signature before P4 and P8 use it.
- **Dimension**: Blind Spots
- **Location**: Phase 3 (P3), `PlannedWorkoutSource.swift`; Phase 4 (P4), `SavedPlanWorkoutSource.swift`
- **Detail**: P3 says `workout(for:)` becomes `async throws(DomainError)` but gives no signature for `nextWorkout(after:)` and `hasPlan()`, and P8 says to handle `planLoadFailed` as `failed`. If the two new methods do not throw, a store read failure on an unscheduled day reads as "no plan" and shows "No training plan yet" instead of a failed state.
- **Fix**: State in P3 that all three requirements are `async throws(DomainError)` and that `ResolveTodaySession` propagates `planLoadFailed`, with a test case for it.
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
- **Decided by**: approvals/006-plan.json

### F7 — A saved week ends and the runner is stuck until RUN-11
- **Severity**: OBSERVATION
- **Impact**: LOW: acknowledged risk, owned by RUN-11.
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions, Phase 7 (P7)
- **Carried from**: r1 F7
- **Detail**: After the sketched week ends, Today shows the unscheduled state with no next session and nothing reaches onboarding again. The approver chose to keep this as is.
- **Fix**: Keep as is.
- **Decision**: ACCEPTED
- **Decided by**: approvals/006-plan.json
