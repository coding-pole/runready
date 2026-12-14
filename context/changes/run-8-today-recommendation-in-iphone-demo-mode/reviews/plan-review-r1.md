<!-- PLAN-REVIEW-REPORT -->
# Review of the Today recommendation in iPhone Demo Mode plan

- **Plan**: context/changes/run-8-today-recommendation-in-iphone-demo-mode/plan.md
- **Plan sha256**: sha256:c3df52181848d8dfa88649dee8851fa22a15384c3a7c6be80a4396bc2f5d78ac
- **Plan revision**: 1
- **Review round**: r1
- **Requirements sha256**: sha256:0e70d3e41113fb775e1832aa6944fd1a0be5c7c8ff121f652363da9994f36c62
- **Base**: 0d1267d2331ab69dddcfb48924f8d66007f173a3
- **Previous review**: none
- **Attempt**: plan-review-plan-review-a1
- **Mode**: Deep
- **Date**: 2026-12-14
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 3 observations
- **Blocking**: F1

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | All nine snapshot ACs have a building phase and an automated mapping row. The fixture math holds at base: with a constant 100 baseline the half-width is 5 (`PersonalBaseline.swift:22-24`), so HRV 92 gives one non-strong negative (reduce) and HRV 85 a strong one (rest) (`ReadinessEvaluator.swift:56-63`, `SignalDeviation.swift:55`). Missing sleep today gives `.today(.sleep)` (`CompletenessCheck.swift:26`). |
| Lean Execution | PASS | Domain additions are the minimum the screen needs (the workout adjustment, the load use case and its repository protocol). DeepLink, tabs, SwiftData and `-resetState` are deferred on purpose. |
| Architectural Fitness | WARNING | F1: the plan links package products into the hosted test bundle, which risks two copies of `Dependencies`. F3: the test and preview values deviate from the AGENTS.md DemoData convention. |
| Blind Spots | PASS | F2 (where the Today ViewModel is owned) and F4 (the strength of the AC-8 uncited case) are observations only. Rollout and Rollback holds: there is no data path and no migration. |
| Plan Completeness | PASS | Every step names files, contracts and runnable commands. The two tdd steps have test paths inside `allowed`, and the profile's `targeted_test` resolves `DomainTests` and `DemoDataTests` from the test file's folder. |

## Grounding

Grounding: 15/15 paths ✓, 13/13 symbols ✓, brief↔plan ✓

Paths checked at base `0d1267d`:
- App: `RunReady/RunReadyApp.swift:7`, `RunReady/Features/Today/TodayView.swift:5-6,11`, `RunReady/Composition/A11yID.swift:3-4`, `RunReadyTests/AppSmokeTests.swift:6`, `.maestro/flows/launch.yaml:5`.
- Project: `project.yml:34-41` (the app links `Domain`, `Data` and `DemoData`), `project.yml:57-65` (`RunReadyTests` depends only on `target: RunReady`), `Packages/RunReadyKit/Package.swift:7-19`.
- Domain: `Domain/Plan/PlannedWorkout.swift:3`, `Domain/Recommendation/ComputeDailyRecommendation.swift:12`, `DailyRecommendation.swift:3`, `RecommendationInputs.swift:7`, `DecisionPolicy.swift:4-48`.
- Other package sources: `DemoData/FixedClock.swift:5`, `Data/Decision/LiveFoundationModelsDecider.swift:8,12`.
- Lint: `.swiftlint.yml:23-29` and `:54-59`. The plan cites `:25-29` and `:56-60`, which overlap the same rules.

