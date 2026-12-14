<!-- PLAN-REVIEW-REPORT -->
# Review of the Today recommendation in iPhone Demo Mode plan (round 2)

- **Plan**: context/changes/run-8-today-recommendation-in-iphone-demo-mode/plan.md
- **Plan sha256**: sha256:544a1bc3774ee2e9de143bf6e7b42bfda8206a47f9bfae6a4d28b201c9d0518c
- **Plan revision**: 2
- **Review round**: r2
- **Requirements sha256**: sha256:0e70d3e41113fb775e1832aa6944fd1a0be5c7c8ff121f652363da9994f36c62
- **Base**: 0d1267d2331ab69dddcfb48924f8d66007f173a3
- **Previous review**: reviews/plan-review-r1.md
- **Attempt**: plan-review-plan-review-a2
- **Mode**: Deep
- **Date**: 2026-12-14
- **Verdict**: SOUND
- **Findings**: 0 critical 0 warnings 4 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | All nine snapshot ACs have a building phase and an automated mapping row. The fixture math holds at base. A constant 100 baseline gives a half-width of 5 (`PersonalBaseline.swift:22-25`). HRV 92 gives deviation 1.6, one non-strong negative, so reduce. HRV 85 gives 3.0, strong, so rest (`SignalDeviation.swift:14-15,47,55`; `ReadinessEvaluator.swift:56-63`). The Keep fixture still has factors to cite, because neutral HRV, resting HR and sleep factors plus an always-present training-load factor are appended (`ReadinessEvaluator.swift:49-54`). So `DemoRecommendationDecider` returns an AI decision that names a computed factor (AC-1). |
| Lean Execution | PASS | Revision 2 changes only the linking text and adds one canary test (diff against `plan-history/plan-r1.md`). No new scope. |
| Architectural Fitness | PASS | F1 is resolved: package products link only into the app target. F3 (the DemoData test/preview-value convention) persists as an observation. |
| Blind Spots | PASS | F2 and F4 were accepted by the approver. New F5 (the Xcode build does not use the package's `Package.resolved`) is an observation only. Rollout and Rollback holds: there is no data path and no migration. |
| Plan Completeness | PASS | Every step names files, contracts and runnable commands. The tdd steps P1 and P2 keep their test paths inside `allowed`, and `targeted_test` resolves `DomainTests` and `DemoDataTests` from the test file's folder. |

## Grounding

Grounding: 15/15 paths ✓, 13/13 symbols ✓, brief↔plan ✓

Paths checked at base `0d1267d` (worktree clean, HEAD at base):
- App and tests: `RunReady/RunReadyApp.swift`, `RunReady/Features/Today/TodayView.swift`, `RunReady/Composition/A11yID.swift`, `RunReadyTests/AppSmokeTests.swift:1-6`, `.maestro/flows/launch.yaml`.
- Project: `project.yml` (the app links `Domain`, `Data` and `DemoData`; `RunReadyTests` depends only on `target: RunReady`; the Watch links `Domain`), `Packages/RunReadyKit/Package.swift:7-19`, `Config/Base.xcconfig` (it only includes `Secrets.xcconfig`, with no linking or testability overrides).
- Domain: `Domain/Plan/PlannedWorkout.swift`, `Recommendation/ComputeDailyRecommendation.swift:7,12`, `Recommendation/DecisionPolicy.swift:4-48`, `Readiness/ReadinessEvaluator.swift`, `Recommendation/RationaleTemplate.swift:3-4`.
- Other package sources: `DemoData/FixedClock.swift`, `Data/Decision/LiveFoundationModelsDecider.swift`.
- Lint: `.swiftlint.yml` (`no_date_init_in_package` covers package Sources and Tests; `domain_imports_foundation_only`; `no_real_model_in_tests`).

Symbols checked:
- `ComputeDailyRecommendation.init(clock:decider:)` and its non-throwing `callAsFunction(_:)`.
- `LocalDay(date:calendar:)` is public (`LocalDay.swift:15`).
- `RationaleTemplate.rules(_:)` is public, so `RunReadyTests` can compare against it.
- `DeciderOutcome.decided/.unavailable/.failed` and `AIUnavailableReason.modelNotReady`.
- `AIDecision(suggestion:citedFactors:explanation:)`.
- `RecommendationDecider.decide(_:workout:) async -> DeciderOutcome`.
- `ReadinessSignal.displayName`, for the factor rows.
- The `PersonalBaseline` 14-day minimum and the 0.05 band fraction.
- `CompletenessCheck` returns `.today(.sleep)` (`CompletenessCheck.swift:23-26`).
- The two lint rules above.
- The profile's `build` and `targeted_test` commands.
- The P5 HealthKit `git grep`, which exits 1 (no match) on the base sources.

Deep verification was done by a read-only worker. I re-read the cited files before relying on them.
- **Riskiest claim (the F1 repair): an unlinked hosted test bundle can import and use package modules.** At base, no test imports a package module yet. The existing DerivedData in the primary checkout shows how the bundle is built (its build log is from before the Readiness code, so it proves the mechanism, not this code):
  - The test compile gets `-I …/Build/Products/Debug-iphonesimulator`, where the package `.swiftmodule`s sit.
  - The test link uses `-bundle_loader` and links `RunReady.debug.dylib`.
  - Package objects are linked statically into the app (`PackageFrameworks/` is empty), and `nm -gU` shows public Domain and DemoData symbols exported from the debug dylib.

  So `import Dependencies` / `Domain` / `DemoData` plus `withDependencies` in `RunReadyTests` resolve against the app's single copy. That is the repair F1 asked for. It relies on the default Debug test configuration (debug dylib on), which `project.yml` does not override. P4's first canary test catches any regression.
- **Fixture preconditions.** Every weekday must be available (`ReadinessEvaluator.swift:31-32,113-121`). There must be no wellbeing rating of 2 or less on today or yesterday (`:71-78,94-97`). Each of HRV, resting HR and sleep needs 14 or more prior days. The plan meets all three (`plan.md:75`, `plan.md:170`). Training load stays neutral without samples (`ReadinessEvaluator.swift:146-148`).
- **Blast radius.** `TodayView` is used at `TodayView.swift:3,11`, `RunReadyApp.swift:7` and `AppSmokeTests.swift:6`. `today.title` is used at `A11yID.swift:4`, `TodayView.swift:6` and `launch.yaml:5`. P4 and P5 update all of them. The Watch names (`WatchTodayView`, `watch.today.title`) are unaffected.
- **Duplication.** No `DependencyKey`, `@Dependency`, router or launch-argument code exists yet.

Brief ↔ plan: the phases, skills, decisions D1–D7, scope and the F1 resolution note agree.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | The snapshot has no `(UI)` criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings named in their step (P5 Maestro) |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs P1–P5 are unchanged against `plan-history/plan-r1.md` |
| M7 | pass | Ticket and document pins match the frozen snapshot |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | pass | All four snapshot exclusions are carried into What We're NOT Doing |
| M11 | pass | Every path to existing code exists at base. The new files are intentional creations. |
| M12 | pass | NFR-1 and NFR-2 are cited in the plan's NFRs section |

## UI QA States

The plan has no `ui-qa` rows, and the snapshot has no `(UI)` criteria.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F1 | r1 | resolved | `plan.md:72` (Technical Assumptions) and `plan.md:200` (P3 `project.yml`) link `Dependencies` only into the `RunReady` app target and no product into `RunReadyTests`. `plan.md:225` (P4) makes the first test prove a `withDependencies` override reaches a `TodayViewModel`. Grounding confirms the hosted-bundle mechanism at base. |
| F2 | r1 | accepted | `approvals/001-plan.json`: "Leave F2-F4 as they are." The plan is unchanged at P5 `RunReadyApp.swift`. |
| F3 | r1 | persists | Unchanged at D4 / P3. The approver's note says "Leave F2-F4 as they are", but the runner recorded that decision as naming only F2 and F4, so F3 stays a pending observation. It does not block. |
| F4 | r1 | accepted | `approvals/001-plan.json`: "Leave F2-F4 as they are." The plan is unchanged at P4 AC-8 tests. |

## Findings

### F2 — It is unspecified where the Demo Today ViewModel lives across SwiftUI re-renders

- **Severity**: OBSERVATION
- **Impact**: LOW — the AC-6 ViewModel test passes either way, but the running app and the Maestro journey could misbehave
- **Dimension**: Blind Spots
- **Location**: P5 `RunReady/RunReadyApp.swift`
- **AC**: AC-6
- **Carried from**: r1 F2
- **Detail**: Unchanged from r1. P5 creates `TodayViewModel(isDemo: true)` under `withDependencies` but doesn't say where the instance is held. If it is built in `body`, a re-render recreates the ViewModel and its `DemoRecoveryInputsRepository` actor, which resets the `retry` fixture's first-call state.
- **Fix**: Hold the ViewModel in `@State` in a small Demo root view whose initializer builds it under `withDependencies`, keyed by `.id(phase)`.
- **Decision**: ACCEPTED
- **Decided by**: approvals/001-plan.json

### F3 — The test and preview values deviate from the AGENTS.md DemoData convention

- **Severity**: OBSERVATION
- **Impact**: LOW — it is a convention gap, not a behavior gap, but later tickets will copy the pattern
- **Dimension**: Architectural Fitness
- **Location**: D4, P3 `Data/Dependencies/*Key.swift`
- **Carried from**: r1 F3
- **Detail**: Unchanged from r1. AGENTS.md says "DemoData supplies `previewValue`/`testValue`". The plan puts unimplemented `testValue`s in `Data` and no `previewValue`, so a preview that forgets to override falls back to the live decider and the throwing placeholder repository. The reason is sound (`Data` must not depend on `DemoData`). The approver's note ("Leave F2-F4 as they are") appears to cover this, but the runner's recorded decision does not name F3, so it is carried as pending. It does not block approval.
- **Fix**: Keep the design, and record the exception in the implementation handoff as a proposed lesson or an AGENTS.md wording fix.
- **Decision**: PENDING

### F4 — The AC-8 uncited-answer case doesn't pin a suggestion different from the rules

- **Severity**: OBSERVATION
- **Impact**: LOW — the rationale comparison already tells the AI path from the rules path
- **Dimension**: Blind Spots
- **Location**: P4 `RunReadyTests/TodayViewModelTests.swift`
- **AC**: AC-8
- **Carried from**: r1 F4
- **Detail**: Unchanged from r1. With the Keep inputs, an uncited fake that also says keep makes the suggestion assertion pass by coincidence. The `RationaleTemplate.rules` comparison still detects the wrong path.
- **Fix**: Make the uncited fake suggest `.rest` while citing only `.wellbeing`, and assert that the displayed suggestion is keep.
- **Decision**: ACCEPTED
- **Decided by**: approvals/001-plan.json

### F5 — The app build does not use the package's Package.resolved, so its swift-dependencies version can drift

- **Severity**: OBSERVATION
- **Impact**: LOW — both builds stay within 1.x from 1.9.0, so drift is unlikely to break anything, but the pin is not what it appears to be
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions bullet 1, P3 `Package.resolved` and `project.yml`
- **Detail**: The plan records "the resolved version … in `Packages/RunReadyKit/Package.resolved`" as the pin. That file governs only `swift test --package-path Packages/RunReadyKit`. For the app and `RunReadyTests`, Xcode resolves packages at the root of the generated project (`RunReady.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`). That project is git-ignored (`.gitignore`: `RunReady.xcodeproj/`) and regenerated by `xcodegen generate` on every app check. So the P3–P5 `xcodebuild` runs re-resolve `from: "1.9.0"` freshly, may need the network each time, and can pick a newer 1.x than the package tests use.
- **Fix**: In P3, declare the `project.yml` package with `exactVersion` equal to the version in `Package.resolved`, or state in Technical Assumptions that the app build floats within 1.x.
- **Decision**: PENDING

## Sources

- [cp plan-review contract](../../../../.claude/skills/cp-plan-review/references/report-format.md)
- [Conventional Comments](https://conventionalcomments.org/)
