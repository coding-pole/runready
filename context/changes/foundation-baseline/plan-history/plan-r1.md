---
requirements_sha256: "sha256:89dbd4188aef5f619741f037254f756629b76739783a67149c173f9009f9513f"
base_sha: "6146c22f8039317ed91e683e526394f1b83c55aa"
research_sha256: null
roadmap_sha256: null
milestone: null
slice: null
plan_revision: 1
---

# Plan for the decision core (daily keep / reduce / rest)

## Overview

Deliver shape deliverable DL-1 (Q-3): the Domain recommendation logic of RunReady, with tests and no UI. Deterministic rules compare the runner's recovery signals with their own baseline and produce either a data-completeness outcome or a rules assessment (readiness category, ranked factors, suggested option). An on-device AI decider, behind a Domain protocol, makes the final keep / reduce / rest call and must cite at least one rules factor. A pure `DecisionPolicy` accepts or discards the AI answer and falls back to the rules (ADR-1, Q-1, Q-2, architecture D-7). The live Foundation Models decider sits in `Data`; every test uses fakes, a fixed clock and synthetic inputs.

## Current State Analysis

The scaffold at base `6146c22` has no decision logic:

- `Packages/RunReadyKit/Sources/Domain/AppClock.swift:4` — the `AppClock` protocol (`now`, `calendar`), the only time source (D-17).
- `Packages/RunReadyKit/Sources/Domain/LocalDay.swift:4` — `LocalDay` (year, month, day) with no conversion from `Date` and no weekday.
- `Packages/RunReadyKit/Sources/DemoData/FixedClock.swift:5` — a fixed clock, but `DomainTests` cannot import `DemoData` (`Packages/RunReadyKit/Package.swift:17` gives `DomainTests` only `Domain`).
- `Packages/RunReadyKit/Sources/Data/DataModule.swift:4` — a placeholder; `Data` has no live implementation yet.
- `Packages/RunReadyKit/Package.swift:6` — platforms iOS 27, watchOS 27, macOS 27; tests run with `xcrun swift test` on macOS, no simulator.
- `.swiftlint.yml:19-37` — custom rules `no_print`, `no_date_init_in_package` (Sources only) and `domain_imports_foundation_only`.
- Repository profile: `targeted_test` resolves the module from the **parent directory name** of the target file (`basename(dirname($1))`), so test files must sit directly in `Tests/DomainTests/` or `Tests/DataTests/`, never in a subfolder.
- Pinned SDK (Xcode, MacOSX27.2 / iPhoneOS27.2): `FoundationModels` exposes `SystemLanguageModel.default`, `.availability` with `.available` / `.unavailable(.deviceNotEligible | .appleIntelligenceNotEnabled | .modelNotReady)`, `LanguageModelSession(model:instructions:)`, `respond(to:generating:)`, `@Generable`, `@Guide` (including `.anyOf([String])`), and `LanguageModelSession.GenerationError`. All are `@available(watchOS, unavailable)`, although the framework directory exists in the watchOS SDK, so `#if canImport(FoundationModels)` alone is not a sufficient guard. The SDK also ships `PrivateCloudComputeLanguageModel`, a server-side model, which this change must never use (AC-10). The `FoundationModelsMacros` plugin is present at `MacOSX.platform/Developer/usr/lib/swift/host/plugins/`.

## Desired End State

