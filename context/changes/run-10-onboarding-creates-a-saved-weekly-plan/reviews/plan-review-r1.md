<!-- PLAN-REVIEW-REPORT -->
# Plan review r1: onboarding creates a saved weekly plan

- **Plan**: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md
- **Plan sha256**: sha256:f5ee70bfda5c19310515cce35ebee6fff335ece3eced14b3fde77b68312f8d69
- **Plan revision**: 1
- **Review round**: r1
- **Requirements sha256**: sha256:5cb9078cce74f3eccf72900a352426eef5ec5f583dd197a9be614ad43a304a3b
- **Base**: 01b5de7f017ab0e7f0cc7b0c70e6898e004f28ee
- **Previous review**: none
- **Attempt**: plan-review-plan-review-a1
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: REVISE
- **Findings**: 0 critical 5 warnings 3 observations
- **Blocking**: F1, F2, F3, F4, F5

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | WARNING | AC-5 and AC-8 are mapped to checks that do not prove the AC (F4, F5); relaunch routing is undecided (F3). |
| Lean Execution | PASS | Week screen is a minimal link target, justified by AC-6. |
| Architectural Fitness | WARNING | Demo fixtures conflict with the saved-plan-driven Today (F1); shared demo store lifetime unspecified (F2); minor router and DeepLink deviations (F6). |
| Blind Spots | WARNING | Stale-week dead end (F7), live container failure (F8). |
| Plan Completeness | WARNING | P3/P5/P7 leave guesses for the implementer (F1, F2, F3). |

## Grounding

Grounding: 8/8 paths ✓, 6/6 symbols ✓, brief↔plan ✓

Paths confirmed at base: `Packages/RunReadyKit/Sources/Domain/Onboarding/OnboardingProfile.swift`, `Domain/Today/PlannedWorkoutSource.swift:4`, `Domain/Today/LoadTodayRecommendation.swift`, `Domain/Health/AssembleRecoveryInputs.swift:19`, `Data/Dependencies/LivePlannedWorkoutSource.swift:4`, `RunReady/Features/Today/TodayViewModel.swift`, `RunReady/Navigation/AppRouter.swift`, `RunReady/Composition/LaunchConfiguration.swift`. Symbols confirmed: `LocalDay.weekday(in:)` (`LocalDay.swift:21`), `adding(days:in:)` (`LocalDay.swift:26`), `suppliesTestSession` (`LivePlannedWorkoutSource.swift:8`), `AssembleRecoveryInputs` `.noTrainingPlan` (`:19`), `FixedPlannedWorkoutSource` (`RunReadyTests/TodayLiveFakes.swift:46`), `DemoClock` use in `DemoDependencies.swift`. Every new-file path in M11 is a deliberate new file. The riskiest claims (demo fixtures survive an async saved-plan source, demo store sharing, relaunch routing) were verified by reading the code directly.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 validation. |
| M2 | pass | No UI criteria. |
| M3 | pass | Automated mappings run in their step. |
| M4 | pass | No manual mappings. |
| M5 | pass | All File paths inside scope. |
| M6 | skipped | First review round. |
| M7 | pass | Pins match the snapshot. |
| M8 | pass | Every step has a runnable check. |
| M9 | pass | plan-brief.md exists. |
| M10 | pass | Exclusions carried over. |
| M11 | advisory | All listed paths are new files the plan creates on purpose; no wrong path to existing code. |
| M12 | pass | NFR-1 and NFR-2 cited. |

## UI QA States

No ui-qa rows.

## Prior Findings

First round: no earlier findings.

## Findings

### F1 — Saved plan replaces fixture workouts, breaking Demo fixtures
- **Severity**: WARNING
- **Impact**: MEDIUM: the approver should settle how Demo keeps its fixture workouts before implementation, or P3, P5 and P7 force guesses and test rewrites.
- **Dimension**: Architectural Fitness
- **Location**: Phase 3 (P3), Phase 5 (P5), Phase 7 (P7)
- **Detail**: P3 makes `LoadTodayRecommendation` use the saved session "replacing the `plannedWorkout` that the inputs carry". Demo fixtures carry distinct workouts (`Packages/RunReadyKit/Sources/DemoData/DemoRecoveryHistory.swift:34`) and existing tests assert them: "Easy · 40 min", "Tempo · 30 min", "Intervals · 45 min" (`RunReadyTests/TodayViewModelTests.swift:53,69,141`), and `DemoFixtureTests` depends on them. P7 seeds a Demo plan of "every day available, one run each day", which can only produce the template sessions (30 or 20 min easy), so those expectations and the RUN-8 Reduce 30 to 20 minute case change silently. The plan says "adapt" without deciding whether Demo keeps its fixture workout or the tests change. It also doesn't say what the demo `plannedWorkoutSource` returns.
- **Fix**: A ⭐ Recommended: Keep the fixture workout in Demo. `DemoDependencies` sets a demo `PlannedWorkoutSource` that returns the fixture's workout for today, while the saved Demo plan only drives onboarding and Week. Say so in P3 and P5. Fix B: Accept that fixtures become template sessions and list the tests and Maestro flows that change, with a replacement for the Reduce case.
- **Decision**: PENDING

