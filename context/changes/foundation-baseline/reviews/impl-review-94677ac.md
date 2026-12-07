<!-- IMPL-REVIEW-REPORT -->
- **Plan**: context/changes/foundation-baseline/plan.md
- **Plan sha256**: sha256:c8bf5ee91c39c7d327ec08a8c4e4300ea17ee9a47575509ed33e6d3800ca62da
- **Head**: 94677ac94e5b7de6ea6341151b2f1fb79fb4a135
- **Base**: 6146c22f8039317ed91e683e526394f1b83c55aa
- **Code tree**: sha256:8387f99425d33242f39aa322474315c49d3a00b141a45df76d1f0cec8d9c6856
- **Snapshot**: sha256:89dbd4188aef5f619741f037254f756629b76739783a67149c173f9009f9513f
- **PR**: #1
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4, 5, 6, 7
- **Previous review**: reviews/impl-review-efd0464.md
- **Attempt**: impl-review-impl-review-a4
- **Date**: 2026-12-07
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 4 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-1 to AC-11 are implemented at the head. AC-1: ordered reduction and ascending-day sums (`ReadinessEvaluator.swift:159-165`, `DailySeries.swift:9-23`). AC-2: band classification (`SignalDeviation.swift:43-56`). AC-3: completeness first, with no decider call (`ReadinessEvaluator.swift:21-23`, `ComputeDailyRecommendation.swift`). AC-4: wellbeing shift (`ReadinessEvaluator.swift:81-111`). AC-5: the availability override and the opening sentence (`ReadinessEvaluator.swift:113-121`, `RationaleTemplate.swift:13-16`). AC-6, AC-7 and AC-9: `DecisionPolicy.swift:4-48`. AC-8: the non-throwing decider (`LiveFoundationModelsDecider.swift:17-52`). AC-10 and AC-11: SwiftLint guards plus fakes. |
| Plan Adherence | PASS | Every planned **File** exists and matches its intent as amended by A1 and A2. That covers the training-load history guard, the template AI rationale, `canImport(FoundationModels)`-only guards, the typed `AIFactor`, and the throwing timeout on an injected clock. The three unplanned files are justified extras (see M6). One observation: F3. |
| Scope Discipline | PASS | All 58 changed paths are inside `## Scope` `allowed`. `project.yml` and `Package.swift` are unchanged. No exclusion came back: no UI, persistence, HealthKit or sync. |
| Safety & Quality | PASS | No network API, `PrivateCloudComputeLanguageModel`, secret, force unwrap, `@unchecked Sendable` or `nonisolated(unsafe)` appears in Sources. Non-finite samples are dropped. Zero-width bands and zero chronic load are guarded, and every model error maps to `.failed`. One test-robustness observation: F5. |
| Architecture | PASS | Domain imports Foundation only. FoundationModels types stay in `Data/Decision` behind `#if canImport(FoundationModels)`. The Watch target links only `Domain` (`project.yml:52-54`). |
| Standards & Patterns | PASS | No documented AGENTS.md rule is breached in a way that needs a change. There are no `try!`, `print`, `Date()`, GCD or Combine, and the tests sit directly in `Tests/DomainTests` and `Tests/DataTests`. One baseline smell: F6. |
| Success Criteria | PASS | The local check passed at `3b8b321` on the same code tree as the head (64 tests across both suites, including the FoundationModels mapping tests). CI at review passed. M1–M5, M8 and M9 pass. One weak AC-2 assertion: F4. |

## Evidence