- `ComputeDailyRecommendation` (a `Sendable` use case with `AppClock` and a `RecommendationDecider` injected through `init`) takes `RecommendationInputs` and returns a `DailyRecommendationResult`: `.incompleteData(DataCompleteness)` or `.recommendation(DailyRecommendation)`. It never throws.
- `ReadinessEvaluator` (pure) produces the same `ReadinessOutcome` for the same inputs and day (AC-1); factors come from baseline deviations (AC-2); insufficient inputs yield `DataCompleteness` listing what is missing (AC-3); a low recent wellbeing rating shifts the suggestion toward rest and is a named factor (AC-4); an unavailable day yields rest with a rationale that says so (AC-5).
- `DecisionPolicy` (pure) accepts an AI decision only when it cites at least one computed factor (AC-6), otherwise uses the rules' suggestion with a template rationale (AC-7), also when the AI is unavailable or failed (AC-8), and records `decidedBy` and the cited factors (AC-9).
- `LiveFoundationModelsDecider` in `Data/Decision` uses only the on-device `SystemLanguageModel.default`, checks availability before every call, uses `@Generable` output, and maps every error to a non-throwing outcome (AC-8). No decision code references a networking API (AC-10).
- All of this is covered by Swift Testing tests with synthetic, deterministic inputs and a fixed date; no test references the real model (AC-11).

## What We're NOT Doing

- Any user interface: Today screen, Watch app and Demo Mode screens are later deliverables (D-3; shape DL-2).
- Reading real data from Apple Health, Strava or Garmin; this change works from supplied inputs (shape DL-3, DL-6).
- Capturing wellbeing ratings and syncing them between iPhone and Watch (shape DL-4).
- The onboarding and weekly interviews and the weekly plan sketch (shape DL-5).
- Persisting recommendations.
- Tuning the rules' thresholds against real-world data; this change uses documented, synthetic-tested thresholds.
- Also not in this plan: registering a `DependencyKey` for the decider (swift-dependencies is not yet a package dependency; wiring belongs to DL-2), the `Logging` protocol (D-18), DemoData fixtures for Demo Mode, and any edit to `project.yml` or `Package.swift`.

## Implementation Approach

Work inside the `RunReadyKit` package only, inward first: contracts (P1), then the pure rules test-first (P2 baseline deviation and completeness, P3 evaluator core, P4 wellbeing and availability), then the pure policy test-first (P5), then the use case test-first (P6), and last the live Foundation Models decider and the structural guards (P7).

Design decisions derived from the code and the architecture (no ledger question needed):

- **Decider contract.** `protocol RecommendationDecider: Sendable { func decide(_ assessment: RulesAssessment, workout: PlannedWorkout) async -> DeciderOutcome }`. `DeciderOutcome` is `.decided(AIDecision)`, `.unavailable(AIUnavailableReason)` or `.failed`. It is non-throwing, so no AI error can reach a caller (AC-8); the live implementation catches inside. This matches D-12 (missing capability is a result, not an error) and keeps Domain free of FoundationModels types.
- **Factor identity.** `ReadinessSignal` is a `String`-raw enum (`hrv`, `restingHeartRate`, `sleep`, `trainingLoad`, `wellbeing`, `availability`); a `ReadinessFactor` is identified by its signal key. The AI cites keys; the policy validates them against the assessment's factors.
- **Factors include every evaluated signal**, each with an `impact` (`negative`, `neutral`, `positive`) and a signed deviation, ranked negative-first, then by deviation size, then by signal order (a total order, so ranking is deterministic, AC-1). A signal inside the normal band is `neutral` and never `negative` (AC-2).
- **Rationale ownership.** `DecisionPolicy` composes the final `Rationale` so that it always names the cited factors: for an accepted AI decision, the AI's explanation plus the display names of the valid cited factors (AC-6); for the rules, `RationaleTemplate` naming the top factors (at most two negative ones, or "all signals within your normal range"), and, on an unavailable day, a sentence that today is not an available training day (AC-5, AC-7).
- **Mixed citations.** Cited keys are de-duplicated; unknown keys are dropped; the decision is accepted when at least one known key remains (AC-6), discarded when none remains (AC-7).
- **Use case inputs.** `ComputeDailyRecommendation.callAsFunction(_ inputs: RecommendationInputs) async -> DailyRecommendationResult`. Today is derived from `AppClock` (`LocalDay(date:calendar:)`). Repository protocols for recovery, ratings and plan arrive with DL-3/DL-4/DL-5, which will feed `RecommendationInputs`.
- **Test doubles live in the test targets** (`FakeRecommendationDecider`, `TestClock` in `Tests/DomainTests/`), because `DomainTests` does not depend on `DemoData` and changing that needs a manifest edit.
- **Watch safety.** Live Foundation Models code is wrapped in `#if canImport(FoundationModels) && !os(watchOS)`; the SDK marks the API unavailable on watchOS although the module exists there.

