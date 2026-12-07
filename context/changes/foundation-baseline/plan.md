---
requirements_sha256: "sha256:89dbd4188aef5f619741f037254f756629b76739783a67149c173f9009f9513f"
base_sha: "6146c22f8039317ed91e683e526394f1b83c55aa"
research_sha256: null
roadmap_sha256: null
milestone: null
slice: null
plan_revision: 5
---

# Plan for the decision core (daily keep / reduce / rest)

## Overview

Deliver shape deliverable DL-1 (Q-3): the Domain recommendation logic of RunReady, with tests and no UI. Deterministic rules compare the runner's recovery signals with their own baseline and produce either a data-completeness outcome or a rules assessment (readiness category, ranked factors, suggested option). An on-device AI decider, behind a Domain protocol, makes the final keep / reduce / rest call and must cite at least one rules factor. A pure `DecisionPolicy` accepts or discards the AI answer and falls back to the rules (ADR-1, Q-1, Q-2, architecture D-7). Availability is a hard rule: on a day that is not an available training day the AI is not consulted and the rules' rest stands (approver decision, `approvals/002-plan.json`). The live Foundation Models decider sits in `Data`; every test uses fakes, a fixed clock and synthetic inputs.

Revision 2 addressed plan-review-r1 findings F1–F10 and the approver's rejection note in `context/changes/foundation-baseline/approvals/002-plan.json` (see "Decisions from the approver" and "Deviations from architecture.md"). Revision 3 applies the approver's rejection note in `context/changes/foundation-baseline/approvals/003-plan.json`, which adopts the plan-review-r2 fixes for F11–F14 (A4–A7 below).

## Current State Analysis

The scaffold at base `6146c22` has no decision logic:

- `Packages/RunReadyKit/Sources/Domain/AppClock.swift:4` — the `AppClock` protocol (`now`, `calendar`), the only time source (D-17).
- `Packages/RunReadyKit/Sources/Domain/LocalDay.swift:4` — `LocalDay` (year, month, day) with no conversion from `Date`, no ordering and no weekday.
- `Packages/RunReadyKit/Sources/DemoData/FixedClock.swift:5` — a fixed clock, but `DomainTests` cannot import `DemoData` (`Packages/RunReadyKit/Package.swift:17` gives `DomainTests` only `Domain`).
- `Packages/RunReadyKit/Sources/Data/DataModule.swift:4` — a placeholder; `Data` has no live implementation yet.
- `Packages/RunReadyKit/Package.swift:6` — platforms iOS 27, watchOS 27, macOS 27; tests run with `xcrun swift test` on macOS, no simulator.
- `.swiftlint.yml:19-37` — custom rules `no_print`, `no_date_init_in_package` (Sources only, regex `\bDate\(\)` only) and `domain_imports_foundation_only`. No package source or test file at base uses `Date()`, `Date.now`, `Calendar.current`, `TimeZone.current`, `Locale.current` or `contentsOf:` (checked with `git grep` at base), so widening the rules breaks nothing existing.
- `project.yml:53-54` — the Watch target links only `Domain`, so `Data` is not built for watchOS by the app build today. Building the package's `Data` scheme for `generic/platform=watchOS` with `xcodebuild` from `Packages/RunReadyKit` succeeds at base (probed on a scratch copy outside the worktree; `.build/` and `.swiftpm/` are git-ignored).
- Repository profile: `targeted_test` resolves the module from the **parent directory name** of the target file (`basename(dirname($1))`), so test files must sit directly in `Tests/DomainTests/` or `Tests/DataTests/`, never in a subfolder.
- Pinned SDK (Xcode, MacOSX27.2 / iPhoneOS27.2): `FoundationModels` exposes `SystemLanguageModel.default`, `.availability` with `.available` / `.unavailable(.deviceNotEligible | .appleIntelligenceNotEnabled | .modelNotReady)`, `LanguageModelSession(model:instructions:)`, `respond(to:generating:)`, `@Generable`, `@Guide` (`.anyOf([String])` applies to `String`; arrays use `.element(_:)` and `.minimumCount(_:)`), and `LanguageModelSession.GenerationError`. All are `@available(watchOS, unavailable)`, although the framework directory exists in the watchOS SDK, so `#if canImport(FoundationModels)` alone is not a sufficient guard. The SDK also ships `PrivateCloudComputeLanguageModel`, a server-side model, which this change must never use (AC-10). The `FoundationModelsMacros` plugin is present at `MacOSX.platform/Developer/usr/lib/swift/host/plugins/`.

## Desired End State

- `ComputeDailyRecommendation` (a `Sendable` use case with `AppClock` and a `RecommendationDecider` injected through `init`) takes `RecommendationInputs` and returns a `DailyRecommendationResult`: `.incompleteData(DataCompleteness)` or `.recommendation(DailyRecommendation)`. It never throws. It consults the decider only when data is complete and today is an available training day.
- `ReadinessEvaluator` (pure) produces the same `ReadinessOutcome` for the same inputs and day, regardless of input order (AC-1); factors come from baseline deviations (AC-2); insufficient inputs yield `DataCompleteness` listing what is missing, also on an unavailable day (AC-3); a low recent wellbeing rating shifts the suggestion toward rest and is a named factor (AC-4); an unavailable day yields rest (AC-5).
- `DecisionPolicy` (pure) accepts an AI decision only when it cites at least one computed factor and today is available (AC-6), otherwise uses the rules' suggestion with a template rationale that always names the top ranked factors (AC-7), also when the AI is unavailable, failed or timed out (AC-8), and records `decidedBy` and the cited factors (AC-9). On an unavailable day the final suggestion is rest, `decidedBy == .rules(.notAnAvailableDay)`, and the rationale says today is not an available training day (AC-5).
- `LiveFoundationModelsDecider` in `Data/Decision` uses only the on-device `SystemLanguageModel.default`, checks availability before every call, uses `@Generable` output, bounds the call with a timeout, and maps every error to a non-throwing outcome (AC-8). No decision code references a networking API (AC-10).
- All of this is covered by Swift Testing tests with synthetic, deterministic inputs and a fixed date; no test calls the real model (AC-11).

## What We're NOT Doing

