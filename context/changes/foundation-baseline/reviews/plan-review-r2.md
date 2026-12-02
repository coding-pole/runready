<!-- PLAN-REVIEW-REPORT -->
# Review of the decision core plan, round 2 (daily keep / reduce / rest)

- **Plan**: context/changes/foundation-baseline/plan.md
- **Plan sha256**: sha256:3021871d061afa289b7f7c80aee8d8d3aedbad6c6aa624aab4b05a1e27e0b601
- **Plan revision**: 2
- **Review round**: r2
- **Requirements sha256**: sha256:89dbd4188aef5f619741f037254f756629b76739783a67149c173f9009f9513f
- **Base**: 6146c22f8039317ed91e683e526394f1b83c55aa
- **Previous review**: reviews/plan-review-r1.md
- **Attempt**: plan-review-plan-review-a2
- **Mode**: Deep
- **Date**: 2026-12-01
- **Verdict**: REVISE
- **Findings**: 0 critical 2 warnings 2 observations
- **Blocking**: F11, F12

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Walking P1–P6: A1 is enforced twice (use case skips the decider, `DecisionPolicy.resolve` ignores AI on an unavailable day) and pinned by the P6 zero-call test with a fake `keep`; A2 is the completeness rule with today's value defined per signal; A3 is the check order and a P4 + P6 test. AC-1…AC-11 each have a building phase and a mapping row. F12 affects which factors the AC-7 rationale names, not whether one is named. |
| Lean Execution | PASS | Everything stays in RunReadyKit; no manifest or `project.yml` edit; DL-2 wiring deferred. |
| Architectural Fitness | PASS | All Domain logic is in `Skill: tdd` steps (P1–P6). P7 (`implement`) holds only `Data/Decision` code and `.swiftlint.yml`; `DecisionPromptBuilder` and `DecisionTimeout` are Data, not Domain. Deviations from architecture.md D-7 are now listed. |
| Blind Spots | WARNING | F12: "absolute deviation" ranks factors across incomparable units. F13: sleep "latest sample" reduction. F14: timeout waits for a non-cooperative loser; non-frozen `UnavailableReason`. |
| Plan Completeness | WARNING | F11: `contentsOf:` in `no_network_in_decision` matches `append(contentsOf:)`, and all new lint rules land only in P7, after P1–P6 code exists. |

## Grounding

Grounding: 8/8 paths ✓, 12/12 symbols ✓, brief↔plan ✓

Paths checked at base `6146c22`: `Packages/RunReadyKit/Sources/Domain/AppClock.swift:4`, `Packages/RunReadyKit/Sources/Domain/LocalDay.swift:4`, `Packages/RunReadyKit/Sources/DemoData/FixedClock.swift:5`, `Packages/RunReadyKit/Sources/Data/DataModule.swift`, `Packages/RunReadyKit/Package.swift:6` and `:17-18`, `.swiftlint.yml:19-34`, `Packages/RunReadyKit/Tests/DomainTests/LocalDayTests.swift`, `project.yml:52-54` (Watch links only `Domain`).

Symbols checked: the profile's `targeted_test` (`basename "$(dirname "$1")"`, flat test folders), `full_check`, `lint`; `no_date_init_in_package` (Sources only, `\bDate\(\)`), `domain_imports_foundation_only` (`^import (?!Foundation\b)\w+`, so `^` anchors per line in this SwiftLint 0.65.1 setup); `git grep` at base finds no `Date()`, `Date.now`, `*.current`, `contentsOf:` or `respond(to:` in `Packages/` outside `.swiftlint.yml` messages; `.gitignore` ignores `.build/` and `.swiftpm/` (so the 7.6 xcodebuild leaves the tree clean). Pinned MacOSX27.2 FoundationModels interface: `SystemLanguageModel.Availability` is `@frozen` with `.available` / `.unavailable(UnavailableReason)`; `UnavailableReason` (`deviceNotEligible`, `appleIntelligenceNotEnabled`, `modelNotReady`) is **not** `@frozen`; both `@available(watchOS, unavailable)`; `LanguageModelSession.respond(to:…)` overloads are `nonisolated(nonsending) … async throws`; `PrivateCloudComputeLanguageModel` exists with its own `respond(to:model:streamingInto:)`.