Symbols checked:
- Decision core: `ComputeDailyRecommendation.callAsFunction` is non-throwing and returns `DailyRecommendationResult`. `DecisionPolicy` falls back to `RationaleTemplate.rules` on `.failed`, `.unavailable` and uncited answers.
- Readiness thresholds: `ReadinessThresholds.minimumBaselineDays = 14` and `minimumBandMeanFraction = 0.05`.
- Display names: `ReadinessSignal.displayName` exists for the factor rows.
- Live decider: `LiveFoundationModelsDecider` is `internal` with a defaulted `init`, so a key in `Data` can use it.
- Lint rules: `no_date_init_in_package` and `domain_imports_foundation_only`.
- Profile commands: `build` (`xcodebuild … test`), `lint` and `targeted_test` (basename of the test file's parent folder).
- AC-5 source check: P5's `git grep -nE '\bHealthKit\b|…'` returns exit 1 (no match) on the base sources. `\b` works in this git (2.54.0, Apple Git-157): the same pattern matches `AGENTS.md:36`, so the check is not vacuous.

Deep verification was done by a read-only worker, and I re-read the files it cited:
- Blast radius: `TodayView` is referenced only at `TodayView.swift:3,11`, `RunReadyApp.swift:7` and `AppSmokeTests.swift:6`. `today.title` is used only at `A11yID.swift:4`, `TodayView.swift:6` and `launch.yaml:5`. The plan updates all of them, including the `#Preview` through P4's per-state previews. `watch.today.title` is unaffected.
- Duplication: no `DependencyKey`, `@Dependency`, router or launch-argument code exists yet, so the plan duplicates nothing.
- Fixture conditions: every weekday must be available and there must be no wellbeing rating of 2 or less. Both hold by the plan's text (`plan.md:73`, `plan.md:168`).
- Riskiest claim: the claim that the RunReadyTests bundle may need package products linked explicitly is the one that would force rework. See F1.

Brief ↔ plan: the phases, skills, decisions D1–D7, scope and risks agree.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | The snapshot has no `(UI)` criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings named in their step (P5 Maestro) |
| M5 | pass | Every File path is inside scope |
| M6 | skipped | First review round |
| M7 | pass | Ticket and document pins match the frozen snapshot |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | pass | All four snapshot exclusions are carried into What We're NOT Doing |
| M11 | pass | Every path to existing code exists at base. New files are intentional creations under `Domain/Plan`, `Domain/Today`, `DemoData`, `Data/Dependencies`, `Tests/DemoDataTests`, `RunReady/` and `RunReadyTests/`. |
| M12 | pass | NFR-1 and NFR-2 are cited in the plan's NFRs section |

## UI QA States

The plan has no `ui-qa` rows, and the snapshot has no `(UI)` criteria.

## Prior Findings

None on the first round.

## Findings

### F1 — Linking package products into the hosted test bundle can split swift-dependencies state

- **Severity**: WARNING
- **Impact**: MEDIUM — if it goes wrong, every ViewModel and composition test in P4 and P5 fails or reads live values, which forces P3 rework mid-run
- **Dimension**: Architectural Fitness
- **Location**: P3 `project.yml`, Technical Assumptions bullet 2, plan-brief Open Risks
- **AC**: AC-1
- **Detail**: P3 tells the implementer to link the `swift-dependencies` `Dependencies` product to `RunReady` and `RunReadyTests`. It also says to link `Domain` and `DemoData` to the test bundle "if the build requires explicit linking". Here is why that is a problem:
  - `RunReadyTests` is a `bundle.unit-test` that depends on the application target (`project.yml:57-65`), so it is hosted in the app.
  - The RunReadyKit products are automatic `.library` products (`Package.swift:8-10`), which Xcode links statically. `Dependencies` is the same.
  - Linking one static product into both the app and its hosted test bundle puts two copies in the process. Xcode warns about this: "linked as a static library by … This will result in duplication of library code".
  - With two copies, `withDependencies` / `DependencyValues` in a test can write one copy's task-local storage, while `TodayViewModel`'s `@Dependency` (compiled into the app) reads the other.
  - The result: the AC-1 to AC-9 tests see `testValue` (unimplemented) or live values instead of the Demo override.

  The plan flags the capture semantics as a risk, but it prescribes the linking that causes the risk.
- **Fix**: In P3, link package products only into the `RunReady` app target. Do not link any product into `RunReadyTests`. The tests reach `Dependencies`, `Domain` and `DemoData` through the test host (`@testable import RunReady`, with the module files in the shared build products directory). Make P4's first ViewModel test assert that a `withDependencies` override reaches a ViewModel created inside it, so a linking mistake fails immediately and clearly.
- **Decision**: PENDING

### F2 — It is unspecified where the Demo Today ViewModel lives across SwiftUI re-renders

- **Severity**: OBSERVATION
- **Impact**: LOW — the AC-6 ViewModel test passes either way, but the running app and the Maestro journey could misbehave
- **Dimension**: Blind Spots
- **Location**: P5 `RunReady/RunReadyApp.swift`
- **AC**: AC-6
- **Detail**: P5 says that for `.demo(fixture)` the app root creates `TodayViewModel(isDemo: true)` inside `withDependencies`, but it doesn't say where the instance is stored. If it is built in a `body`, every re-evaluation creates a new ViewModel. It also creates a new `DemoRecoveryInputsRepository`, which is an actor with first-call state for `retry`. That would reset `state`, and with `-fixture retry` Retry could keep failing in the app.
- **Fix**: State that the ViewModel is created once per phase change and held in `@State`, for example in a small Demo root view whose initializer builds it under `withDependencies` and that is keyed by `.id(phase)`.
- **Decision**: PENDING

### F3 — The test and preview values deviate from the AGENTS.md DemoData convention

- **Severity**: OBSERVATION
- **Impact**: LOW — it is a convention gap, not a behavior gap, but later tickets will copy the pattern
- **Dimension**: Architectural Fitness
- **Location**: D4, P3 `Data/Dependencies/*Key.swift`
- **Detail**: AGENTS.md says "Data registers the `DependencyKey`s (`liveValue`), and DemoData supplies `previewValue`/`testValue`". The plan puts unimplemented `testValue`s in `Data` and gives no `previewValue`, so previews fall back to `liveValue`: the live Foundation Models decider and the throwing placeholder repository. Every preview must remember to override. The plan's reason is sound: `Data` must not depend on `DemoData`, and archived D-6 only requires Data to register the keys. But the change silently departs from a binding convention.
- **Fix**: Keep the design, and record the exception in the handoff as a proposed lesson or an AGENTS.md wording fix: test values are unimplemented in `Data`, and DemoData values are installed via `DemoDependencies.apply`.
- **Decision**: PENDING

### F4 — The AC-8 uncited-answer case doesn't pin a suggestion different from the rules

- **Severity**: OBSERVATION
- **Impact**: LOW — the rationale comparison already tells the AI path from the rules path
- **Dimension**: Blind Spots
- **Location**: P4 `RunReadyTests/TodayViewModelTests.swift`
- **AC**: AC-8
- **Detail**: With the Keep inputs, the rules suggest keep. An uncited fake decision that also says keep makes "the displayed suggestion is the rules' suggestion" true by coincidence. The check that the rationale equals `RationaleTemplate.rules` still catches a wrong path, so this is about test strength only.
- **Fix**: Make the uncited fake return a different suggestion (for example `.rest`) that cites only a non-computed signal (for example `.wellbeing`), and assert that the displayed suggestion is keep.
- **Decision**: PENDING

## Sources

- [cp plan-review contract](../../../../.claude/skills/cp-plan-review/references/report-format.md)
- [Conventional Comments](https://conventionalcomments.org/)
