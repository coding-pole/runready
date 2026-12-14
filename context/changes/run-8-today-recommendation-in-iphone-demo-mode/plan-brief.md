# Plan brief: Today recommendation in iPhone Demo Mode

> Full plan: `context/changes/run-8-today-recommendation-in-iphone-demo-mode/plan.md` (plan_revision 3, base `0d1267d`, ticket linear:RUN-8)

## What & Why

The first visible slice of E-1 (FR-008, FR-009, FR-014). A runner taps **Try Demo** on a new Welcome screen and sees a Demo-labelled Today screen: readiness category, planned workout, keep / reduce / rest with the alternative beside the original, a rationale naming a computed factor, the supporting factors and an experimental-guidance disclaimer. It runs the existing decision core on synthetic data, never HealthKit.

## Starting Point

The app shows a placeholder `Text("RunReady")`. The decision core (`ComputeDailyRecommendation`, `ReadinessEvaluator`, `DecisionPolicy`, `RationaleTemplate`) exists and stays unchanged. `DemoData` holds only `FixedClock`. `swift-dependencies` is not yet in the package. ViewModel tests run through the profile's `xcodebuild … test`; package tests through `swift test`.

## Desired End State

Welcome → Try Demo (or `-demoMode -fixture <name>`) → `AppRouter.phase == .demo(fixture)` → Today composed under a `withDependencies` Demo override. `TodayViewModel` shows `loading`, `incompleteData`, `ready` or `failed` (with Retry), mapping Domain values only. Six deterministic fixtures: keep, reduce, rest, missingSleep, loading, retry.

## Key Decisions Made

| Decision | Source |
| --- | --- |
| The reduced session (easy, ⌊2/3⌋ of planned minutes; Rest keeps the original) is a new Domain rule `PlannedWorkout.adjusted(for:)`, not ViewModel logic and not a policy change | Code: ticket scope, AGENTS.md (D1) |
| New Domain use case `LoadTodayRecommendation` + `RecoveryInputsRepository` protocol + `DomainError`; `ComputeDailyRecommendation` is reused unchanged | Code: `DailyRecommendation.swift:3` lacks the workout (D2, D3) |
| `swift-dependencies` keys in `Data/Dependencies` with live values (`LiveAppClock` via `\.date`/`\.calendar`, the existing Foundation Models decider, a throwing placeholder repository until RUN-9); Demo Mode overrides them at the app root; `Data` does not depend on `DemoData` | Code: D-6, D-17, `.swiftlint.yml` (D4, D5) |
| `AppRouter` holds the phase; Welcome gets an `onTryDemo` closure; `DeepLink`/`-route` deferred (no routes yet) | Code: D-13 (D6) |
| Fixture tests in a new `DemoDataTests` module; ViewModel tests with `withDependencies`; Maestro journey as a manual check | Code: D-14 (D7) |

No ledger questions were needed: every decision follows from the code, AGENTS.md and the archived decisions.

## Phases at a Glance

| Step | Name | Skill | Deliverable |
| --- | --- | --- | --- |
| P1 | Today use case and reduced session in Domain | tdd | `WorkoutAdjustment`, `DomainError`, `RecoveryInputsRepository`, `TodayRecommendation`, `LoadTodayRecommendation` + tests |
| P2 | Deterministic Demo fixtures, repository and decider | implement | `DemoFixture`, `DemoClock`, `DemoRecoveryHistory`, `DemoRecoveryInputsRepository`, `DemoRecommendationDecider`, `DemoDataTests` |
| P3 | swift-dependencies keys and live values in Data | implement | Package + project dependency, three keys, live values, key tests |
| P4 | Today ViewModel and view | implement | `TodayViewModel`, `TodayView`, `DemoDependencies`, A11y IDs, previews, ViewModel tests (AC-1–4, 6–8) |
| P5 | Welcome, AppRouter and the Demo entry | implement | `AppRouter`, `LaunchConfiguration`, Welcome screen, app root composition, tests (AC-5, AC-9), Maestro flows |

## Success Criteria (Summary)

AC-1–4, 6–8 by ViewModel tests in P4; AC-5 and AC-9 by composition/router tests in P5 plus a no-HealthKit source check; the domain and fixture rules underneath by `swift test` in P1–P2. Maestro demo journey run by hand for AC-9 and AC-1.

## Scope

Allowed: new Domain `Plan/`, `Today/`, `DomainError.swift`; `DemoData/**`; `Data/Dependencies/**`; package test modules; `RunReady/**`, `RunReadyTests/**`, `.maestro/flows/**`. **Requires approval:** `Packages/RunReadyKit/Package.swift`, `Package.resolved`, `project.yml` (new `swift-dependencies` package and the `DemoDataTests` target). Prohibited: `Domain/Readiness`, `Domain/Recommendation`, `Data/Decision`, the Watch targets, `Config/`.

## Open Risks & Assumptions

- **Revision 3:** P2 is now `implement`, not `tdd`. Its new `DemoDataTests` module needs a `Package.swift` edit first, so a red run was impossible (P2 attempt a1, `needs-replan`). P1 is already committed at `5ce81cd` (Domain `WorkoutAdjustment`, `DomainError`, `RecoveryInputsRepository`, `TodayRecommendation`, `LoadTodayRecommendation`, and their tests) and is unchanged.

- Resolving `swift-dependencies` needs network access during P3; the version floor is `1.9.0`.
- **F1 (plan-review-r1), resolved in revision 2:** package products are linked only into the `RunReady` app target, never into the hosted `RunReadyTests` bundle; P4's first test proves a `withDependencies` override reaches the ViewModel. F2–F4 left as they are per the approver (`approvals/001-plan.json`).
- `@Dependency` must capture the Demo override when `TodayViewModel` is created inside `withDependencies`; P4/P5 tests guard it.
- Complexity: MEDIUM — first UI, first DI wiring and a new test module, but no change to the decision rules.