- Any user interface: Today screen, Watch app and Demo Mode screens are later deliverables (D-3; shape DL-2).
- Reading real data from Apple Health, Strava or Garmin; this change works from supplied inputs (shape DL-3, DL-6).
- Capturing wellbeing ratings and syncing them between iPhone and Watch (shape DL-4).
- The onboarding and weekly interviews and the weekly plan sketch (shape DL-5).
- Persisting recommendations.
- Tuning the rules' thresholds against real-world data; this change uses documented, synthetic-tested thresholds.
- Also not in this plan: showing a readiness category with only partial data (FR-008 completeness display; deferred to DL-2 by the approver), registering a `DependencyKey` for the decider (swift-dependencies is not yet a package dependency; wiring belongs to DL-2), the `Logging` protocol (D-18), DemoData fixtures for Demo Mode, editing `context/foundation/architecture.md` (proposed as a follow-up), and any edit to `project.yml` or `Package.swift`.

## Implementation Approach

Work inside the `RunReadyKit` package only, inward first: contracts test-first (P1), then the pure rules test-first (P2 baseline deviation and completeness, P3 evaluator core, P4 wellbeing and availability), then the pure policy test-first (P5), then the use case test-first (P6), and last the live Foundation Models decider and the structural guards (P7).

### Decisions from the approver

Recorded from the rejection of plan revision 1 by approver Przemek, `context/changes/foundation-baseline/approvals/002-plan.json` (source: human approver; not to be re-asked):

- **A1 — Availability is a hard rule (F1).** On a day that is not an available training day, `ComputeDailyRecommendation` does not call the decider. The result is the rules' rest with `decidedBy == .rules(.notAnAvailableDay)` (new case `RulesFallbackReason.notAnAvailableDay`) and a template rationale stating that today is not an available training day. `DecisionPolicy.resolve` enforces the same rule as a second line of defence: given an unavailable-day assessment, it ignores any AI outcome. AC-5 is mapped to P4 (rules) and P6 (final result, including a fake decider scripted to return keep that must receive zero calls).
- **A2 — Completeness needs all three recovery signals (F2).** HRV, resting heart rate and sleep each need a baseline (at least 14 distinct days with a value in the 28 local days before today) and a value for today. "Today's value" per signal is defined under Technical Assumptions. Showing a category with only partial data is deferred to DL-2.
- **A3 — Data completeness wins over an unavailable day (F3).** When data is incomplete and today is not an available day, the outcome is `.incompleteData` with no rest suggestion and no decider call. Pinned by a P4 test and covered again in P6.

Recorded from the rejection of plan revision 2 by approver Przemek, `context/changes/foundation-baseline/approvals/003-plan.json` (source: human approver; not to be re-asked):

- **A4 — Lint guards land first and skip comments (F11).** The `.swiftlint.yml` changes move from P7 to P1, so the lint checks of P2–P6 enforce them while the Domain code is written. The network rule bans only URL-loading initializers that take `contentsOf:`, not `append(contentsOf:)` and similar collection APIs. The custom regex rules ignore comments and doc comments, except the `import Network` rule, which matches code only by its anchor. Progress row 7.3 stays the AC-10 / AC-11 evidence.
- **A5 — Normalized deviation and factor roles (F12).** Every factor's deviation is a unitless, normalized number (formulas under Technical Assumptions), so factors in ms, bpm, hours and ratios rank on one scale. Training load is a recovery factor in the category rule. The wellbeing shift is applied after the recovery mapping. The availability override sets rest without changing the category. P3 adds a ranking test across signals with different units.
- **A6 — Sleep is summed per wake day (F13).** A wake day's sleep value is the sum of its samples, like training load, so naps, split nights and stage segments add up instead of replacing the main sleep. P4 adds a test for a rating dated tomorrow.
- **A7 — Timeout semantics and unknown availability (F14).** The timeout relies on cooperative cancellation (stated below). The timeout sleeps on an injected clock, so the tests drive the deadline with a test clock instead of wall-clock time, and the slow-path test asserts cancellation through a flag set by the operation, not elapsed time (A2-FB3.3, Q-11). An `@unknown default` availability reason maps to `.modelNotReady`.

### Design decisions derived from the code and the architecture

