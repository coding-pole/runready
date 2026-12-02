<!-- PLAN-REVIEW-REPORT -->
# Review of the decision core plan (daily keep / reduce / rest)

- **Plan**: context/changes/foundation-baseline/plan.md
- **Plan sha256**: sha256:0ab0bcb05e1575ec201d723d95786ae41a33ca5606f545420d10b1ee7fb19b75
- **Plan revision**: 1
- **Review round**: r1
- **Requirements sha256**: sha256:89dbd4188aef5f619741f037254f756629b76739783a67149c173f9009f9513f
- **Base**: 6146c22f8039317ed91e683e526394f1b83c55aa
- **Previous review**: none
- **Attempt**: plan-review-plan-review-a1
- **Mode**: Deep
- **Date**: 2026-12-01
- **Verdict**: REVISE
- **Findings**: 1 critical 5 warnings 4 observations
- **Blocking**: F1, F2, F3, F4, F5, F6

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | FAIL | F1: an available AI can return keep on an unavailable day and the policy accepts it, so AC-5 can fail in the shipped flow while every fake-based test passes. F6: the all-neutral rules rationale names no factor (AC-7). |
| Lean Execution | PASS | All work stays in RunReadyKit; deferring the `DependencyKey`, `Logging` and DemoData wiring to DL-2 is lean and matches the exclusions. |
| Architectural Fitness | WARNING | F4: P1 adds Domain logic as `Skill: implement` against the binding AGENTS.md test-first rule. F10: silent drift from architecture.md D-7 flow. |
| Blind Spots | WARNING | F2 (AC-3 completeness reading is a product choice), F3 (unavailable day with incomplete data is undecided), F9 (tie cases and float determinism). |
| Plan Completeness | WARNING | F5: the `no_real_model_in_tests` rule as written collides with P7's own mapping tests. F7, F8: lint denylists and the watchOS guard are narrower than the plan claims. |

## Grounding

Grounding: 7/7 paths ✓, 14/14 symbols ✓, brief↔plan ✓

Paths checked at base `6146c22`: `Packages/RunReadyKit/Sources/Domain/AppClock.swift:4`, `Packages/RunReadyKit/Sources/Domain/LocalDay.swift:4`, `Packages/RunReadyKit/Sources/DemoData/FixedClock.swift:5`, `Packages/RunReadyKit/Sources/Data/DataModule.swift:4`, `Packages/RunReadyKit/Package.swift:6` and `:17-18` (`DomainTests` depends only on `Domain`, `DataTests` on `Data` and `Domain`), `.swiftlint.yml:23-34`, `Packages/RunReadyKit/Tests/DomainTests/LocalDayTests.swift:4`.

Symbols checked: `AppClock`, `LocalDay`, `FixedClock`; the profile's `targeted_test` template (`basename "$(dirname "$1")"`, so flat test folders are required and every multi-file red run in P2-P6 stays inside `DomainTests`); `no_date_init_in_package` (regex `\bDate\(\)` only, Sources only) and `domain_imports_foundation_only`; in the pinned MacOSX27.2 FoundationModels interface: `SystemLanguageModel.Availability` (`@frozen`, `.available` / `.unavailable(UnavailableReason)` with `deviceNotEligible`, `appleIntelligenceNotEnabled`, `modelNotReady`), `@available(watchOS, unavailable)` on `SystemLanguageModel` and `LanguageModelSession`, `LanguageModelSession.init(model:tools:instructions:)`, `respond(to:generating:)`, `macro Generable`, `macro Guide`, `GenerationGuide.anyOf` (String only), `.element(_:)`, `.minimumCount(_:)` (arrays, also watchOS 27), `PrivateCloudComputeLanguageModel` (with a `networkFailure` error case), and `libFoundationModelsMacros.dylib` in `MacOSX.platform/Developer/usr/lib/swift/host/plugins/`. `project.yml:53-54`: the Watch target links only `Domain`, so `Data` is not built for watchOS today.

Deep verification (done inline): the riskiest claim, that `@Generable` builds under `xcrun swift test` on macOS, was verified with a throwaway probe package in the session scratchpad (outside the worktree): a `@Generable` enum and struct with `@Guide(.element(.anyOf([...])), .minimumCount(1))` plus a Swift Testing test passed with `xcrun swift test`. The guard `#if canImport(FoundationModels) && !os(watchOS)` is the right shape for the package's platforms (iOS, watchOS, macOS; no tvOS or visionOS). Blast radius: `LocalDay` is referenced only by `LocalDayTests.swift:5` and the onboarding evidence; the P1 additions are additive. Brief and plan agree on phases, skills, scope and decisions.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | No manual mappings |
| M5 | pass | Every File path is inside scope |
| M6 | skipped | First review round |
| M7 | pass | No roadmap pins |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | pass | All six snapshot exclusions are carried |
| M11 | advisory | 49 new-file paths, all intentional creations under `Sources/Domain/{Readiness,Recommendation,Plan}/`, `Sources/Data/Decision/` and the flat `Tests/DomainTests/` / `Tests/DataTests/` folders; no wrong path to existing code |