Deep verification (inline, read-only, worktree and SDK only): (1) the A1 path — Implementation Approach "Order of checks" plus `DecisionPolicy.resolve` defence plus the P6 test cover the case where an available AI says keep on an unavailable day; (2) the widened lint regexes against the code the plan adds (F11); (3) the timeout race semantics of a task group (F14); (4) the factor ranking contract (F12); (5) F9 rules across P2–P4 (F13). Blast radius: `LocalDay` is used only by `LocalDayTests.swift`; the P1 additions are additive. Brief and plan agree on steps, skills, scope, A1–A3 and the six deviations.

Operator-requested checks:

- **Widened SwiftLint patterns.** The date regex `\bDate\(\)|\bDate\.now\b|\b(Calendar|TimeZone|Locale)\.current\b` and the test-model regexes (`SystemLanguageModel\.default`, `LanguageModelSession\s*\(`, `\.respond\(to:`, `LiveFoundationModelsDecider\s*\(`, `PrivateCloudComputeLanguageModel`) are correct and do not hit the code the plan describes (mapping tests use `SystemLanguageModel.Availability`, which passes). `.respond(to:` cannot false-positive in `Tests/` unless a test calls a `respond(to:)` API, which none in the plan does. The network rule's bare `contentsOf:` does false-positive on ordinary `Array.append(contentsOf:)` / `insert(contentsOf:at:)` in Domain (F11). All custom rules also match inside comments by default (F11).
- **watchOS build (7.6).** Acceptable. It is a runnable, repository-local, read-only build that writes only under the git-ignored `Packages/RunReadyKit/.build/`; M8 passes it as the step's check. Not being a profile command only means the runner's local check does not repeat it; it is the sole proof of the F8 guard, which justifies it.
- **DecisionTimeout test flakiness.** Not flaky in outcome: a one-hour `Task.sleep` cannot beat a 50 ms timer, and an immediate operation cannot lose to a long timeout, whatever the machine load; only wall-clock duration varies. The residual risk is semantic, not timing (F14).
- **F9 rules across P2–P4.** Consistent: one value per day (latest `recordedAt`, larger value on tie, sum for load) in P2 `DailySeries`, used by `PersonalBaseline`, `CompletenessCheck` and today's value; future samples dropped in P2; wellbeing rules in P4. Tests cover duplicates (P2, P3), future samples (P2), same-day ratings and the yesterday/today case (P4). Gaps: no test for a future-dated rating and the sleep reduction choice (F13).
- **Domain logic in an implement step.** None. P7 is Data only.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria |
| M3 | pass | Automated mappings run in their step (AC-5 in P4 and P6) |
| M4 | pass | No manual mappings; 7.5 is a step-level manual check |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs P1–P7 and Progress rows stable vs `plan-history/plan-r1.md`; 7.6 added |
| M7 | pass | No roadmap pins |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | pass | All six snapshot exclusions carried |
| M11 | advisory | 53 new-file paths, all intentional creations under `Sources/Domain/{Readiness,Recommendation,Plan}/`, `Sources/Data/Decision/` and flat `Tests/DomainTests/` / `Tests/DataTests/`; no wrong path to existing code |

## UI QA States

The plan has no `ui-qa` rows; the snapshot has no `(UI)` criteria.

## Prior Findings