## Technical Assumptions

Thresholds are named, documented constants in `Domain/Readiness/ReadinessThresholds.swift`, chosen for this change and tested only with synthetic data (ticket exclusion: no real-world tuning). The plan adopts:

- **Baseline window:** the 28 local days before today (today excluded). A signal has a baseline when it has at least 14 samples in that window.
- **Normal band:** baseline mean ± max(1.0 × standard deviation, 5 % of the mean). Inside the band → `neutral`; outside on the unfavourable side → `negative`; outside on the favourable side → `positive`. Beyond 2.0 standard deviations (or 2 × the floor) a negative factor is `strong`.
- **Unfavourable direction:** HRV lower, resting heart rate higher, sleep duration lower.
- **Training load:** acute:chronic ratio = sum of the last 7 days' load / (sum of the 28-day window's load / 4). Above 1.3 → negative, above 1.5 → strong, below 0.8 → positive. Days without a workout count as zero load, so training load never makes the data incomplete. A chronic load of zero makes the factor `neutral`.
- **Data completeness:** HRV, resting heart rate and sleep each need a baseline and a value for today. Any of these missing yields `DataCompleteness` listing each missing item (`baseline(signal)` or `today(signal)`) and no category or suggestion (AC-3). This is the conservative reading of "insufficient inputs" in AC-3, chosen so that missing data is never shown as poor recovery (PRD NFR). The reviewer should check this reading.
- **Category and suggestion:** no negative factor → `high` / keep; exactly one non-strong negative recovery factor → `moderate` / reduce; two or more negative factors, or any strong one → `low` / rest.
- **Wellbeing:** ratings are 1–5. The most recent rating within the last 2 days (today included) that is ≤ 2 is a negative `wellbeing` factor and moves the suggestion one step toward rest (keep → reduce → rest; rest stays rest) and lowers the category one step (AC-4). A rating ≥ 4 is `positive` but never moves the suggestion toward keep. No rating in the window → no wellbeing factor.
- **Availability:** `Availability.availableWeekdays` holds `Calendar` weekday numbers (1–7). When today's weekday is not in it, the suggestion is rest, an `availability` factor is added at rank 1, and the template rationale states that today is not an available training day (AC-5). Recovery factors are still computed and listed.
- **Planned workout:** `RecommendationInputs` carries a non-optional `PlannedWorkout` for today; a day without a planned session is expressed through availability, which the plan sketch (DL-5) will own.
- **Foundation Models in `swift test`:** the `@Generable` macro builds under `xcrun swift test` on macOS from the platform plugin directory. P7 verifies this with a package build; if it fails, P7 stops as a blocked step rather than dropping `@Generable`.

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
```

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P3 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Evaluating the same synthetic inputs on the same fixed day twice yields equal outcomes; ties are ranked by a total order |
| AC-2 | P2 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Parameterized deviation tests per signal: in-band values are neutral, out-of-band unfavourable values negative, favourable values positive |
| AC-3 | P6 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Missing baseline or today's value yields `.incompleteData` listing each missing item, no category or suggestion, and the spy decider records zero calls |
| AC-4 | P4 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Same inputs with and without a rating ≤ 2: the suggestion moves one step toward rest and a `wellbeing` factor is listed |
| AC-5 | P4 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Unavailable weekday yields rest, an `availability` factor first, and a rationale stating today is not an available training day |
| AC-6 | P5 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | For each of keep / reduce / rest, an AI decision citing a computed factor is final and the rationale names the cited factor(s) |
| AC-7 | P5 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Empty and unknown-only citations are discarded; the rules' suggestion is final with a template rationale naming the top factors |
| AC-8 | P6 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Fake decider returning each unavailable reason and `.failed` yields the rules' suggestion, a template rationale and a non-throwing result |
| AC-9 | P5 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Every final recommendation carries `decidedBy` (`.ai` or `.rules(reason)`) and its cited factors |
| AC-10 | P7 | automated: `swiftlint --strict --quiet` | The `no_network_in_decision` rule passes over Domain and `Data/Decision`; the live decider uses `SystemLanguageModel.default` only |
| AC-11 | P7 | automated: `xcrun swift test --package-path Packages/RunReadyKit` | The full package suite passes; the `no_real_model_in_tests` and `no_date_init_in_package` rules (now covering Tests) pass under `swiftlint --strict --quiet` |

## Phase 1: Decision core contracts

Skill: implement

Add the Domain value types and the decider protocol that the later steps fill with behaviour. Only trivial behaviour lives here (`LocalDay` conversions, `Suggestion.towardRest`), each with a test.

#### Changes Required

**File**: `Packages/RunReadyKit/Sources/Domain/LocalDay.swift`
**Intent**: Add `init(date:calendar:)` and `weekday(in:)` and `adding(days:in:)`, so Domain derives days from `AppClock` without midnight `Date` arithmetic (D-17).
**Contract**: Pure functions of the given `Calendar`; never `Calendar.current`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessSignal.swift`
**Intent**: Enum of the six factor sources with a stable `String` raw value (the citation key) and a display name.
**Contract**: `enum ReadinessSignal: String, CaseIterable, Sendable, Codable`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/SignalSample.swift`
**Intent**: One value of one signal on one `LocalDay`.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/RecoveryHistory.swift`
**Intent**: Per-signal sample series (HRV ms, resting HR bpm, sleep hours, daily training load), today included.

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
**Intent**: Signal, impact, signed deviation, `isStrong`; identified by the signal key.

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
**Intent**: The AI's suggestion, cited factor keys (`[String]`, unvalidated) and explanation text.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/AIUnavailableReason.swift`
**Intent**: `deviceNotEligible`, `appleIntelligenceNotEnabled`, `modelNotReady`, `unsupportedPlatform`.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/DeciderOutcome.swift`
**Intent**: `.decided(AIDecision)`, `.unavailable(AIUnavailableReason)`, `.failed`.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/RecommendationDecider.swift`
**Intent**: The non-throwing decider protocol (see Implementation Approach).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/RulesFallbackReason.swift`
**Intent**: Why the rules decided: `aiUnavailable(AIUnavailableReason)`, `aiFailed`, `aiCitedNoComputedFactor`.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionSource.swift`
**Intent**: `.ai` or `.rules(RulesFallbackReason)` (AC-9).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/Rationale.swift`
**Intent**: Display text plus the factor keys it names.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/DailyRecommendation.swift`
**Intent**: Day, category, final suggestion, rationale, all factors, `decidedBy`, `citedFactors: [ReadinessSignal]`.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/DailyRecommendationResult.swift`
**Intent**: `.incompleteData(DataCompleteness)` or `.recommendation(DailyRecommendation)`.

**File**: `Packages/RunReadyKit/Tests/DomainTests/LocalDayTests.swift`
**Intent**: Add tests for the date conversion, weekday and day arithmetic with a fixed UTC Gregorian calendar.

**File**: `Packages/RunReadyKit/Tests/DomainTests/SuggestionTests.swift`
**Intent**: Test `towardRest()`, `ReadinessCategory.lowered()` and the `WellbeingRating` range check.

All types are `public`, `Sendable`, `Equatable` value types; Domain imports Foundation only.

#### Automated Verification

- The package builds and the Domain tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 2: Baseline deviation and data completeness

Skill: tdd

Write the parameterized tests first, then the pure baseline computation.

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/BaselineDeviationTests.swift`
**Intent**: Red first. Parameterized synthetic series per signal: in-band today → neutral (AC-2), unfavourable out-of-band → negative, beyond the strong threshold → strong, favourable → positive; samples outside the 28-day window and today's sample are excluded from the baseline; fewer than 14 samples → no baseline; zero-variance series use the 5 % floor; training-load acute:chronic ratio cases, including zero chronic load.

