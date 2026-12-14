<!-- PLAN-REVIEW-REPORT -->
# Review of the Today recommendation in iPhone Demo Mode plan (round 3)

- **Plan**: context/changes/run-8-today-recommendation-in-iphone-demo-mode/plan.md
- **Plan sha256**: sha256:887a6cf948dba43268837babbddee85ae109e4ba3f7b8ca48aef186831ac7375
- **Plan revision**: 3
- **Review round**: r3
- **Requirements sha256**: sha256:0e70d3e41113fb775e1832aa6944fd1a0be5c7c8ff121f652363da9994f36c62
- **Base**: 0d1267d2331ab69dddcfb48924f8d66007f173a3
- **Previous review**: reviews/plan-review-r2.md
- **Attempt**: plan-review-plan-review-a3
- **Mode**: Deep
- **Date**: 2026-12-14
- **Verdict**: SOUND
- **Findings**: 0 critical 0 warnings 6 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Revision 3 changes only how P2 is executed (`Skill: implement` instead of `tdd`, `plan.md:159-161`). P2's files, contracts, fixture tests (`plan.md:165-178`) and verification commands (`plan.md:182-183`) are byte-identical to revision 2, so the r2 analysis still holds: all nine snapshot ACs have a building phase and an automated mapping row (`plan.md:116-124`). The fixture math at base still gives keep / reduce / rest (`ReadinessEvaluator.swift:49-63`). |
| Lean Execution | PASS | The diff against `plan-history/plan-r2.md` touches only the frontmatter revision, the revision-3 note, P2's skill and intro, one Testing Strategy line and the P1 Progress rows. No new scope. |
| Architectural Fitness | PASS | Unchanged from r2. F3 (DemoData test/preview-value convention) persists as an observation. |
| Blind Spots | PASS | The replan is justified by `handoffs/P2-a1.json` (a filter that matches no test exits 0, so no red run was possible). The same property means P2's own check can pass with zero tests run (new F7, observation). F5 persists as an observation. |
| Plan Completeness | PASS | P2 is runnable by `cp-implement` in one session: manifest edit, five source files, one test file and two commands. One stale "test-first" phrase remains in Implementation Approach (new F6, observation). |

## Grounding

Grounding: 13/13 paths ✓, 9/9 symbols ✓, brief↔plan ✓

Paths checked at base `0d1267d` with `git cat-file -e`: `RunReady/RunReadyApp.swift`, `RunReady/Features/Today/TodayView.swift`, `RunReady/Composition/A11yID.swift`, `RunReadyTests/AppSmokeTests.swift`, `.maestro/flows/launch.yaml`, `project.yml`, `Packages/RunReadyKit/Package.swift`, `Packages/RunReadyKit/Sources/DemoData/FixedClock.swift`, `Packages/RunReadyKit/Sources/Data/Decision/LiveFoundationModelsDecider.swift`, `Packages/RunReadyKit/Sources/Domain/Plan/PlannedWorkout.swift`, `Packages/RunReadyKit/Sources/Domain/Recommendation/ComputeDailyRecommendation.swift`, `Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionPolicy.swift`, `.swiftlint.yml`. The run worktree is clean at `5ce81cd` (the P1 checkpoint, parent `0d1267d`).

Symbols checked:
- `Package.swift` at base declares only `DomainTests` and `DataTests`; `DemoData` depends on `Domain` (`Package.swift:16-18`). So the `DemoDataTests` target really does not exist before P2, which is the premise of the replan.
- The profile's `targeted_test` derives the module from the test file's parent folder and runs `swift test --filter "^<module>\."` (`.cp/repository-profile.yaml:9`), which matches the P2-a1 blocker.
- `RationaleTemplate.rules(_:)` is public (`RationaleTemplate.swift:3-4`); `DecisionPolicy.rulesDecision` uses it (`DecisionPolicy.swift:35-39`).
- `ReadinessEvaluator` keep / reduce / rest branches (`ReadinessEvaluator.swift:56-63`) and the always-appended training-load factor (`:52`).
- `project.yml` at base links `Domain`, `Data`, `DemoData` into `RunReady` only; `RunReadyTests` depends only on `target: RunReady`.
- The P5 HealthKit `git grep` exits 1 (no match) on the base sources.
- P1 contracts at `5ce81cd` (deep verification below).
- Checkpoint carry-forward: `phaseRevisionHash` (`.cp/harness/lib/markdown.mjs:269`) of P1 is `5af300db8cbc` in both `plan.md` and `plan-history/plan-r2.md`, equal to `evidence/checkpoints/P1.json` `phaseHash`. Progress rows are normalized to `- [ ]` before hashing (`markdown.mjs:271-274`), so unchecking P1's rows does not change it. On approval `carryCheckpoints` (`.cp/harness/lib/commands/steps.mjs:651-708`) carries P1 forward, and only P2 (hash `b490062102b0` → `9f07727148e3`) is re-run. P3–P5 hashes are unchanged.