## UI QA States

The plan has no `ui-qa` rows; the snapshot has no `(UI)` criteria.

## Prior Findings

None on the first round.

## Findings

### F1 — The AI can override rest on an unavailable day

- **Severity**: CRITICAL
- **Impact**: HIGH — AC-5 can be unmet in the real flow while every test passes, because tests only use a fake decider
- **Dimension**: End-State Alignment
- **Location**: P4 (availability override), P5 `DecisionPolicy.resolve`, P6 `ComputeDailyRecommendation`
- **AC**: AC-5
- **Detail**: AC-5 says that on a non-available day "the suggestion is rest and the rationale says so", which is the final suggestion, unlike AC-4, which speaks of "the rules' suggestion". The plan applies availability only inside the evaluator (P4) and then, in P6, still asks the decider; P5 accepts any AI decision that cites one computed factor, of any of keep / reduce / rest, and composes the rationale from the AI explanation plus the cited factor names. An available model can therefore return keep citing `hrv` on a non-training day and it becomes final, with a rationale that need not mention availability. The unavailable-day sentence exists only in the rules template. No P5/P6 test covers an AI decision on an unavailable day.
- **Fix**: State in Implementation Approach that availability is a hard constraint: on an unavailable day `ComputeDailyRecommendation` skips the decider (new `RulesFallbackReason.notAnAvailableDay`, so AC-9 still records the source) and the rules' rest stands with the template rationale. Add a P6 test where the fake decider returns keep on an unavailable weekday and the result is rest, `decidedBy == .rules(.notAnAvailableDay)`, the rationale states that today is not an available training day, and the fake records zero calls. Map AC-5 to P4 and P6.
- **Decision**: PENDING

### F2 — The AC-3 completeness rule is a product decision made inside the plan