| ID | Source | Status | Evidence |
| --- | --- | --- | --- |
| F1 | r1 | resolved | A1 (approvals/002-plan.json) implemented: Implementation Approach "Order of checks" skips the decider on unavailable days; `RulesFallbackReason.notAnAvailableDay` (P1); `DecisionPolicy.resolve` defence-in-depth test (P5); P6 test with fake `keep`, rest, `.rules(.notAnAvailableDay)`, rationale sentence, zero calls; AC-5 mapped to P4 and P6 |
| F2 | r1 | resolved | A2 recorded by the approver; Technical Assumptions "Data completeness (A2)" and "Today's value per signal" define the rule; partial-data category deferred to DL-2 in What We're NOT Doing |
| F3 | r1 | resolved | A3 recorded by the approver; "Completeness is checked before availability"; P4 test (unavailable + incomplete → `.incompleteData`) and P6 test (zero decider calls) |
| F4 | r1 | resolved | P1 is `Skill: tdd` with `LocalDayTests.swift` / `SuggestionTests.swift` red first |
| F5 | r1 | resolved | P7 `no_real_model_in_tests` bans call sites, not type names; mapping tests may name FoundationModels types |
| F6 | r1 | resolved | "Rationale ownership (F6)": template always names the top two ranked factors; P5 tests cover the all-neutral day and non-empty `citedFactors` |
| F7 | r1 | resolved | Network denylist and date regex widened as asked; a new false-positive introduced by the widening is raised as F11 |
| F8 | r1 | resolved | Guards per file, `.element(.anyOf(...)), .minimumCount(1)`, 10 s timeout, 7.6 watchOS build; residual timeout semantics raised as F14 |
| F9 | r1 | resolved | "One value per signal per day", "Future samples", wellbeing tie rule and the ranking total order in Technical Assumptions and Implementation Approach, tested in P2–P4; residual sleep/rating gaps raised as F13 |
| F10 | r1 | resolved | "Deviations from architecture.md (F10)" lists six deviations; architecture.md update proposed as follow-up |

## Findings

### F11 — The network lint rule bans `append(contentsOf:)`, and every new lint rule lands only in P7

- **Severity**: WARNING
- **Impact**: MEDIUM — P7's `swiftlint --strict` can fail on correct P1–P6 Domain code, forcing an `implement` step to rewrite tdd-built Domain files or tempting a weakened rule
- **Dimension**: Plan Completeness
- **Location**: P7 `.swiftlint.yml` (`no_network_in_decision`, widened `no_date_init_in_package`); P1–P6 lint checks
- **AC**: AC-10
- **Detail**: `no_network_in_decision` includes the bare token `contentsOf:` over all of `Sources/Domain/`. That also matches `Array.append(contentsOf:)`, `insert(contentsOf:at:)` and `replaceSubrange(_:with:)`-style helpers, which are natural in `DailySeries`, `ReadinessEvaluator` (P4 appends wellbeing/availability factors) and `RationaleTemplate`. The plan's claim that no file at base uses `contentsOf:` is true but says nothing about the code P1–P6 add. Second, SwiftLint custom rules match comments by default, so a doc comment such as "never uses `PrivateCloudComputeLanguageModel`" (P7's own intent wording) or "never `Date()` / `Date.now`" (P6 `TestClock` intent) fails the build. Third, all three rule changes are written in P7, so P1–P6's lint runs never see them and any violation surfaces late, in the step whose skill is not test-first.
- **Fix**: Narrow the token to the URL-loading initializers, for example `\b(Data|String|NSData|NSString|NSArray|NSDictionary|XMLParser)\s*\(\s*contentsOf:`, add `excluded_match_kinds: [comment, doccomment]` to the three custom rules (not to `^import Network\b`, which is code), and move the `.swiftlint.yml` changes into P1 so P2–P6's existing lint checks enforce them from the start. Keep 7.3 as the AC-10/AC-11 evidence.
- **Decision**: PENDING

### F12 — Factor ranking compares raw deviations in different units