**File**: `Packages/RunReadyKit/Tests/DomainTests/DataCompletenessTests.swift`
**Intent**: Red first. Each missing baseline and each missing today's value for HRV, resting HR and sleep appears in `missing` in a fixed order; training load and wellbeing never make data incomplete.

**File**: `Packages/RunReadyKit/Tests/DomainTests/RecoveryFixtures.swift`
**Intent**: Synthetic, deterministic series builders around a fixed day (2026-12-01, UTC Gregorian calendar).

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/PersonalBaseline.swift`
**Intent**: Mean, standard deviation and normal band of one signal over the window before a given day, or `nil` when there are too few samples.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/SignalDeviation.swift`
**Intent**: Pure functions turning today's value and a baseline into a `ReadinessFactor` with the signal's unfavourable direction; the training-load ratio function.

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/CompletenessCheck.swift`
**Intent**: Pure function from `RecoveryHistory` and day to `DataCompleteness?`.

#### Automated Verification

- Red, then green: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` fails before the production files exist and passes after.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 3: Readiness evaluator core

Skill: tdd

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/ReadinessEvaluatorTests.swift`
**Intent**: Red first. Incomplete data yields `.incompleteData` with no category or suggestion (AC-3, evaluator side); category and suggestion follow the mapping in Technical Assumptions; factors are ranked negative-first, then by deviation size, then by signal order; evaluating the same inputs on the same fixed day twice (and with the input arrays shuffled) gives equal outcomes (AC-1).

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessEvaluator.swift`
**Intent**: Pure `evaluate(_ inputs: RecommendationInputs, on day: LocalDay, calendar: Calendar) -> ReadinessOutcome` composing the P2 functions; no clock, no randomness, no dictionary-order dependence.