- Diff: 58 files, 6146c22..94677ac (2376 insertions, 5 deletions), all under `Packages/RunReadyKit/` plus `.swiftlint.yml`. Since the last accepted review (efd0464), R3–R6 changed 27 files (598 insertions, 153 deletions).
- Reviewed PR head `94677ac`; code tree `sha256:8387f99425d33242f39aa322474315c49d3a00b141a45df76d1f0cec8d9c6856`.
- Local check: `evidence/local-check-3b8b321.json`, `xcrun swift test --package-path Packages/RunReadyKit`, exit 0. Its code tree hash equals the head's. The log shows 52 Domain and 12 Data Swift Testing tests passed.
- CI at review: `evidence/ci-94677ac.json`, passed, with no required checks configured.
- Targeted evidence: P1–P7 rows passed (P4 a2 superseded the failed lint round of a1). R3 break checks went red for `nonFinite` and `unavailableDay`, R4 for `shortTrainingHistoryIsNeutralAndCannotDriveRest`, and R6 for `deadlineThrowsTimedOutAndCancelsTheOperation`.
- AC-1: `ReadinessEvaluatorTests.swift:126` (fractional and 1e16 loads, 20 repeated evaluations with the exact deviation) and `ReadinessEvaluatorTests.swift:236` (reversed and duplicated samples, tie order).
- AC-2: `BaselineDeviationTests.swift:4` and `:21`, and `trainingLoadUsesRawRatioThresholds` (1.3 neutral, 1.31 negative, 1.55 strong, 0.8 neutral). See F4 for the in-band gap.
- AC-3: `DataCompletenessTests.swift`, `ReadinessEvaluatorTests.swift:157` and `:176` (NaN and infinite today and baseline values), and `ComputeDailyRecommendationTests.swift:4` (zero decider calls, also on an unavailable day).
- AC-4: `WellbeingAvailabilityTests.swift`. "Named factor" is read as the plan's mapping, where a `wellbeing` factor is listed in `factors`. When two stronger negatives outrank it, the rationale's top-two citation may omit it. The plan and the frozen ACs allow this; a human merger may want to know.
- AC-5: `ComputeDailyRecommendationTests.swift:19` (rest, `.rules(.notAnAvailableDay)`, opening sentence, availability cited first, zero calls) and `RationaleTemplateTests.swift:40`.
- AC-6, AC-7 and AC-9: `DecisionPolicyTests.swift` (keep, reduce and rest accepted with typed citations; empty, non-computed and duplicate citations; non-empty `citedFactors`).
- AC-8: `ComputeDailyRecommendationTests.swift`, parameterized over every `AIUnavailableReason` and `.failed`. `FoundationModelsMappingTests.swift` covers every unavailable reason and `@unknown default` → `.modelNotReady`.
- AC-10: `.swiftlint.yml` `no_network_in_decision` (widened in R3 with the NW* types) and `no_network_import_in_decision` (now also matches attributed and `import struct` forms). Manual row 7.5 was checked by this review: `LiveFoundationModelsDecider.swift:30-51` uses only `SystemLanguageModel.default`, checks `availability` before each call, bounds `respond` with `withDecisionTimeout`, and opens no network path.
- AC-11: `TestClock.swift` and `ManualClock.swift` fix time. `no_real_model_in_tests` and the widened `no_date_init_in_package` rule pass at row 7.3.
- Riskiest claim verified: the R6 timeout race (`DecisionTimeout.swift:7-24`). `defer { group.cancelAll() }` runs after the first child finishes, and the deadline child throws `.timedOut`. `ManualClock.sleep` registers and cancels sleepers under one `Mutex`, so each continuation resumes exactly once.
- UI QA is not applicable: the change has no UI and every AC is non-UI.
- No text in the code, comments, commits or prompts addresses a reviewing agent.
- Lesson candidate for a human to record: "Every threshold in `ReadinessThresholds` must be referenced by the code that applies it; a constant defined but not used is a drift signal" (see F3).

## Mechanical Checks

| Check | Status | Notes |
| --- | --- | --- |
| M1 | pass | Verified `3b8b321` and head `94677ac` share code tree `sha256:8387f994…`. The head commit only adds the local check record. |
| M2 | pass | `evidence/local-check-3b8b321.json` records a passing full check on this code tree. |
| M3 | pass | P1–P7 are checkpointed (`0d04edc`, `5425d82`, `21c569f`, `37365a3`, `dc5a8e1`, `ff2d1e3`, `81b4c6a`). |
| M4 | pass | Every changed path is inside the approved scope. |
| M5 | pass | Every planned **File** path changed. |
| M6 | advisory | Three unplanned paths, all justified. `Data/Decision/DecisionTimeoutError.swift` is the error type the amended plan names (A2-FB3.3), in its own file per the one-type-per-file rule. `Domain/Plan/WorkoutKind.swift` is FB3.4 (R5), inside `Domain/**`. `Tests/DataTests/ManualClock.swift` is the injected test clock that A7 and DecisionTimeoutTests require. |
| M7 | advisory | The agent-chosen commands are the plan's own row commands (Domain filter, swiftlint plus swift-format, full suite, Data filter, and the R6 iPhone-only grep), so they prove their rows. The P7 row 7.6 watchOS `xcodebuild` predates amendment A2 and is superseded by the R6 grep, which passed. |
| M8 | pass | Every automated AC-to-step row has passing targeted evidence. |
| M9 | pass | Behavior changes come with tests. |