- **Severity**: WARNING
- **Impact**: MEDIUM — decides which "top factors" every rules rationale names (AC-7); once P3/P5 tests lock an ordering in, changing it is rework
- **Dimension**: Blind Spots
- **Location**: Implementation Approach "Factors include every evaluated signal"; Technical Assumptions "Category and suggestion", "Wellbeing", "Availability"; P1 `ReadinessFactor`, P3 ranking tests
- **AC**: AC-7
- **Detail**: The total order breaks ties "by absolute deviation (descending)", and `ReadinessFactor` carries a "signed deviation", but the plan never says in what unit. HRV deviates in ms, resting HR in bpm, sleep in hours and training load is an acute:chronic ratio; raw values make a 6 ms HRV dip outrank a 2-hour sleep loss. The deviation of the `wellbeing` and `availability` factors is not defined at all. A related term is also undecided: the category rule counts "exactly one non-strong negative **recovery** factor" versus "two or more negative factors" without saying whether training load is a recovery factor, and whether the availability override (applied after mapping) changes the category. The order is deterministic either way (AC-1 holds); the implementer would still have to guess what it means.
- **Fix**: Add to Technical Assumptions: deviation is normalized, `(today − mean) / bandHalfWidth` for HRV, resting HR and sleep (so ±1 is the band edge, ±2 SD/floor is strong), and `(ratio − 1.0) / (1.3 − 1.0)` for training load; `wellbeing` uses `(3 − rating) / 1` and `availability` uses 0 (it is ranked first by rule). State that training load counts as a recovery factor in the category rule, wellbeing only shifts by one step afterwards, and the availability override sets rest without changing the category. Add one P3 ranking test across signals with different units.
- **Decision**: PENDING

### F13 — Sleep "latest sample" reduction and a missing future-rating test

- **Severity**: OBSERVATION
- **Impact**: LOW — this change works from supplied inputs; DL-3 can pre-aggregate, but the Domain contract should say so
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions "One value per signal per day", "Today's value per signal"; P2 `DailySeries`; P4 `WellbeingAvailabilityTests.swift`
- **AC**: AC-2
- **Detail**: Sleep takes the sample with the latest `recordedAt` per wake day. A nap or a split night recorded after the main sleep would replace it (for example 0.5 h instead of 7 h), producing a strong negative sleep factor, and HealthKit sleep analysis arrives as many stage segments per night. Separately, "Ratings dated after today are ignored" is stated but not in P4's test list.
- **Fix**: Either reduce sleep by summing that wake day's samples (like load), or state in `SignalSample` / `RecoveryHistory` docs that sleep is one pre-aggregated total per night supplied by the caller (DL-3). Add a P4 case for a rating dated tomorrow.
- **Decision**: PENDING

### F14 — The timeout waits for a non-cooperative model call, and `UnavailableReason` is not frozen

- **Severity**: OBSERVATION
- **Impact**: LOW — the test is not flaky; the guarantee is weaker than stated only if `respond` ignores cancellation
- **Dimension**: Blind Spots
- **Location**: P7 `DecisionTimeout.swift`, `DecisionTimeoutTests.swift`, `FoundationModelsMapping.swift`
- **AC**: AC-8
- **Detail**: A `withTaskGroup` scope cannot return until every child finishes, so "cancels the loser and returns `nil`" returns at 10 s only if `LanguageModelSession.respond` honours cancellation promptly. The test's operation is a cancellable `Task.sleep`, so it cannot detect a non-cooperative loser. Also, in the pinned SDK `SystemLanguageModel.Availability.UnavailableReason` is not `@frozen`, so the mapping needs `@unknown default`, and the plan does not say which `AIUnavailableReason` it maps to.
- **Fix**: State in P7 that the timeout relies on cooperative cancellation (or return through an unstructured `Task` plus continuation so the caller is released at the deadline); in the test, use an explicit long timeout (for example one hour) for the fast case and assert cancellation through a flag set in the operation, not elapsed time. Map `@unknown default` to `.modelNotReady` (or a new `unknown` case) and say so.
- **Decision**: PENDING

## Sources

- [cp plan-review contract](../../../../.claude/skills/cp-plan-review/references/report-format.md)
- Frozen requirements: `context/changes/foundation-baseline/handoff/requirements.md`; PRD: `context/changes/foundation-baseline/handoff/prd.md`; ADR-1
- Approver decisions A1–A3: `context/changes/foundation-baseline/approvals/002-plan.json`
- Round 1: `context/changes/foundation-baseline/reviews/plan-review-r1.md`