- **Severity**: WARNING
- **Impact**: MEDIUM — it decides how often a real user gets no recommendation at all; cheap to change now, costly once the UI and fixtures depend on it
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions, "Data completeness" and "Baseline window"; P2 `CompletenessCheck`
- **AC**: AC-3
- **Detail**: The plan requires all three of HRV, resting heart rate and sleep to have 14 of 28 days of baseline and a value for today, otherwise no category at all. It fits the PRD NFR ("missing data is never presented as poor recovery") and AC-3, but it is not the only reading. FR-008 says the user sees a category "with data completeness and the factors behind it", which suggests a category can coexist with partial data. The plan has no completeness signal on an assessed result. The all-or-nothing rule also means that a runner who does not wear the watch overnight never gets a recommendation, and "a value for today" is undefined for sleep (which night counts as today's?) and for HRV at the 07:00 test-clock time. The 14/28 numbers are technical thresholds and fine as named constants. Which signals are mandatory is a product choice, and nothing in the ledger records it (`planHandoff` says "no new ledger questions").
- **Fix**: The approver confirms the reading in the approval note, or `cp-plan` records it as a ledger question answered through `cp answer`. Recommended answer: accept the conservative all-three rule for DL-1 (it matches the NFR and AC-3, and the thresholds sit in `ReadinessThresholds`). Add one Technical Assumptions line that defines "today's value" per signal (sleep = the night that ends on today's `LocalDay`; HRV and resting HR = a sample dated today) and note FR-008's partial-completeness display as a DL-2 follow-up.
- **Decision**: PENDING

### F3 — Unavailable day with incomplete data is undecided

- **Severity**: WARNING
- **Impact**: MEDIUM — AC-3 and AC-5 contradict each other in this case, and the implementer would pick a winner by evaluator ordering
- **Dimension**: Blind Spots
- **Location**: P3 evaluator (completeness first), P4 ("apply ... after the recovery mapping")
- **AC**: AC-3
- **Detail**: AC-3 demands "no rest/reduce suggestion" when data is insufficient, and AC-5 demands rest on an unavailable day. When both hold, the plan's ordering yields `.incompleteData`, so AC-5 is unmet, but neither the plan nor any test states or pins this. An unavailable-day rest does not depend on recovery data, so the opposite choice is also defensible.
- **Fix**: Decide and record it in Technical Assumptions, then add a P4 test that pins it. Recommended: the data-completeness outcome wins (AC-3 is explicit about "no rest suggestion", and the plan's ordering already does this). The approver may choose the reverse in the approval note.
- **Decision**: PENDING

### F4 — P1 adds Domain logic outside test-first

- **Severity**: WARNING
- **Impact**: LOW — a one-word change, or moving three helpers into P2
- **Dimension**: Architectural Fitness
- **Location**: Phase 1 (`Skill: implement`), `LocalDay.swift`, `Suggestion.swift`, `ReadinessCategory.swift`, `WellbeingRating.swift`
- **Detail**: AGENTS.md (Tests and tooling, marked binding) says "Domain logic is written test-first". P1 is `implement` but adds real behaviour: `LocalDay.init(date:calendar:)`, `weekday(in:)` and `adding(days:in:)` (time-zone sensitive), `towardRest()`, `lowered()` and the `WellbeingRating` range check. The plan itself writes tests for them, so test-first is feasible: `targeted_test` exists and `LocalDayTests.swift` / `SuggestionTests.swift` are inside `allowed` and `paths.tests`. P7 being `implement` is compliant, because it is Data code and the rule covers Domain.
- **Fix**: Fix A ⭐ Recommended: declare P1 `Skill: tdd`, with `LocalDayTests.swift` and `SuggestionTests.swift` written red first (a compile failure counts as a red run). Fix B: keep P1 as pure type declarations and move the `LocalDay` helpers, `towardRest`, `lowered` and the rating range check into P2's red-first tests.
- **Decision**: PENDING

### F5 — `no_real_model_in_tests` bans a type name that P7's own tests need

- **Severity**: WARNING
- **Impact**: MEDIUM — the implementer must either contort the tests or weaken the rule, and AGENTS.md forbids weakening a check
- **Dimension**: Plan Completeness
- **Location**: P7 `.swiftlint.yml` rule and `Tests/DataTests/FoundationModelsMappingTests.swift`
- **AC**: AC-11
- **Detail**: The rule bans the tokens `SystemLanguageModel`, `LanguageModelSession` and `LiveFoundationModelsDecider` anywhere under `Tests/`. P7 also asks for availability-mapping tests over "every unavailable reason". A parameterized Swift Testing test naturally declares `SystemLanguageModel.Availability.UnavailableReason` in its signature or argument list, which the rule rejects. Only type-inferred literals (`.unavailable(.modelNotReady)`) pass; the probe confirmed that they compile. The rule targets a type name rather than the behaviour AC-11 forbids, which is calling the model.
- **Fix**: Ban the call sites instead: `SystemLanguageModel\.default`, `LanguageModelSession\s*\(`, `\.respond\(to:`, `LiveFoundationModelsDecider\s*\(` and `PrivateCloudComputeLanguageModel`. Alternatively, have the mapping take the Domain-side reason through a plain function with no FoundationModels type at the test boundary. State the chosen pattern in P7.
- **Decision**: PENDING

### F6 — The all-neutral rules rationale names no factor

- **Severity**: WARNING
- **Impact**: MEDIUM — on the most common day (everything normal) the rules rationale breaks AC-7 and PRD FR-009
- **Dimension**: End-State Alignment
- **Location**: Implementation Approach "Rationale ownership"; P5 `RationaleTemplate`, `RationaleTemplateTests.swift`
- **AC**: AC-7
- **Detail**: AC-7 requires "a standard rationale naming the rules' top factors", and FR-009 requires a rationale that "names at least one factor computed from their data". The plan's template names "at most two negative ones, or 'all signals within your normal range'". The second branch names no factor, and `Rationale.factorKeys` / `citedFactors` would be empty, so AC-9's "which factors it cites" is empty too. Factors include every evaluated signal with a total order, so top factors always exist.
- **Fix**: The template always names the top one or two ranked factors. With no negatives, name the top neutral or positive ones (for example "HRV and sleep are within your normal range"), and `citedFactors` is never empty for a rules decision. Add that case to `RationaleTemplateTests` and `DecisionPolicyTests`.
- **Decision**: PENDING

### F7 — The lint proxies for AC-10 and AC-11 have gaps

- **Severity**: OBSERVATION
- **Impact**: LOW — a lint check is a reasonable structural proxy here; the gaps are a few regex alternatives
- **Dimension**: Blind Spots
- **Location**: P7 `.swiftlint.yml`
- **AC**: AC-10
- **Detail**: A SwiftLint rule can prove that the decision code does not reference networking APIs, not that no request happens at runtime. That is acceptable for DL-1, because the only runtime collaborator is the on-device FM decider and there is a manual check (7.5). The denylist misses `Data(contentsOf:`, `String(contentsOf:`, `NSURLConnection`, `CFNetwork` / `CFStream`, and `import Network` plus `NWConnection` only as tokens. For AC-11, widening `no_date_init_in_package` to Tests bans only `Date()`. `Date.now`, `Calendar.current`, `TimeZone.current` and `Locale.current` still pass, so a test could depend on the real date. AGENTS.md also bans `Calendar.current` in Domain/Data logic, and no rule enforces that today. A lint rule is also not an "automated test" in the strict AC-11 wording, but it is the right tool for a negative structural property.
- **Fix**: Add `contentsOf:`, `NSURLConnection`, `CFNetwork`, `CFStream` and `import Network` to `no_network_in_decision`. Extend the date rule regex to `\bDate\(\)|Date\.now|\b(Calendar|TimeZone|Locale)\.current\b` (package Sources and Tests).
- **Decision**: PENDING

### F8 — P7 platform guard and robustness details

- **Severity**: OBSERVATION
- **Impact**: LOW — nothing breaks today because the Watch target links only `Domain`
- **Dimension**: Plan Completeness
- **Location**: P7 `AIDecisionOutput.swift`, `FoundationModelsMapping.swift`, `LiveFoundationModelsDecider.swift`
- **AC**: AC-8
- **Detail**: (1) The plan explicitly guards only the live decider, but `FoundationModelsMapping` references `SystemLanguageModel.Availability`, which is `@available(watchOS, unavailable)`, so it needs the same guard, and `FoundationModelsMappingTests` likewise. No P7 check builds `Data` for watchOS, so the guard is unverified until DL-4 links `Data` into the Watch. (2) `@Guide(.anyOf(...))` applies to `String` only. For `citedFactors: [String]` the pinned SDK needs `.element(.anyOf(keys))` with `.minimumCount(1)`, which the probe compiled. (3) `respond` has no timeout; a hung generation never returns, which is a failure mode AC-8 does not cover by the `.failed` mapping alone.
- **Fix**: Say that every file in `Data/Decision` that names a FoundationModels type, and its test, is wrapped in `#if canImport(FoundationModels) && !os(watchOS)` (the prompt builder can stay unguarded). Write the guide as `.element(.anyOf(...)), .minimumCount(1)`. Optionally bound the call with a task-group timeout that maps to `.failed`.
- **Decision**: PENDING

### F9 — Tie cases and floating-point determinism are undecided

- **Severity**: OBSERVATION
- **Impact**: LOW — each is a one-line assumption and a test case
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions; P2 `PersonalBaseline`, P3 AC-1 shuffle test, P4 wellbeing
- **AC**: AC-1
- **Detail**: P3 asserts equal outcomes when the input arrays are shuffled, but mean and standard deviation summed in a different order can differ in the last bits, so equality on the `Double` deviation can fail unless samples are sorted first. The plan also leaves these cases undecided: two samples of one signal on the same day (which one is "today's value", and does a duplicate count twice toward the 14?); two wellbeing ratings on the same day (which is "most recent", given `LocalDay` has no time); and a sample dated after today.
- **Fix**: Add to Technical Assumptions: sort samples by day before any aggregation; one value per signal per day (aggregation rule: the mean for HRV/RHR, the sum for load, the latest for sleep, or "the last in input order" stated explicitly); the lowest same-day rating wins; future-dated samples are ignored. Cover each in P2/P4 tests.
- **Decision**: PENDING

### F10 — The plan diverges from architecture.md D-7 without saying so

- **Severity**: OBSERVATION
- **Impact**: LOW — the snapshot ACs win, but the foundation doc will mislead DL-2+
- **Dimension**: Architectural Fitness
- **Location**: Implementation Approach ("Mixed citations", "Use case inputs"), P6
- **Detail**: `context/foundation/architecture.md` (Daily recommendation flow) accepts the AI only if `citedFactors ⊆ factors`, injects Recovery/Rating/Plan repositories into `ComputeDailyRecommendation`, shows a `RulesOnlyDecider`, puts `completeness` inside `RulesAssessment`, and records `decidedBy: .rules | .ai(citedFactors:)`. The plan accepts mixed citations with unknown keys dropped, which is correct per AC-6 ("at least one"). It passes `RecommendationInputs` instead of repositories, although AGENTS.md says use cases take repository protocols. It has no `RulesOnlyDecider`, separates `ReadinessOutcome`, and uses `.rules(reason)`. Each choice is defensible, but none is flagged as a deviation.
- **Fix**: Add a short "Deviations from architecture.md" list to the plan and propose the architecture.md D-7 update (subset rule → at-least-one rule per AC-6; repositories arrive with DL-3/4/5) as a handoff follow-up, not as an edit in this change.
- **Decision**: PENDING

## Sources

- [cp plan-review contract](../../../../.claude/skills/cp-plan-review/references/report-format.md)
- Frozen requirements: `context/changes/foundation-baseline/handoff/requirements.md`; PRD: `context/changes/foundation-baseline/handoff/prd.md` (FR-008, FR-009, NFR); ADR-1
- `context/foundation/architecture.md` (D-7 flow, D-12, D-14); AGENTS.md (Tests and tooling, Layers)