## Prior Findings

None to account for: the last accepted review, `reviews/impl-review-efd0464.md`, raised no findings, and `review.mustAccountFor` is empty. That review resolved F1 and F2, and both stay resolved at this head (`DecisionPolicy.swift:19-27` still renders the deterministic AI template).

## Feedback Items

| ID | Status | Evidence |
| --- | --- | --- |
| FB1.1 | verified | Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessEvaluator.swift:159 (`ascendingSum` sorts by `LocalDay` before reducing); test `ReadinessEvaluatorTests.swift:126` |
| FB1.2 | verified | Packages/RunReadyKit/Sources/Domain/Readiness/DailySeries.swift:11 (`$0.value.isFinite` filter); tests `ReadinessEvaluatorTests.swift:157`, `:176` |
| FB1.3 | verified | Packages/RunReadyKit/Sources/Domain/Recommendation/RationaleTemplate.swift:5 (availability stays in `factorKeys`; only `:8` filters it from the summary text); tests `RationaleTemplateTests.swift:40`, `ComputeDailyRecommendationTests.swift:19` |
| FB1.6 | verified | Packages/RunReadyKit/Sources/Domain/Readiness/SignalDeviation.swift:24 (raw ratio thresholds); `PersonalBaseline.swift:25` (zero-width band means no baseline, with an injected calendar); `CompletenessCheck.swift:23`; `DecisionPromptBuilder.swift:39` (other-day workout label); `.swiftlint.yml` NW* and import-form rules |
| FB2.1 | verified | Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessEvaluator.swift:146 (neutral until the earliest load day is at least 27 days before today, per amended plan.md:106); tests `ReadinessEvaluatorTests.swift:74`, `:93`, `:111` |
| FB2.2 | verified | Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionPolicy.swift:23 (`RationaleTemplate.ai` names the suggestion and the validated factors; the model's explanation is never rendered, per amended plan.md:75) |
| FB3.4 | verified | Packages/RunReadyKit/Sources/Domain/Plan/PlannedWorkout.swift:4 (`kind: WorkoutKind`); `DecisionPromptBuilder.swift:46`; test `DecisionPromptBuilderTests.swift:55` |
| FB4.1 | verified | Packages/RunReadyKit/Sources/Data/Decision/AIDecisionOutput.swift:1 (`#if canImport(FoundationModels)` only; no `os(watchOS)` left in Data); Watch target links only Domain at `project.yml:52-54` |
| FB4.2 | verified | Packages/RunReadyKit/Sources/Data/Decision/AIDecisionOutput.swift:13 (`@Generable enum AIFactor`), `:25-26` (`@Guide(.minimumCount(1))`); `FoundationModelsMapping.swift:43`; `AIDecision.swift:5` (`[ReadinessSignal]`); test `FoundationModelsMappingTests.swift:52` |
| FB4.3 | verified | Packages/RunReadyKit/Sources/Data/Decision/DecisionTimeout.swift:7 (throwing race on the injected `any Clock<Duration>`, throws `.timedOut`); `LiveFoundationModelsDecider.swift:12`, `:44`; tests `DecisionTimeoutTests.swift:14`, `:23`, `:45` on `ManualClock` |

## Findings

### F3 — Wellbeing thresholds are defined but the evaluator hard-codes their values
- **Severity**: OBSERVATION
- **Impact**: LOW — no behavior difference today; the documented constants and the applied numbers can drift apart silently
- **Dimension**: Plan Adherence
- **Location**: Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessEvaluator.swift:94
- **Detail**: plan.md Technical Assumptions says "Thresholds are named, documented constants in `Domain/Readiness/ReadinessThresholds.swift`". `ReadinessThresholds.swift:25-31` defines `wellbeingLookbackDays`, `lowWellbeingMaximumScore`, `neutralWellbeingScore` and `highWellbeingMinimumScore`, but nothing in Sources or Tests references them. `ReadinessEvaluator.swift:71` (`adding(days: -1`), `:94` (`<= 2`), `:98` (`>= 4`) and `:109` (`3 - rating.score`) use literals instead. The same pattern shows in the chronic-average divisor `/ 4` at `:154`, which is `chronicLoadWindowDays / acuteLoadWindowDays`. Both predate R3–R6.
- **Fix**: Replace the literals with the `ReadinessThresholds` constants, and derive the divisor from the two window constants.
- **Decision**: PENDING

### F4 — The AC-2 in-band test only checks a value equal to the mean
- **Severity**: OBSERVATION
- **Impact**: LOW — the code is correct, but a regression of the band rule would not be caught
- **Dimension**: Success Criteria
- **Location**: Packages/RunReadyKit/Tests/DomainTests/BaselineDeviationTests.swift:4
- **Detail**: AC-2 says "a signal inside the user's normal range is not reported as a negative factor". `valuesInsideNormalBandAreNeutral` passes only `today == baseline mean` (deviation 0). No test asserts that a non-zero in-band value, such as HRV 97 against a mean of 100 with a ±5 band (deviation 0.6), or the band edge at exactly 1.0, is neutral. The rule in `SignalDeviation.swift:47` and `:51` (`abs(deviation) <= 1 ? .neutral`) is correct, but changing it to `deviation == 0 ? .neutral` would still pass every test: the evaluator tests use only out-of-band values (1.2, 1.25, 1.8).
- **Fix**: Add parameterized in-band cases at deviation 0.6 and exactly 1.0 for HRV, resting HR and sleep, and assert `.neutral` and `!isStrong`.
- **Decision**: PENDING

### F5 — ManualClock.waitForSleeper can spin forever instead of failing
- **Severity**: OBSERVATION
- **Impact**: LOW — test-only; a future regression would hang the suite rather than report a failure
- **Dimension**: Safety & Quality
- **Location**: Packages/RunReadyKit/Tests/DataTests/ManualClock.swift:73
- **Detail**: `waitForSleeper()` loops on `Task.yield()` while `sleeperCount == 0`, with no bound. If a change to `withDecisionTimeout` stopped sleeping on the injected clock, or the operation finished first, `deadlineThrowsTimedOutAndCancelsTheOperation` (`DecisionTimeoutTests.swift:38`) would never return. A broken cancellation path would likewise leave the operation on its real one-hour `Task.sleep` (`DecisionTimeoutTests.swift:29`). The current code is correct and the test passes in 0.001 s.
- **Fix**: Bound the wait with a fixed number of yields and record an `Issue` when it runs out, or use Swift Testing's `.timeLimit` trait on the timeout tests.
- **Decision**: PENDING

### F6 — DecisionPromptBuilder.citableKeys is now used only by its own test
- **Severity**: OBSERVATION
- **Impact**: LOW — dead surface that could mislead a reader into thinking it constrains the model
- **Dimension**: Standards & Patterns
- **Location**: Packages/RunReadyKit/Sources/Data/Decision/DecisionPromptBuilder.swift:5
- **Standard**: baseline smell — Speculative Generality
- **Detail**: Before R6, `citableKeys` fed `@Guide(.anyOf(...))`. Since FB4.2, the model's citations are constrained by the `@Generable enum AIFactor` (`AIDecisionOutput.swift:13`), and the prompt lists `factor.key` directly (`DecisionPromptBuilder.swift:21-24`). The only reference left is `DecisionPromptBuilderTests.swift:31-32`. The amended plan keeps it on purpose, so this is a judgement call. A related naming smell (Mysterious Name): `LiveFoundationModelsDecider.importFoundationModelsDecider` (`LiveFoundationModelsDecider.swift:26`) names the model call after an import.
- **Fix**: In a later change, drop `citableKeys` and its test, or use it to build the prompt's key list, and rename the private method to something like `decideWithSystemModel`.
- **Decision**: PENDING