#### Automated Verification

- Red, then green: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 4: Wellbeing and availability in the rules

Skill: tdd

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/WellbeingAvailabilityTests.swift`
**Intent**: Red first. Same inputs with and without a rating ≤ 2 in the last 2 days: the suggestion moves one step toward rest and a `wellbeing` factor is listed (AC-4); a rating older than 2 days or ≥ 3 has no effect toward rest; an unavailable weekday yields rest with an `availability` factor ranked first (AC-5).

**File**: `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessEvaluator.swift`
**Intent**: Apply the wellbeing shift and the availability override after the recovery mapping.

#### Automated Verification

- Red, then green: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 5: Decision policy and template rationale

Skill: tdd

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/DecisionPolicyTests.swift`
**Intent**: Red first. Parameterized over keep / reduce / rest: a decision citing a computed factor is final, `decidedBy == .ai`, and the rationale names every valid cited factor (AC-6); empty citations, unknown-only citations and mixed citations (accepted, unknown keys dropped); a rejected decision yields the rules' suggestion with `.rules(.aiCitedNoComputedFactor)` and a template rationale naming the top factors (AC-7); `.unavailable` and `.failed` yield the rules' suggestion with the matching reason; every result carries `decidedBy` and `citedFactors` (AC-9).

**File**: `Packages/RunReadyKit/Tests/DomainTests/RationaleTemplateTests.swift`
**Intent**: Red first. Template naming at most two negative factors, the "within your normal range" case, and the unavailable-day sentence (AC-5).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionPolicy.swift`
**Intent**: Pure `resolve(_ assessment: RulesAssessment, outcome: DeciderOutcome) -> DailyRecommendation` (ADR-1).

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/RationaleTemplate.swift`
**Intent**: Pure text builders for the rules rationale and the AI rationale suffix that names cited factors.

#### Automated Verification