Deep verification was done by a read-only worker in the worktree at `5ce81cd`. I re-read the cited files before relying on them.
- **Riskiest claim: P1 "does not change" and its committed code matches the contracts P2–P5 build on.** It holds. `DomainError` (`DomainError.swift:4-5`), `RecoveryInputsRepository.inputs(for:) async throws(DomainError)` (`Today/RecoveryInputsRepository.swift:4-5`), `TodayRecommendation` with an explicit public init (`Today/TodayRecommendation.swift:4-14`), `LoadTodayRecommendation.init(clock:repository:decider:)` and `callAsFunction() async throws(DomainError)` (`Today/LoadTodayRecommendation.swift:8-18`), and `PlannedWorkout.adjusted(for:)` (`Plan/WorkoutAdjustment.swift:13`) all match `plan.md:134-148`. Together with the unchanged P1 phase hash, the P1 checkpoint carries and P1 is not re-run.
- **P2 can build its fixtures from outside Domain.** Every initializer it needs is public: `RecommendationInputs` (`Recommendation/RecommendationInputs.swift:9`), `RecoveryHistory` (`Readiness/RecoveryHistory.swift:9`), `SignalSample(day:recordedAt:value:)` (`Readiness/SignalSample.swift:8`, one sample type for all signals), `PlannedWorkout` (`Plan/PlannedWorkout.swift:8`), `Availability` (`Readiness/Availability.swift:6`), `LocalDay` (`LocalDay.swift:9,15`), `AIDecision` (`Recommendation/AIDecision.swift:8`) and `FixedClock` (`DemoData/FixedClock.swift:5-12`). `WellbeingRating.init` is failable (`Readiness/WellbeingRating.swift:7`), but the fixtures need no ratings.
- **`DemoDataTests` cannot reuse the DomainTests helpers.** `RecoveryFixtures.swift`, `FakeRecommendationDecider.swift` and `TestClock.swift` are internal to `DomainTests`. P2's tests go through the public DemoData types and the real `LoadTodayRecommendation`, so they don't need them.
- **Blast radius of revision 3.** Nothing outside P2 changed; P3–P5 phase hashes equal revision 2's.

Brief ↔ plan: the brief's Phases at a Glance lists P2 as `implement` and its Open Risks record the revision-3 reason; decisions D1–D7 and scope agree with the plan.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | The snapshot has no `(UI)` criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings named in their step (P5 Maestro) |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs P1–P5 are unchanged against `plan-history/plan-r2.md` |
| M7 | pass | Ticket and document pins match the frozen snapshot |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | pass | All four snapshot exclusions are carried into What We're NOT Doing |
| M11 | pass | Every path to existing code exists at base; the new files are intentional creations |
| M12 | pass | NFR-1 and NFR-2 are cited in the plan's NFRs section |

## UI QA States

The plan has no `ui-qa` rows, and the snapshot has no `(UI)` criteria.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F2 | r1 | accepted | `approvals/001-plan.json`: "Leave F2-F4 as they are." P5 `RunReadyApp.swift` is unchanged (`plan.md:251`). |
| F3 | r1 | persists | Unchanged at D4 / P3 (`plan.md:61`, `plan.md:198`). The recorded decision in `approvals/001-plan.json` names only F1, F2 and F4; `approvals/002-plan.json` approved revision 2 without a note, so F3 stays a pending observation. It does not block. |
| F4 | r1 | accepted | `approvals/001-plan.json`: "Leave F2-F4 as they are." P4 AC-8 tests are unchanged (`plan.md:227`). |
| F5 | r2 | persists | Unchanged at Technical Assumptions bullet 1 (`plan.md:73`) and P3 (`plan.md:193-202`). No recorded decision names F5, so it stays a pending observation. It does not block. |

## Findings

### F2 — It is unspecified where the Demo Today ViewModel lives across SwiftUI re-renders

- **Severity**: OBSERVATION
- **Impact**: LOW — the AC-6 ViewModel test passes either way, but the running app and the Maestro journey could misbehave
- **Dimension**: Blind Spots
- **Location**: P5 `RunReady/RunReadyApp.swift`
- **AC**: AC-6
- **Carried from**: r1 F2
- **Detail**: Unchanged since r1. P5 creates `TodayViewModel(isDemo: true)` under `withDependencies` but doesn't say where the instance is held. If it is built in `body`, a re-render recreates the ViewModel and its `DemoRecoveryInputsRepository` actor, which resets the `retry` fixture's first-call state.
- **Fix**: Hold the ViewModel in `@State` in a small Demo root view whose initializer builds it under `withDependencies`, keyed by `.id(phase)`.
- **Decision**: ACCEPTED
- **Decided by**: approvals/001-plan.json

### F3 — The test and preview values deviate from the AGENTS.md DemoData convention