- **Decider contract.** `protocol RecommendationDecider: Sendable { func decide(_ assessment: RulesAssessment, workout: PlannedWorkout) async -> DeciderOutcome }`. `DeciderOutcome` is `.decided(AIDecision)`, `.unavailable(AIUnavailableReason)` or `.failed`. It is non-throwing, so no AI error can reach a caller (AC-8); the live implementation catches inside. This matches D-12 (missing capability is a result, not an error) and keeps Domain free of FoundationModels types.
- **Factor identity.** `ReadinessSignal` is a `String`-raw enum (`hrv`, `restingHeartRate`, `sleep`, `trainingLoad`, `wellbeing`, `availability`); a `ReadinessFactor` is identified by its signal key. The AI cites keys; the policy validates them against the assessment's factors.
- **Factors include every evaluated signal**, each with an `impact` (`negative`, `neutral`, `positive`) and a signed deviation, ranked: the `availability` factor first when present, then negative before neutral before positive, then strong before non-strong, then by the absolute value of the normalized deviation (descending; A5, see Technical Assumptions), then by `ReadinessSignal` declaration order. This is a total order, so ranking is deterministic (AC-1). A signal inside the normal band is `neutral` and never `negative` (AC-2).
- **Rationale ownership (F6).** `DecisionPolicy` composes the final `Rationale`. For an accepted AI decision: a deterministic template naming the selected suggestion and the display names of the valid cited factors (AC-6); the model's explanation is kept on `AIDecision` but never rendered, so generated text cannot bypass the no-medical-advice guardrail (A1-FB1.5, Q-8). For a rules decision: `RationaleTemplate` always names the **top two ranked factors** (one when only one exists), whatever their impact, for example "HRV and sleep are within your normal range" on an all-neutral day; on an unavailable day it opens with a sentence that today is not an available training day (AC-5, AC-7). `Rationale.factorKeys` and `DailyRecommendation.citedFactors` are therefore never empty for any recommendation (AC-9).
- **Mixed citations.** Cited factors are typed `ReadinessSignal` values (A2-FB3.2, Q-10). They are de-duplicated (first occurrence kept); factors not in the assessment are dropped; the decision is accepted when at least one computed factor remains (AC-6), discarded when none remains (AC-7).
- **Order of checks in the use case.** Evaluate → if `.incompleteData`, return it (no decider call; A3) → if today is not available, return `DecisionPolicy.rulesDecision(assessment, reason: .notAnAvailableDay)` (no decider call; A1) → otherwise ask the decider and `DecisionPolicy.resolve`.
- **Use case inputs.** `ComputeDailyRecommendation.callAsFunction(_ inputs: RecommendationInputs) async -> DailyRecommendationResult`. Today is derived from `AppClock` (`LocalDay(date:calendar:)`). Repository protocols for recovery, ratings and plan arrive with DL-3/DL-4/DL-5, which will feed `RecommendationInputs` (see Deviations).
- **Test doubles live in the test targets** (`FakeRecommendationDecider`, `TestClock` in `Tests/DomainTests/`), because `DomainTests` does not depend on `DemoData` and changing that needs a manifest edit.
- **Data is iPhone-only (A2-FB3.1, Q-9).** The Watch target links only `Domain` (`project.yml`), and `Data` is not built for watchOS. Every file in `Data/Decision` that names a FoundationModels type (`AIDecisionOutput.swift`, `FoundationModelsMapping.swift`, the live branch of `LiveFoundationModelsDecider.swift`) and its test file (`FoundationModelsMappingTests.swift`) is wrapped in `#if canImport(FoundationModels)` only, with no `os(watchOS)` guard. `DecisionPromptBuilder.swift` and `DecisionTimeout.swift` name no FoundationModels type and stay unguarded. `LiveFoundationModelsDecider` keeps its `#else` branch returning `.unavailable(.unsupportedPlatform)`. A small Watch-shared target (sync DTOs) is created by the Watch sync slice; architecture.md is updated in a foundation change, not here.
- **Timeout (F8).** The model call is bounded by `withDecisionTimeout(_:operation:)` in `Data/Decision/DecisionTimeout.swift`, a throwing task-group race between the operation and a sleep on an injected `Clock<Duration>` that cancels the loser and throws `DecisionTimeoutError.timedOut` when the deadline wins, so a timeout is distinguishable from a model failure (A2-FB3.3, Q-11). The live decider catches the timeout in its own branch and maps it, like any other error, to `.failed`; logging that branch waits for the `Logging` boundary, which this slice does not add. Default timeout: 10 seconds on `ContinuousClock`, both injected through `init`. **Cancellation is cooperative (A7, F14):** a task group cannot return until every child has finished, so the caller is released at the deadline only if the cancelled operation honours cancellation promptly. `LanguageModelSession.respond` is `async throws` and is expected to end with a `CancellationError` when cancelled; a non-cooperative call would delay the `.failed` result until it finishes, but never change it. Releasing the caller through an unstructured `Task` plus a continuation is not adopted, because it would leave the model call running unowned.

### Deviations from architecture.md (F10)

`context/foundation/architecture.md` (D-7 row and "Daily recommendation flow") differs from this plan in these points. The frozen snapshot's ACs and the approver's decisions win; the architecture.md update is proposed as a follow-up in the handoff, not edited in this change:

1. **Citation rule.** architecture.md accepts the AI only if `citedFactors ⊆ factors` and is non-empty. This plan accepts when at least one cited factor is a computed factor and drops the others (AC-6 "at least one").
2. **Use case inputs.** architecture.md and AGENTS.md inject Recovery/Rating/Plan repositories into `ComputeDailyRecommendation`. This plan passes a `RecommendationInputs` value; the repositories arrive with DL-3/DL-4/DL-5, whose sources do not exist yet.
3. **No `RulesOnlyDecider`.** The rules fallback is `DecisionPolicy.rulesDecision(_:reason:)`, not a decider implementation, so the fallback reason is recorded (AC-9).
4. **Completeness outside the assessment.** architecture.md puts `completeness` inside `RulesAssessment`. This plan returns `ReadinessOutcome.incompleteData(DataCompleteness)` instead of an assessment, so an incomplete day cannot carry a category (AC-3, A2).
5. **`decidedBy` shape.** architecture.md records `.rules | .ai(citedFactors:)`. This plan records `.ai | .rules(RulesFallbackReason)` and a separate `citedFactors` field on every recommendation, rules ones included (AC-9, F6).
6. **Availability bypasses the AI** (A1). architecture.md lets FM decide on every complete day.

## Technical Assumptions

Thresholds are named, documented constants in `Domain/Readiness/ReadinessThresholds.swift`, chosen for this change and tested only with synthetic data (ticket exclusion: no real-world tuning). The plan adopts:

- **Samples.** `SignalSample` carries `day: LocalDay` (for sleep, the wake day: the local day on which the sleep session ends), `recordedAt: Date` (supplied by the caller, never `Date()`) and `value: Double`.
- **One value per signal per day (F9).** Before any aggregation, samples are sorted by `(day, recordedAt, value)` and reduced to one value per day: HRV and resting heart rate take the sample with the latest `recordedAt` (on an exact `recordedAt` tie, the larger value); sleep and training load are the sum of that day's samples (A6, F13: naps, split nights and per-stage segments of one wake day add up). An exact duplicate sample (same day, `recordedAt` and value) counts once before summing. A duplicate sample therefore counts once toward the 14-day baseline. Aggregations then run over days in ascending order, so floating-point sums are identical for shuffled inputs (AC-1).
- **Future samples (F9).** Samples dated after today's `LocalDay` are ignored.
- **Today's value per signal (A2).** HRV: the latest HRV sample of today's local day. Resting heart rate: the latest resting-HR sample of today's local day. Sleep: the sum of the sleep samples whose wake day is today (A6). Training load has no "today's value" requirement (it uses the 7- and 28-day windows, today included).
- **Baseline window:** the 28 local days before today (today excluded). A signal has a baseline when at least 14 distinct days in that window have a value.
- **Normal band:** baseline mean ± `bandHalfWidth`, where `bandHalfWidth` = max(1.0 × standard deviation, 5 % of the mean). Inside the band → `neutral`; outside on the unfavourable side → `negative`; outside on the favourable side → `positive`. Beyond 2 × `bandHalfWidth` (2 standard deviations, or 2 × the floor) a negative factor is `strong`.
- **Normalized deviation (A5, F12).** `ReadinessFactor.deviation` is unitless and signed so that a positive value is unfavourable. HRV and sleep (lower is unfavourable): `(mean − today) / bandHalfWidth`. Resting heart rate (higher is unfavourable): `(today − mean) / bandHalfWidth`. So ±1 is the band edge and +2 is the strong threshold. Training load: `(ratio − 1.0) / (1.3 − 1.0)`. Wellbeing: `(3 − rating) / 1`. Availability: `0`, because it is ranked first by rule, not by deviation. Ranking uses the absolute value.
- **Unfavourable direction:** HRV lower, resting heart rate higher, sleep duration lower.
- **Training load:** acute:chronic ratio = sum of the last 7 days' load (today included) / (sum of the 28 days' load ending today / 4). Above 1.3 → negative, above 1.5 → strong, below 0.8 → positive. Training load stays `neutral` (ratio 1, deviation 0) until the earliest training-load sample on or before today is at least 27 days before today, so a short history is never shown as poor recovery; from then on, days without a workout count as zero load (A1-FB1.4, Q-7). Known limitation: a load spike after a long break is not flagged when no older workout exists; tracking history coverage moves to the HealthKit slice (M-2). Training load never makes the data incomplete. A chronic load of zero makes the factor `neutral` with deviation 0. The ratio thresholds stay as stated; the normalized deviation only orders training load against other factors.
- **Data completeness (A2):** HRV, resting heart rate and sleep each need a baseline and today's value. Any of these missing yields `DataCompleteness` listing each missing item (`baseline(signal)` then `today(signal)`, signals in declaration order) and no category or suggestion (AC-3). Completeness is checked before availability (A3).
- **Category and suggestion (A5).** The recovery factors are HRV, resting heart rate, sleep and training load, and only they drive the mapping: no negative recovery factor → `high` / keep; exactly one non-strong negative recovery factor → `moderate` / reduce; two or more negative recovery factors, or any strong one → `low` / rest. The wellbeing shift is applied afterwards. The availability override is applied last and sets the suggestion to rest without changing the category.
- **Wellbeing (F9):** ratings are 1–5 on a `LocalDay`. The window is today and the day before. The rating used is the one on the latest day in the window that has a rating; with several ratings on that day, the lowest wins. A used rating ≤ 2 is a negative `wellbeing` factor and moves the suggestion one step toward rest (keep → reduce → rest; rest stays rest) and lowers the category one step (AC-4). A used rating ≥ 4 is `positive` and never moves the suggestion toward keep; 3 is `neutral`. No rating in the window → no wellbeing factor. Ratings dated after today are ignored (tested in P4, A6).
- **Availability (A1):** `Availability.availableWeekdays` holds `Calendar` weekday numbers (1–7), evaluated with the `AppClock` calendar. When today's weekday is not in it (and data is complete), the suggestion is rest, the category stays as the recovery mapping and wellbeing shift set it (A5), an `availability` factor (impact `negative`, deviation 0) is ranked first, `isAvailableDay == false`, and recovery factors are still computed and listed.
- **Planned workout:** `RecommendationInputs` carries a non-optional `PlannedWorkout` for today; a day without a planned session is expressed through availability, which the plan sketch (DL-5) will own.
- **Lint as the structural proxy (F7).** AC-10 ("no network request") is verified structurally: a SwiftLint rule proves the decision code references no networking API, and the only runtime collaborator is the on-device decider; a manual reviewer check backs it. The ambient-time rule is widened so tests cannot read the real date. A future `LiveClock` in `Data` (DL-2) will need an explicit, commented `swiftlint:disable:next` for its one ambient call; that is out of scope here.
- **Foundation Models in `swift test`:** the `@Generable` macro builds under `xcrun swift test` on macOS from the platform plugin directory (confirmed by plan-review-r1 with a scratch probe). If it fails in P7, P7 stops as a blocked step rather than dropping `@Generable`.
- **Cited factor type (A2-FB3.2, Q-10).** The model output's `citedFactors` is `[AIFactor]`, a `@Generable` enum in Data with one case per `ReadinessSignal`, guided with `.minimumCount(1)`; `FoundationModelsMapping` maps each case to its `ReadinessSignal`, and a Data test asserts that every `ReadinessSignal` has exactly one `AIFactor`. `DecisionPromptBuilder.citableKeys` stays equal to `ReadinessSignal.allCases.map(\.rawValue)` for the keys listed in the prompt.

## Rollout and Rollback

Not applicable: this change adds package code with no UI, no persistence and no app wiring; nothing ships to TestFlight until DL-2 consumes it. Rollback is reverting the draft PR.

## Scope

```yaml
allowed:
  - "Packages/RunReadyKit/Sources/Domain/**"
  - "Packages/RunReadyKit/Sources/Data/Decision/**"
  - "Packages/RunReadyKit/Tests/DomainTests/**"
  - "Packages/RunReadyKit/Tests/DataTests/**"
  - ".swiftlint.yml"
requires_approval:
  - "Packages/RunReadyKit/Package.swift"
  - "Packages/RunReadyKit/Package.resolved"
  - "project.yml"
prohibited:
  - "RunReady/**"
  - "RunReadyWatch/**"
  - "RunReadyTests/**"
  - "RunReadyWatchUITests/**"
  - ".maestro/**"
  - "Packages/RunReadyKit/Sources/DemoData/**"
  - "Config/**"
  - "context/foundation/**"
```

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P3 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Evaluating the same synthetic inputs on the same fixed day twice, and with every input array shuffled and same-day duplicates added, yields equal outcomes; ties are ranked by the total order |
| AC-2 | P2 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Parameterized deviation tests per signal: in-band values are neutral, out-of-band unfavourable values negative, favourable values positive |
| AC-3 | P6 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Missing baseline or today's value yields `.incompleteData` listing each missing item, no category or suggestion, and the fake decider records zero calls, also on an unavailable day |
| AC-4 | P4 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Same inputs with and without a rating ≤ 2: the suggestion moves one step toward rest and a `wellbeing` factor is listed |
| AC-5 | P4 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Rules side: an unavailable weekday with complete data yields rest, an `availability` factor ranked first and `isAvailableDay == false`; with incomplete data it yields `.incompleteData` (A3) |
| AC-5 | P6 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Final result: with a fake decider scripted to return keep on an unavailable weekday, the result is rest, `decidedBy == .rules(.notAnAvailableDay)`, the rationale states today is not an available training day, and the fake records zero calls |
| AC-6 | P5 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | For each of keep / reduce / rest, an AI decision citing a computed factor is final and the rationale names the cited factor(s) |
| AC-7 | P5 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Empty citations and citations of only factors the rules did not compute are discarded; the rules' suggestion is final with a template rationale naming the top two ranked factors, including on an all-neutral day |
| AC-8 | P6 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Fake decider returning each unavailable reason and `.failed` yields the rules' suggestion, a template rationale and a non-throwing result |
| AC-9 | P5 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Every final recommendation carries `decidedBy` (`.ai` or `.rules(reason)`) and a non-empty `citedFactors` |
| AC-10 | P7 | automated: `swiftlint --strict --quiet` | The `no_network_in_decision` rules (added in P1, A4) pass over Domain and `Data/Decision`, including the live decider; the live decider uses `SystemLanguageModel.default` only |
| AC-11 | P7 | automated: `xcrun swift test --package-path Packages/RunReadyKit` | The full package suite passes; the `no_real_model_in_tests` and widened `no_date_init_in_package` rules pass under `swiftlint --strict --quiet` |