- Red, then green: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 6: Compute daily recommendation use case

Skill: tdd

#### Changes Required

**File**: `Packages/RunReadyKit/Tests/DomainTests/FakeRecommendationDecider.swift`
**Intent**: An actor-backed fake returning a scripted `DeciderOutcome` and counting calls.

**File**: `Packages/RunReadyKit/Tests/DomainTests/TestClock.swift`
**Intent**: A fixed `AppClock` (2026-12-01 07:00 UTC, Gregorian UTC calendar) local to the test target.

**File**: `Packages/RunReadyKit/Tests/DomainTests/ComputeDailyRecommendationTests.swift`
**Intent**: Red first. Incomplete inputs return `.incompleteData` and the fake records zero calls (AC-3); each `AIUnavailableReason` and `.failed` returns a rules recommendation with a template rationale, without throwing (AC-8); a valid AI decision flows through to the result with `decidedBy == .ai` (AC-6, AC-9); today comes from the clock.

**File**: `Packages/RunReadyKit/Sources/Domain/Recommendation/ComputeDailyRecommendation.swift`
**Intent**: `Sendable` struct with `init(clock: any AppClock, decider: any RecommendationDecider)` and one non-throwing `callAsFunction(_:) async -> DailyRecommendationResult`: evaluate, skip the decider on incomplete data, otherwise ask the decider and resolve through `DecisionPolicy`.

#### Automated Verification

- Red, then green: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests`.

## Phase 7: Live Foundation Models decider and on-device guards

Skill: implement

#### Changes Required

**File**: `Packages/RunReadyKit/Sources/Data/Decision/AIDecisionOutput.swift`
**Intent**: `@Generable` output: a `@Generable` suggestion enum, `citedFactors: [String]` guided with `.anyOf` the signal keys and a minimum count of 1, and a short explanation. Never free-text parsing.

**File**: `Packages/RunReadyKit/Sources/Data/Decision/DecisionPromptBuilder.swift`
**Intent**: Pure builder of the instructions and prompt from a `RulesAssessment` and `PlannedWorkout`: lists factor keys, impacts and the rules' suggestion, asks for keep / reduce / rest with at least one cited key. Builds on every platform so it is testable without the model.

**File**: `Packages/RunReadyKit/Sources/Data/Decision/FoundationModelsMapping.swift`
**Intent**: Pure mappings: `SystemLanguageModel.Availability` → `AIUnavailableReason?`, and `AIDecisionOutput` → `AIDecision`.

**File**: `Packages/RunReadyKit/Sources/Data/Decision/LiveFoundationModelsDecider.swift`
**Intent**: `RecommendationDecider` using `SystemLanguageModel.default` only. Checks `availability` before every call; on `.available` opens a fresh `LanguageModelSession(model:instructions:)` and calls `respond(to:generating: AIDecisionOutput.self)`; catches every error and returns `.failed`. On watchOS (no Foundation Models) it returns `.unavailable(.unsupportedPlatform)`. Live code is wrapped in `#if canImport(FoundationModels) && !os(watchOS)`. It never references `PrivateCloudComputeLanguageModel`.