- **Severity**: OBSERVATION
- **Impact**: LOW — it is a convention gap, not a behavior gap, but later tickets will copy the pattern
- **Dimension**: Architectural Fitness
- **Location**: D4, P3 `Data/Dependencies/*Key.swift`
- **Carried from**: r1 F3
- **Detail**: Unchanged since r1. AGENTS.md says "DemoData supplies `previewValue`/`testValue`". The plan puts unimplemented `testValue`s in `Data` and no `previewValue`, so a preview that forgets to override falls back to the live decider and the throwing placeholder repository. The reason is sound (`Data` must not depend on `DemoData`). No recorded decision names F3, so it is carried as pending. It does not block approval.
- **Fix**: Keep the design, and record the exception in the implementation handoff as a proposed lesson or an AGENTS.md wording fix.
- **Decision**: PENDING

### F4 — The AC-8 uncited-answer case doesn't pin a suggestion different from the rules

- **Severity**: OBSERVATION
- **Impact**: LOW — the rationale comparison already tells the AI path from the rules path
- **Dimension**: Blind Spots
- **Location**: P4 `RunReadyTests/TodayViewModelTests.swift`
- **AC**: AC-8
- **Carried from**: r1 F4
- **Detail**: Unchanged since r1. With the Keep inputs, an uncited fake that also says keep makes the suggestion assertion pass by coincidence. The `RationaleTemplate.rules` comparison still detects the wrong path.
- **Fix**: Make the uncited fake suggest `.rest` while citing only `.wellbeing`, and assert that the displayed suggestion is keep.
- **Decision**: ACCEPTED
- **Decided by**: approvals/001-plan.json

### F5 — The app build does not use the package's Package.resolved, so its swift-dependencies version can drift

- **Severity**: OBSERVATION
- **Impact**: LOW — both builds stay within 1.x from 1.9.0, so drift is unlikely to break anything, but the pin is not what it appears to be
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions bullet 1, P3 `Package.resolved` and `project.yml`
- **Carried from**: r2 F5
- **Detail**: Unchanged since r2. `Packages/RunReadyKit/Package.resolved` governs only `swift test --package-path Packages/RunReadyKit`. The app and `RunReadyTests` resolve packages in the generated, git-ignored `RunReady.xcodeproj`, regenerated by `xcodegen generate` on every app check, so the P3–P5 `xcodebuild` runs resolve `from: "1.9.0"` afresh and can pick a newer 1.x than the package tests use.
- **Fix**: In P3, declare the `project.yml` package with `exactVersion` equal to the version in `Package.resolved`, or state in Technical Assumptions that the app build floats within 1.x.
- **Decision**: PENDING

### F6 — Implementation Approach still calls DemoData test-first

- **Severity**: OBSERVATION
- **Impact**: LOW — the phase text is authoritative and says `implement`; only a reader of the overview is misled
- **Dimension**: Plan Completeness
- **Location**: Implementation Approach (`plan.md:52`), P2
- **Detail**: Revision 3 changed P2 to `Skill: implement` (`plan.md:159-161`) and updated Testing Strategy (`plan.md:271`), but Implementation Approach still says DemoData provides its fixtures "(test-first in a new `DemoDataTests` module)". The plan now contradicts itself on how P2 is executed. Editing that sentence does not touch any phase hash, so the P1 checkpoint would still carry.
- **Fix**: Replace "(test-first in a new `DemoDataTests` module)" with "(with fixture tests in a new `DemoDataTests` module)" at the next plan revision; no revision is needed for this alone.
- **Decision**: PENDING

### F7 — P2's verification command passes when no DemoDataTests test runs

- **Severity**: OBSERVATION
- **Impact**: LOW — the step text requires the target and tests, and impl-review would see them missing, but the step's own check cannot tell
- **Dimension**: Blind Spots
- **Location**: P2 Automated Verification (`plan.md:182`)
- **AC**: AC-3
- **Detail**: The replan rests on the fact that `xcrun swift test --package-path Packages/RunReadyKit --filter '^DemoDataTests\.'` exits 0 with "No matching test cases were run" when the target is absent (`handoffs/P2-a1.json`). That same command is P2's only test check (`plan.md:182`), and now that P2 is `implement` there is no red run to prove the tests exist and execute. A misnamed target or test folder would pass P2's check silently. P3's full `swift test` would still run whatever tests exist, but not assert that any `DemoDataTests` test ran. The fixture tests underpin NFR-2 / AC-3 (`missingSleep`) before P4's ViewModel tests.
- **Fix**: Have the P2 implementer confirm in the handoff that the targeted-test log lists the `DemoDataTests` suites (a non-zero test count), or add `xcrun swift test --package-path Packages/RunReadyKit list | grep -q '^DemoDataTests\.'` as a second P2 check at the next revision.
- **Decision**: PENDING

## Sources

- [cp plan-review contract](../../../../.claude/skills/cp-plan-review/references/report-format.md)
- [Conventional Comments](https://conventionalcomments.org/)