### F2 — Demo plan store must be one shared instance
- **Severity**: WARNING
- **Impact**: MEDIUM: if each ViewModel gets its own demo repository, the saved plan never reaches Today or Week in Demo.
- **Dimension**: Blind Spots
- **Location**: Phase 5 (P5), Phase 7 (P7), Phase 8 (P8)
- **Detail**: `DemoDependencies` builds each ViewModel inside its own `withDependencies` call (`RunReady/Composition/DemoDependencies.swift:15-22`). P5 says `apply` "sets `trainingPlanRepository` to the demo repository" without saying where one instance lives. If `apply` creates `DemoTrainingPlanRepository()` per call, `OnboardingViewModel`, `TodayViewModel` and `WeekViewModel` each see an empty store, so a Demo save is invisible on Today. The plan forbids a `static shared`. AC-1, AC-5 and the Maestro flow depend on this.
- **Fix**: State that the router or app root owns one demo repository per Demo session and passes it into every `withDependencies` factory. Add a P5 composition test that saves through the onboarding factory and reads through the Today and Week factories.
- **Decision**: PENDING

### F3 — Relaunch routing for a returning live runner is undecided
- **Severity**: WARNING
- **Impact**: MEDIUM: AC-5 ("after relaunch Today displays the saved plan's session") has no specified path from launch to Today.
- **Dimension**: Plan Completeness
- **Location**: Phase 7 (P7)
- **AC**: AC-5
- **Detail**: `LaunchConfiguration` returns `.welcome` unless `-demoMode` is set (`RunReady/Composition/LaunchConfiguration.swift:7-10`) and `AppRouter` has no async loading. P7 says live "goes HealthAccess then onboarding when no saved plan exists, otherwise Today", but not who checks for a saved plan at launch, whether a returning user sees Welcome and Health access again, or how the router stays free of dependencies. The implementer must invent this, and no listed test covers it.
- **Fix**: Add a small launch-gate step in P7 (a ViewModel or app-root load of `trainingPlanRepository.load()` that sets the initial phase), define the returning-user path (skip Welcome, go to Today), and add a test.
- **Decision**: PENDING

### F4 — AC-5 is mapped only to a persistence round trip
- **Severity**: WARNING
- **Impact**: MEDIUM: every mapped check can pass while Today does not show the saved session after relaunch.
- **Dimension**: End-State Alignment
- **Location**: Acceptance Mapping row AC-5 (P4), Phase 8 (P8), Phase 9 (P9)
- **AC**: AC-5
- **Detail**: The row runs `TrainingPlanRepositoryTests` only, which proves the repository and the saved-plan source. The Today display is in P8's `TodayViewModelTests`, and the relaunch evidence is a Manual Verification step in P9 that the mapping omits ("P8 and P9 add the Today and relaunch evidence" is prose, not a check).
- **Fix**: Add a mapping row or step for AC-5 that runs `TodayViewModelTests` (scheduled day shows the saved session from a real saved-plan source on a temporary store) and names the P9 manual relaunch step as evidence.
- **Decision**: PENDING

### F5 — AC-8 check cannot prove the live profile is untouched
- **Severity**: WARNING
- **Impact**: MEDIUM: the mapped test can pass with a fake and say nothing about the live store.
- **Dimension**: End-State Alignment
- **Location**: Acceptance Mapping row AC-8 (P5)
- **AC**: AC-8
- **Detail**: The mapping runs `DemoTrainingPlanRepositoryTests`, in the `DemoDataTests` target that depends only on `DemoData` and `Domain` (`Packages/RunReadyKit/Package.swift:30`). It cannot build the Data `LiveTrainingPlanRepository`, and P5 allows "a live-style fake", which holds only if the fake is separate by construction. The meaningful evidence is `DemoCompositionTests` (P5.2), which the mapping doesn't cite, and it checks types, not that a demo save leaves a live store unchanged.
- **Fix**: Map AC-8 to a check that saves through the demo-composed repository and then loads from a live repository on a temporary on-disk store (in `DataTests` or `RunReadyTests`), asserting `nil`, plus the composition test.
- **Decision**: PENDING

### F6 — Week navigation and `-route` skip the documented router patterns
- **Severity**: OBSERVATION
- **Impact**: LOW: works, but diverges from AGENTS.md conventions.
- **Dimension**: Architectural Fitness
- **Location**: Phase 7 (P7), Phase 8 (P8)
- **Detail**: AGENTS.md says views push with `NavigationLink(value:)` and every `-route` entry goes through `DeepLink` to `AppRouter.apply`. The plan adds `week` and `onboarding` as top-level phases with an `onShowWeek` closure, and reads `-route onboarding` in `LaunchConfiguration`; no `DeepLink` exists at base (`RunReady/Navigation/` holds only `AppRouter.swift`).
- **Fix**: Note the deviation as deliberate for this change, or add a minimal `DeepLink` type for `-route`.
- **Decision**: PENDING

### F7 — A saved week ends and the runner is stuck until RUN-11
- **Severity**: OBSERVATION
- **Impact**: LOW: acknowledged risk, but a live runner has no way back into onboarding.
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions, Phase 7 (P7)
- **Detail**: After the sketched week ends, Today shows no session. P7 sends a live user with a saved plan straight to Today, so nothing reaches onboarding again.
- **Fix**: Keep as is, or let Today's unscheduled state offer "Set up a new week" that re-enters onboarding.
- **Decision**: PENDING

### F8 — Live `ModelContainer` failure has no path
- **Severity**: OBSERVATION
- **Impact**: LOW: a rare error left to the implementer.
- **Dimension**: Blind Spots
- **Location**: Phase 4 (P4)
- **Detail**: `PlanStore` returns a typed `PersistenceError` when the container fails, but a `DependencyKey.liveValue` cannot throw, so the repository must defer the error to the first `load`/`save`. The plan doesn't say so.
- **Fix**: Build the container lazily inside the actor and surface failures as `PersistenceError` from `load`/`save`; add a test with an unusable store URL.
- **Decision**: PENDING