## Phase 1: Decision core contracts

Skill: tdd

Add the Domain value types and the decider protocol that the later steps fill with behaviour, and land the SwiftLint guards first (A4, F11), so every later step's lint check enforces them. The small behaviour that lives here (`LocalDay` conversion, ordering, weekday and arithmetic; `Suggestion.towardRest`; `ReadinessCategory.lowered`; the `WellbeingRating` range check) is written test-first (F4): `LocalDayTests.swift` and `SuggestionTests.swift` are extended or written first and fail (a compile failure counts as the red run), then the types are added.

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/LocalDayTests.swift`
**Intent**: Red first. Add tests for `init(date:calendar:)` around midnight in two fixed time zones, `weekday(in:)`, `adding(days:in:)` across a month and year boundary, and `Comparable` ordering, all with explicit fixed calendars (never `Calendar.current`).

**File**: `Packages/RunReadyKit/Tests/DomainTests/SuggestionTests.swift`
**Intent**: Red first. Test `towardRest()`, `ReadinessCategory.lowered()` and the `WellbeingRating` range check (0 and 6 rejected, 1–5 accepted).

**File**: `Packages/RunReadyKit/Sources/Domain/LocalDay.swift`
**Intent**: Add `Comparable`, `init(date:calendar:)`, `weekday(in:)` and `adding(days:in:)`, so Domain derives days from `AppClock` without midnight `Date` arithmetic (D-17).
**Contract**: Pure functions of the given `Calendar`; never `Calendar.current`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessSignal.swift`
**Intent**: Enum of the six factor sources with a stable `String` raw value (the citation key) and a display name.
**Contract**: `enum ReadinessSignal: String, CaseIterable, Sendable, Codable`; declaration order is the final ranking tiebreak.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/SignalSample.swift`
**Intent**: One value of one signal: `day` (wake day for sleep), `recordedAt` and `value`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/RecoveryHistory.swift`
**Intent**: Per-signal sample series (HRV ms, resting HR bpm, sleep hours, daily training load), today included, in any order.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/WellbeingRating.swift`
**Intent**: A 1–5 rating on a `LocalDay`; the failable init rejects out-of-range scores (no force unwraps).

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/Availability.swift`
**Intent**: Declared available weekdays (`Set<Int>`, `Calendar` weekday numbers).

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/PlannedWorkout.swift`
**Intent**: Today's planned session (kind, planned minutes, day).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/RecommendationInputs.swift`
**Intent**: Bundle of history, ratings, availability and planned workout passed to the use case.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessCategory.swift`
**Intent**: `high`, `moderate`, `low`, with a one-step `lowered()`.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/Suggestion.swift`
**Intent**: `keep`, `reduce`, `rest`, with `towardRest()` (one step, rest stays rest).

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/FactorImpact.swift`
**Intent**: `negative`, `neutral`, `positive`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessFactor.swift`
**Intent**: Signal, impact, normalized signed deviation (unitless, positive = unfavourable; A5), `isStrong`; identified by the signal key.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/MissingInput.swift`
**Intent**: `baseline(ReadinessSignal)` or `today(ReadinessSignal)`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/DataCompleteness.swift`
**Intent**: The non-error outcome for insufficient data, listing `missing: [MissingInput]` in a fixed order (D-12, PRD NFR).

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/RulesAssessment.swift`
**Intent**: Day, category, ranked factors, suggested option, and `isAvailableDay`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessOutcome.swift`
**Intent**: `.incompleteData(DataCompleteness)` or `.assessed(RulesAssessment)`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessThresholds.swift`
**Intent**: Every threshold from Technical Assumptions as a named `static let`, each with a doc comment stating its meaning and unit.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/AIDecision.swift`
**Intent**: The AI's suggestion, cited factors (`[ReadinessSignal]`, not yet checked against the assessment) and explanation text (A2-FB3.2, Q-10).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/AIUnavailableReason.swift`
**Intent**: `deviceNotEligible`, `appleIntelligenceNotEnabled`, `modelNotReady`, `unsupportedPlatform`.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/DeciderOutcome.swift`
**Intent**: `.decided(AIDecision)`, `.unavailable(AIUnavailableReason)`, `.failed`.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/RecommendationDecider.swift`
**Intent**: The non-throwing decider protocol (see Implementation Approach).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/RulesFallbackReason.swift`
**Intent**: Why the rules decided: `notAnAvailableDay` (A1), `aiUnavailable(AIUnavailableReason)`, `aiFailed`, `aiCitedNoComputedFactor`.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionSource.swift`
**Intent**: `.ai` or `.rules(RulesFallbackReason)` (AC-9).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/Rationale.swift`
**Intent**: Display text plus the factor keys it names (never empty, F6).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/DailyRecommendation.swift`
**Intent**: Day, category, final suggestion, rationale, all factors, `decidedBy`, `citedFactors: [ReadinessSignal]`.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/DailyRecommendationResult.swift`
**Intent**: `.incompleteData(DataCompleteness)` or `.recommendation(DailyRecommendation)`.

All types are `public`, `Sendable`, `Equatable` value types; Domain imports Foundation only.

**File**: `.swiftlint.yml`
**Intent**: No existing rule is relaxed (A4, F11, F7, F5). (1) Add `no_network_in_decision` (error), included `Packages/RunReadyKit/Sources/Domain/` and `Packages/RunReadyKit/Sources/Data/Decision/`, banning `URLSession`, `URLRequest`, `NSURLConnection`, `CFNetwork`, `CFStream`, `NWConnection`, the URL-loading initializers `\b(Data|String|NSData|NSString|NSArray|NSDictionary|XMLParser)\s*\(\s*contentsOf:` and `PrivateCloudComputeLanguageModel`, with `excluded_match_kinds: [comment, doccomment]` (AC-10). (2) Add `no_network_import_in_decision` (error), same included paths, regex `^import Network\b`, with no comment exclusion. (3) Add `no_real_model_in_tests` (error), included `Packages/RunReadyKit/Tests/`, banning the model calls, not the type names: `SystemLanguageModel\.default`, `LanguageModelSession\s*\(`, `\.respond\(to:`, `LiveFoundationModelsDecider\s*\(` and `PrivateCloudComputeLanguageModel`, with `excluded_match_kinds: [comment, doccomment]` (AC-11). (4) Widen `no_date_init_in_package` to include `Packages/RunReadyKit/(Sources|Tests)/`, to match `\bDate\(\)|\bDate\.now\b|\b(Calendar|TimeZone|Locale)\.current\b`, and to exclude comment and doc-comment matches (AC-11).
**Contract**: The rules pass over the base code (no file at base matches, checked with `git grep`) and over the P1 types. `append(contentsOf:)`, `insert(contentsOf:at:)` and a doc comment that names a banned API do not match.

#### Automated Verification

- Red, then green: the package builds and the Domain tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`, which fails before the new `LocalDay`, `Suggestion`, `ReadinessCategory` and `WellbeingRating` code exists.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 2: Baseline deviation and data completeness

Skill: tdd

Write the parameterized tests first, then the pure baseline computation.

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/BaselineDeviationTests.swift`
**Intent**: Red first. Parameterized synthetic series per signal: in-band today → neutral (AC-2), unfavourable out-of-band → negative, beyond the strong threshold → strong, favourable → positive; samples outside the 28-day window, today's sample and future-dated samples are excluded from the baseline; fewer than 14 distinct days → no baseline, and 14 samples spread over 13 days (one duplicate) → no baseline; same-day HRV and resting-HR samples reduce to the latest `recordedAt`; same-day sleep samples (a main night plus a nap, or several stage segments) sum, so a 7 h night plus a 0.5 h nap is 7.5 h, not 0.5 h (A6, F13); training load sums; an exact duplicate sample counts once; normalized deviations match the formulas in Technical Assumptions (A5); zero-variance series use the 5 % floor; training-load acute:chronic ratio cases, including zero chronic load.

**File**: `Packages/RunReadyKit/Tests/DomainTests/DataCompletenessTests.swift`
**Intent**: Red first. Each missing baseline and each missing today's value for HRV, resting HR and sleep appears in `missing` in a fixed order; a sleep sample whose wake day is yesterday does not count as today's sleep; today's sleep is the sum of today's wake-day samples; a future-dated sample does not count as today's value; training load and wellbeing never make data incomplete.

**File**: `Packages/RunReadyKit/Tests/DomainTests/RecoveryFixtures.swift`
**Intent**: Synthetic, deterministic series builders around a fixed day (2026-12-01, UTC Gregorian calendar), with fixed `recordedAt` instants built from `DateComponents`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/DailySeries.swift`
**Intent**: Pure reduction of raw `SignalSample`s to one value per day (sorted, exact duplicates removed, future days dropped; latest value for HRV and resting HR, sum for sleep and training load) per the "One value per signal per day" assumption.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/PersonalBaseline.swift`
**Intent**: Mean, standard deviation and normal band of one signal over the window before a given day, computed over days in ascending order, or `nil` when there are too few days.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/SignalDeviation.swift`
**Intent**: Pure functions turning today's value and a baseline into a `ReadinessFactor` with the signal's unfavourable direction and normalized deviation (A5); the training-load ratio function and its normalized deviation `(ratio − 1.0) / 0.3`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/CompletenessCheck.swift`
**Intent**: Pure function from `RecoveryHistory` and day to `DataCompleteness?` (A2).

#### Automated Verification

- Red, then green: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` fails before the production files exist and passes after.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 3: Readiness evaluator core

Skill: tdd

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/ReadinessEvaluatorTests.swift`
**Intent**: Red first. Incomplete data yields `.incompleteData` with no category or suggestion (AC-3, evaluator side); category and suggestion follow the mapping in Technical Assumptions; factors are ranked by the total order in Implementation Approach, including exact ties broken by signal order; a cross-unit ranking case (A5, F12): an HRV dip of 1.2 band widths ranks below a sleep loss of 1.8 band widths and above a training-load ratio of 1.33 (normalized 1.1), whatever their raw magnitudes in ms, hours and ratio; training load as the only negative factor yields `moderate` / reduce, because it is a recovery factor; evaluating the same inputs on the same fixed day twice, with the input arrays shuffled, and with same-day duplicate samples added, gives equal outcomes (AC-1).

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessEvaluator.swift`
**Intent**: Pure `evaluate(_ inputs: RecommendationInputs, on day: LocalDay, calendar: Calendar) -> ReadinessOutcome` composing the P2 functions; no clock, no randomness, no dictionary-order dependence.

#### Automated Verification

- Red, then green: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 4: Wellbeing and availability in the rules

Skill: tdd

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/WellbeingAvailabilityTests.swift`
**Intent**: Red first. Same inputs with and without a rating ≤ 2 in the window: the suggestion moves one step toward rest and a `wellbeing` factor is listed (AC-4); a rating older than the window, a rating of 3, or a rating ≥ 4 has no effect toward rest; with two ratings on the same day the lowest is used; a low rating yesterday followed by a rating of 4 today uses today's; a rating dated tomorrow is ignored (A6, F13); an unavailable weekday with complete data yields rest, `isAvailableDay == false`, an `availability` factor ranked first, and the category the recovery mapping set, unchanged by the override (A5) (AC-5); an unavailable weekday with incomplete data yields `.incompleteData` with no suggestion (A3, AC-3).

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessEvaluator.swift`
**Intent**: After the completeness check and the recovery mapping, apply the wellbeing shift (suggestion and category, one step) and then the availability override (suggestion only).

#### Automated Verification

- Red, then green: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 5: Decision policy and template rationale

Skill: tdd

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/DecisionPolicyTests.swift`
**Intent**: Red first. Parameterized over keep / reduce / rest: a decision citing a computed factor is final, `decidedBy == .ai`, and the rationale names every valid cited factor (AC-6); empty citations, citations of only non-computed factors and mixed citations (accepted, non-computed and duplicate factors dropped); a rejected decision yields the rules' suggestion with `.rules(.aiCitedNoComputedFactor)` and a template rationale naming the top two ranked factors (AC-7); `.unavailable` and `.failed` yield the rules' suggestion with the matching reason; an unavailable-day assessment with a `.decided(keep)` outcome yields rest and `.rules(.notAnAvailableDay)` (A1, defence in depth); on an all-neutral day `citedFactors` is non-empty; every result carries `decidedBy` and non-empty `citedFactors` (AC-9).

**File**: `Packages/RunReadyKit/Tests/DomainTests/RationaleTemplateTests.swift`
**Intent**: Red first. The template names the top two ranked factors whatever their impact (two negatives; one negative and one neutral; all neutral, for example "HRV and sleep are within your normal range"; a single factor), and on an unavailable day opens with the sentence that today is not an available training day (AC-5, AC-7, F6).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionPolicy.swift`
**Intent**: Pure `resolve(_ assessment: RulesAssessment, outcome: DeciderOutcome) -> DailyRecommendation` and `rulesDecision(_ assessment: RulesAssessment, reason: RulesFallbackReason) -> DailyRecommendation` (ADR-1, A1).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/RationaleTemplate.swift`
**Intent**: Pure text builders for the rules rationale (top two ranked factors, unavailable-day sentence) and the AI rationale suffix that names cited factors.

#### Automated Verification

- Red, then green: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 6: Compute daily recommendation use case

Skill: tdd

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/FakeRecommendationDecider.swift`
**Intent**: An actor-backed fake returning a scripted `DeciderOutcome` and counting calls.

**File**: `Packages/RunReadyKit/Tests/DomainTests/TestClock.swift`
**Intent**: A fixed `AppClock` (2026-12-01 07:00 UTC, Gregorian UTC calendar) local to the test target, built from `DateComponents`, never `Date()` or `Date.now`.

**File**: `Packages/RunReadyKit/Tests/DomainTests/ComputeDailyRecommendationTests.swift`
**Intent**: Red first. Incomplete inputs return `.incompleteData` and the fake records zero calls (AC-3), also on an unavailable weekday (A3); on an unavailable weekday with complete data and a fake scripted to return `.decided(keep)` citing `hrv`, the result is rest, `decidedBy == .rules(.notAnAvailableDay)`, the rationale states today is not an available training day, and the fake records zero calls (AC-5, A1); each `AIUnavailableReason` and `.failed` returns a rules recommendation with a template rationale, without throwing (AC-8); a valid AI decision flows through to the result with `decidedBy == .ai` (AC-6, AC-9); today comes from the clock.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/ComputeDailyRecommendation.swift`
**Intent**: `Sendable` struct with `init(clock: any AppClock, decider: any RecommendationDecider)` and one non-throwing `callAsFunction(_:) async -> DailyRecommendationResult` following the order of checks in Implementation Approach.

#### Automated Verification

- Red, then green: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 7: Live Foundation Models decider and on-device guards

Skill: implement

#### Changes Required

**File**: `Packages/RunReadyKit/Sources/Data/Decision/AIDecisionOutput.swift`
**Intent**: `@Generable` output: a `@Generable` suggestion enum, `citedFactors: [AIFactor]` (a `@Generable` enum of the citable signals) guided with `.minimumCount(1)`, and a short explanation. Never free-text parsing. Wrapped in `#if canImport(FoundationModels)` (A2-FB3.1, A2-FB3.2).

**File**: `Packages/RunReadyKit/Sources/Data/Decision/DecisionPromptBuilder.swift`
**Intent**: Pure builder of the instructions and prompt from a `RulesAssessment` and `PlannedWorkout`: lists factor keys, impacts and the rules' suggestion, asks for keep / reduce / rest with at least one cited key; exposes `citableKeys`. Names no FoundationModels type, builds on every platform and is testable without the model.

**File**: `Packages/RunReadyKit/Sources/Data/Decision/DecisionTimeout.swift`
**Intent**: `withDecisionTimeout(_ timeout: Duration, clock:, operation:) async throws -> T`, a throwing task-group race against a sleep on the injected clock that cancels the loser and throws `DecisionTimeoutError.timedOut` when the deadline wins (A2-FB3.3). A doc comment states that it relies on cooperative cancellation of the operation (A7, F14). Names no FoundationModels type.

**File**: `Packages/RunReadyKit/Sources/Data/Decision/FoundationModelsMapping.swift`
**Intent**: Pure mappings: `SystemLanguageModel.Availability` → `AIUnavailableReason?`, and `AIDecisionOutput` → `AIDecision`. `UnavailableReason` is not `@frozen` in the pinned SDK, so the switch has an `@unknown default` that maps to `.modelNotReady` (A7, F14). Wrapped in `#if canImport(FoundationModels)` (A2-FB3.1).

**File**: `Packages/RunReadyKit/Sources/Data/Decision/LiveFoundationModelsDecider.swift`
**Intent**: `RecommendationDecider` using `SystemLanguageModel.default` only, with `init(timeout: Duration = .seconds(10), clock: some Clock<Duration> = ContinuousClock())`. Checks `availability` before every call; on `.available` opens a fresh `LanguageModelSession(model:instructions:)` and calls `respond(to:generating: AIDecisionOutput.self)` inside `withDecisionTimeout`; `DecisionTimeoutError.timedOut` and any other error return `.failed`. The live branch is wrapped in `#if canImport(FoundationModels)` (A2-FB3.1); the `#else` branch returns `.unavailable(.unsupportedPlatform)`. It never references `PrivateCloudComputeLanguageModel`.

**File**: `Packages/RunReadyKit/Tests/DataTests/FoundationModelsMappingTests.swift`
**Intent**: Tests for the availability mapping (every unavailable reason, written as type-inferred literals such as `.unavailable(.modelNotReady)` or with the explicit FoundationModels type names, both allowed by the lint rule), and the output mapping (every `AIFactor` maps to its `ReadinessSignal`), using synthetic values and no model call. Wrapped in `#if canImport(FoundationModels)` (A2-FB3.1, A2-FB3.2).

**File**: `Packages/RunReadyKit/Tests/DataTests/DecisionPromptBuilderTests.swift`
**Intent**: The prompt contains every factor key of a synthetic assessment and the rules' suggestion; `citableKeys` equals `ReadinessSignal.allCases.map(\.rawValue)`.

**File**: `Packages/RunReadyKit/Tests/DataTests/DecisionTimeoutTests.swift`
**Intent**: With a test clock that never reaches the deadline, an operation that returns immediately yields its value; with a test clock that reaches the deadline, an operation suspended on a one-hour `Task.sleep` makes the call throw `DecisionTimeoutError.timedOut`, and a flag that the operation sets when it observes cancellation (actor-backed or `Mutex`-protected, no `nonisolated(unsafe)`) proves it was cancelled. No assertion on elapsed time (A7, F14).

#### Automated Verification

- The package builds with the `@Generable` macro and the full suite passes via `xcrun swift test --package-path Packages/RunReadyKit`.
- The Data tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter '^DataTests\.'`.
- The on-device and test guards pass via `swiftlint --strict --quiet`.
- Format lint passes via `xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift`.
- Data is iPhone-only (A2-FB3.1): no `os(watchOS)` guard remains in Data and the Watch target links only `Domain`, via `sh -c '! grep -rn "os(watchOS)" Packages/RunReadyKit/Sources/Data && ! grep -A12 "^  RunReadyWatch:" project.yml | grep -q "product: Data"'`.

#### Manual Verification

- Reviewer reads `LiveFoundationModelsDecider.swift` and confirms it uses `SystemLanguageModel.default`, checks availability before each call, bounds the call with the timeout and opens no network path (AC-10, AC-8).

## Testing Strategy

- Domain logic is test-first (AGENTS.md, D-14): P1–P6 are `Skill: tdd`, each with a red run of `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` before the production code exists and a green run after. P7 is `implement` because it is Data code; its pure parts are tested.
- Tests use Swift Testing (`@Test`, `#expect`, parameterized arguments), synthetic series built around 2026-12-01 in a UTC Gregorian calendar, and a `TestClock`. No test touches HealthKit, the network or the real model (AC-11), enforced by `no_real_model_in_tests`; no test reads the real date, enforced by the widened `no_date_init_in_package`. These guards land in P1 (A4), so every step's lint check enforces them.
- Determinism (AC-1) is tested with shuffled inputs and same-day duplicates, which the one-value-per-day reduction makes order-independent.
- Test files sit directly in `Tests/DomainTests/` and `Tests/DataTests/` because the profile's `targeted_test` derives the module from the parent folder name.
- The live decider is verified by building it (macOS; Data is iPhone-only, A2-FB3.1) and by testing its pure mapping, prompt and timeout functions; its model call is not unit-tested by design (architecture D-7, AC-11).
- `full_check` (`xcrun swift test --package-path Packages/RunReadyKit`) runs in P7 and at the runner's local check.

## References

- Frozen requirements: `context/changes/foundation-baseline/handoff/requirements.md`
- Frozen PRD: `context/changes/foundation-baseline/handoff/prd.md` (FR-008, FR-009, FR-012, FR-004, NFRs, Business Logic)
- ADR: `context/changes/foundation-baseline/discovery/adr/ADR-1-ai-decides-with-cited-rules-factors.md`
- Shape notes: `context/changes/foundation-baseline/discovery/shape-notes.md` (DL-1, D-3)
- Architecture: `context/foundation/architecture.md` (D-2, D-3, D-7, D-8, D-12, D-14, D-17, daily recommendation flow)
- Plan reviews: `context/changes/foundation-baseline/reviews/plan-review-r1.md` (F1–F10), `context/changes/foundation-baseline/reviews/plan-review-r2.md` (F11–F14)
- Approver decisions: `context/changes/foundation-baseline/approvals/002-plan.json` (A1–A3), `context/changes/foundation-baseline/approvals/003-plan.json` (A4–A7)
- Ledger: Q-1, Q-2 (decision contract), Q-3 (DL-1 only), Q-4 (stack), Q-5 (scaffold)
- Repository profile: `.cp/repository-profile.yaml` (`full_check`, `targeted_test`, `lint`)

## Progress

### Phase 1: Decision core contracts

#### Automated

- [x] 1.1 Domain tests pass with the new contracts — 0d04edc
- [x] 1.2 SwiftLint and swift-format lint pass — 0d04edc

### Phase 2: Baseline deviation and data completeness

#### Automated

- [x] 2.1 Red then green Domain tests for baseline deviation and completeness — 5425d82
- [x] 2.2 SwiftLint and swift-format lint pass — 5425d82

### Phase 3: Readiness evaluator core

#### Automated

- [x] 3.1 Red then green Domain tests for the evaluator core — 21c569f
- [x] 3.2 SwiftLint and swift-format lint pass — 21c569f

### Phase 4: Wellbeing and availability in the rules

#### Automated

- [x] 4.1 Red then green Domain tests for wellbeing and availability — 37365a3
- [x] 4.2 SwiftLint and swift-format lint pass — 37365a3

### Phase 5: Decision policy and template rationale

#### Automated

- [x] 5.1 Red then green Domain tests for the decision policy — dc5a8e1
- [x] 5.2 SwiftLint and swift-format lint pass — dc5a8e1

### Phase 6: Compute daily recommendation use case

#### Automated

- [x] 6.1 Red then green Domain tests for the use case — ff2d1e3
- [x] 6.2 SwiftLint and swift-format lint pass — ff2d1e3

### Phase 7: Live Foundation Models decider and on-device guards

#### Automated

- [x] 7.1 Full package suite passes — 81b4c6a
- [x] 7.2 Data tests pass — 81b4c6a
- [x] 7.3 SwiftLint guards pass — 81b4c6a
- [x] 7.4 swift-format lint passes — 81b4c6a
- [x] 7.6 Data builds for watchOS — 81b4c6a

#### Manual

- [ ] 7.5 Reviewer confirms the live decider is on-device only