**File**: `Packages/RunReadyKit/Tests/DataTests/FoundationModelsMappingTests.swift`
**Intent**: Tests for the availability mapping (every unavailable reason), the output mapping and the prompt builder (contains every factor key and the rules' suggestion), using synthetic assessments and no model call.

**File**: `.swiftlint.yml`
**Intent**: Add custom rule `no_network_in_decision` (error) over `Packages/RunReadyKit/Sources/Domain/` and `Packages/RunReadyKit/Sources/Data/Decision/` banning `URLSession`, `URLRequest`, `NWConnection`, `import Network` and `PrivateCloudComputeLanguageModel` (AC-10); add `no_real_model_in_tests` (error) over `Packages/RunReadyKit/Tests/` banning `SystemLanguageModel`, `LanguageModelSession` and `LiveFoundationModelsDecider` (AC-11); widen `no_date_init_in_package` to include `Packages/RunReadyKit/Tests/` so tests use a fixed date (AC-11). No existing rule is relaxed.

#### Automated Verification

- The package builds with the `@Generable` macro and the full suite passes via `xcrun swift test --package-path Packages/RunReadyKit`.
- The Data tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter '^DataTests\.'`.
- The on-device and test guards pass via `swiftlint --strict --quiet`.
- Format lint passes via `xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift`.

#### Manual Verification

- Reviewer reads `LiveFoundationModelsDecider.swift` and confirms it uses `SystemLanguageModel.default`, checks availability before each call and opens no network path (AC-10, AC-8).

## Testing Strategy

- Domain logic is test-first (AGENTS.md, D-14): P2–P6 are `Skill: tdd`, each with a red run of `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` before the production code exists and a green run after.
- Tests use Swift Testing (`@Test`, `#expect`, parameterized arguments), synthetic series built around 2026-12-01 in a UTC Gregorian calendar, and a `TestClock`. No test touches HealthKit, the network or the real model (AC-11), enforced by `no_real_model_in_tests`.
- Test files sit directly in `Tests/DomainTests/` and `Tests/DataTests/` because the profile's `targeted_test` derives the module from the parent folder name.
- The live decider is verified by building it and by testing its pure mapping and prompt functions; its model call is not unit-tested by design (architecture D-7).
- `full_check` (`xcrun swift test --package-path Packages/RunReadyKit`) runs in P7 and at the runner's local check.

## References

- Frozen requirements: `context/changes/foundation-baseline/handoff/requirements.md`
- Frozen PRD: `context/changes/foundation-baseline/handoff/prd.md` (FR-008, FR-009, FR-012, FR-004, NFRs, Business Logic)
- ADR: `context/changes/foundation-baseline/discovery/adr/ADR-1-ai-decides-with-cited-rules-factors.md`
- Shape notes: `context/changes/foundation-baseline/discovery/shape-notes.md` (DL-1, D-3)
- Architecture: `context/foundation/architecture.md` (D-2, D-3, D-7, D-8, D-12, D-14, D-17, daily recommendation flow)
- Ledger: Q-1, Q-2 (decision contract), Q-3 (DL-1 only), Q-4 (stack), Q-5 (scaffold)
- Repository profile: `.cp/repository-profile.yaml` (`full_check`, `targeted_test`, `lint`)

## Progress

### Phase 1: Decision core contracts

#### Automated

- [ ] 1.1 Domain tests pass with the new contracts
- [ ] 1.2 SwiftLint and swift-format lint pass

### Phase 2: Baseline deviation and data completeness

#### Automated

- [ ] 2.1 Red then green Domain tests for baseline deviation and completeness
- [ ] 2.2 SwiftLint and swift-format lint pass

### Phase 3: Readiness evaluator core

#### Automated

- [ ] 3.1 Red then green Domain tests for the evaluator core
- [ ] 3.2 SwiftLint and swift-format lint pass

### Phase 4: Wellbeing and availability in the rules

#### Automated

- [ ] 4.1 Red then green Domain tests for wellbeing and availability
- [ ] 4.2 SwiftLint and swift-format lint pass

### Phase 5: Decision policy and template rationale

#### Automated

- [ ] 5.1 Red then green Domain tests for the decision policy
- [ ] 5.2 SwiftLint and swift-format lint pass

### Phase 6: Compute daily recommendation use case

#### Automated

- [ ] 6.1 Red then green Domain tests for the use case
- [ ] 6.2 SwiftLint and swift-format lint pass

### Phase 7: Live Foundation Models decider and on-device guards

#### Automated

- [ ] 7.1 Full package suite passes
- [ ] 7.2 Data tests pass
- [ ] 7.3 SwiftLint guards pass
- [ ] 7.4 swift-format lint passes

#### Manual

- [ ] 7.5 Reviewer confirms the live decider is on-device only
