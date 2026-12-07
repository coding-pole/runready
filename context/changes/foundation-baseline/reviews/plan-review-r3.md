<!-- PLAN-REVIEW-REPORT -->
# Review of the decision core plan, round 3 (daily keep / reduce / rest)

- **Plan**: context/changes/foundation-baseline/plan.md
- **Plan sha256**: sha256:012a953fd66eb23874dfacb30a0cc9a1f17b71a662ed3a39148e90fa4e48f861
- **Plan revision**: 3
- **Review round**: r3
- **Requirements sha256**: sha256:89dbd4188aef5f619741f037254f756629b76739783a67149c173f9009f9513f
- **Base**: 6146c22f8039317ed91e683e526394f1b83c55aa
- **Previous review**: reviews/plan-review-r2.md
- **Attempt**: plan-review-plan-review-a3
- **Mode**: Deep
- **Date**: 2026-12-02
- **Verdict**: SOUND
- **Findings**: 0 critical 0 warnings 1 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Walking P1–P6 in order still satisfies AC-1…AC-9: A1 (unavailable day skips the decider, `DecisionPolicy.resolve` defence, P6 zero-call test), A2/A3 (completeness before availability, P4 + P6 tests) and the new A5 roles (training load is a recovery factor, wellbeing shift after the recovery mapping, availability override changes only the suggestion) are each stated in Technical Assumptions and pinned by a P3/P4 test. AC-10/AC-11 rules now exist from P1, so every step's lint run enforces them. Every snapshot AC has a building phase and a mapping row whose command runs that phase's tests. |
| Lean Execution | PASS | Scope unchanged: RunReadyKit Domain, `Data/Decision`, the two flat test folders and `.swiftlint.yml`; no manifest or `project.yml` edit; DL-2 wiring deferred. Revision 3 adds no step, file or abstraction beyond what A4–A7 asked for. |
| Architectural Fitness | PASS | Domain logic stays in `Skill: tdd` steps; P7 is Data only. The `.swiftlint.yml` edit in P1 is a non-test file changed after the red run, which cp-tdd allows (its `impl-before-red` guard only requires the red first). Deviations from architecture.md D-7 remain listed. |
| Blind Spots | PASS | F15 (OBSERVATION): a zero-width normal band makes the normalized deviation NaN or infinite. Everything else raised in r1/r2 is decided in the plan text. |
| Plan Completeness | PASS | Each step names files, contracts and runnable commands; the narrowed lint regexes and comment exclusion were probed on SwiftLint 0.65.1 and behave as the P1 contract says. |

## Grounding

Grounding: 8/8 paths ✓, 13/13 symbols ✓, brief↔plan ✓

Paths checked at base `6146c22` in the run worktree: `Packages/RunReadyKit/Sources/Domain/AppClock.swift:4-7` (`now`, `calendar`), `Packages/RunReadyKit/Sources/Domain/LocalDay.swift:4` (`Hashable, Codable, Sendable`, not `Comparable`), `Packages/RunReadyKit/Sources/DemoData/FixedClock.swift:5`, `Packages/RunReadyKit/Sources/Data/DataModule.swift`, `Packages/RunReadyKit/Package.swift:6` and `:17-18` (`DomainTests` → `Domain`; `DataTests` → `Data`, `Domain`, so a DataTests file can read `ReadinessSignal.allCases`), `.swiftlint.yml:18-34` (three custom rules, none using `match_kinds` or `excluded_match_kinds`), `Packages/RunReadyKit/Tests/DomainTests/LocalDayTests.swift:4-5`, `project.yml:52-54` (the Watch target links only `Domain`).

Symbols checked: the profile's `targeted_test` (`basename "$(dirname "$1")"`, so flat test folders), `full_check`, `lint` (`.cp/repository-profile.yaml:8-10`); `no_date_init_in_package` and `domain_imports_foundation_only` at base; `git grep` over `Packages/` finds no match at base for the widened date regex, the narrowed `contentsOf:` regex, `^import Network\b`, the network type denylist or the test-model call regexes; no existing test builds a `Calendar` or uses `*.current`, so widening the date rule to `Tests/` breaks nothing; SwiftLint 0.65.1 supports `excluded_match_kinds` on custom rules (it rejects it only when combined with `match_kinds`, which the plan does not do).

Deep verification (read-only worker in the worktree, plus a scratch probe outside it): (1) **A4 lint guards.** On a scratch copy with the P1 rules, `xs.append(contentsOf:)` and `xs.insert(contentsOf:at:)` do not match; `try Data(contentsOf: u)` and `Date()` do; a doc comment naming `PrivateCloudComputeLanguageModel`, `Date()` and `URLSession`, and a line comment naming `Data(contentsOf:` and `Date.now`, do not match; `import Network` matches; `Calendar.current` in a test file matches. The P1 contract holds. (2) **A5 normalized deviation.** Signs are consistent (positive = unfavourable for HRV, resting HR, sleep, training load and wellbeing; favourable factors carry negative values; ranking uses the absolute value). The plan's HRV/sleep sign `(mean − today)` refines the approver note's `(today − mean)` wording so the sign means the same for every signal; the ranking is unaffected because it uses the absolute value. The P3 cross-unit case is coherent: HRV 1.2 and sleep 1.8 band widths are negative and non-strong (between 1 and 2), training load 1.33 is negative and non-strong (between 1.3 and 1.5) with normalized `(1.33 − 1.0) / 0.3 ≈ 1.1`, so the order sleep > HRV > load follows from the absolute deviation. (3) **A6 sleep sum.** Stated in "One value per signal per day", "Today's value per signal", P2 `DailySeries`, P2 and completeness tests (7 h + 0.5 h = 7.5 h). (4) **A7 timeout.** A task group returns only after the cancelled child ends, so the flag set on cancellation is observable when `withDecisionTimeout` returns; the test is deterministic. (5) **P1 as a tdd step with a config change.** cp-tdd's red is the `LocalDayTests`/`SuggestionTests` compile failure; `.swiftlint.yml` is changed after it, inside `allowed`. Blast radius: `LocalDay` is used only by `LocalDayTests.swift:5`; `AppClock` only by `FixedClock`; no app target uses either.

Brief↔plan: phases, skills, scope and A1–A7 agree. Two brief rows keep older wording (A2 row: "sleep: the night whose wake day is today"; F9 row: "latest `recordedAt`; sum for load"), but the A6 row in the same table states the sum rule, so the brief does not contradict the plan.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria |
| M3 | pass | Automated mappings run in their step (AC-5 in P4 and P6) |
| M4 | pass | No manual mappings; 7.5 is a step-level manual check |
| M5 | pass | Every File path is inside scope (`.swiftlint.yml` now in P1, still `allowed`) |
| M6 | pass | Step IDs P1–P7 and Progress rows stable vs `plan-history/plan-r2.md` |
| M7 | pass | No roadmap pins |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | pass | All six snapshot exclusions carried into What We're NOT Doing |
| M11 | advisory | 53 new-file paths, all intentional creations under `Sources/Domain/{Readiness,Recommendation,Plan}/`, `Sources/Data/Decision/` and flat `Tests/DomainTests/` / `Tests/DataTests/`; no wrong path to existing code (`LocalDay.swift` and `LocalDayTests.swift` exist and are edited) |

## UI QA States

The plan has no `ui-qa` rows; the snapshot has no `(UI)` criteria.

## Prior Findings

| ID | Source | Status | Evidence |
| --- | --- | --- | --- |
| F11 | r2 | resolved | A4 (approvals/003-plan.json) applied: P1 `.swiftlint.yml` intent narrows the token to `\b(Data|String|NSData|NSString|NSArray|NSDictionary|XMLParser)\s*\(\s*contentsOf:`, adds `excluded_match_kinds: [comment, doccomment]` to the three regex rules, splits `^import Network\b` into its own rule without the exclusion, and moves the change into P1; P7 mapping row 7.3 kept as AC-10/AC-11 evidence. Behaviour confirmed by a scratch SwiftLint 0.65.1 probe. |
| F12 | r2 | resolved | A5 applied: Technical Assumptions "Normalized deviation (A5, F12)" defines unitless signed formulas per signal, "Category and suggestion (A5)" makes training load a recovery factor and orders wellbeing shift then availability override, "Availability (A1)" keeps the category; P3 adds the cross-unit ranking test and a training-load-only case |
| F13 | r2 | resolved | A6 applied: sleep and training load sum per day in "One value per signal per day" and "Today's value per signal"; P2 tests a 7 h night plus a 0.5 h nap; P4 tests a rating dated tomorrow |
| F14 | r2 | resolved | A7 applied: "Timeout (F8)" and P7 `DecisionTimeout.swift` state cooperative cancellation; `DecisionTimeoutTests.swift` uses a one-hour timeout for the fast case and a cancellation flag, no elapsed-time assertion; `FoundationModelsMapping.swift` maps `@unknown default` to `.modelNotReady` |

## Findings

### F15 — A zero-width normal band makes the normalized deviation NaN or infinite

- **Severity**: OBSERVATION
- **Impact**: LOW — only reachable with constant zero or negative baseline values, which no real source produces; this change works from supplied synthetic inputs and DL-3 will feed it
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions "Normal band" and "Normalized deviation (A5, F12)"; P2 `PersonalBaseline.swift`, `SignalDeviation.swift`, `BaselineDeviationTests.swift`
- **AC**: AC-1
- **Detail**: `bandHalfWidth = max(1.0 × SD, 5 % of the mean)` is zero when the baseline is constant at zero (for example 14 days of 0 h sleep samples) or constant and negative, because `SignalSample.value` is not range-checked (only `WellbeingRating` is). The A5 formula then divides by zero: `0 / 0` is NaN when today equals the mean, and any other value gives ±infinity, which the "beyond 2 × bandHalfWidth" rule also turns into a strong negative factor. A NaN `deviation` breaks `Equatable` on `ReadinessFactor` (NaN ≠ NaN), so the AC-1 "equal outcomes" check fails for such inputs, and the ranking comparator is no longer a strict weak ordering.
- **Fix**: State in Technical Assumptions that a baseline whose `bandHalfWidth` is not positive counts as no baseline (listed as `baseline(signal)` in `DataCompleteness`), or that `DailySeries` drops non-positive HRV, resting-HR and sleep values; add one P2 case for a constant-zero series.
- **Decision**: PENDING

## Sources

- [cp plan-review contract](../../../../.claude/skills/cp-plan-review/references/report-format.md)
- Frozen requirements: `context/changes/foundation-baseline/handoff/requirements.md`; PRD: `context/changes/foundation-baseline/handoff/prd.md`; ADR-1
- Approver decisions: `context/changes/foundation-baseline/approvals/002-plan.json` (A1–A3), `context/changes/foundation-baseline/approvals/003-plan.json` (A4–A7)
- Earlier rounds: `context/changes/foundation-baseline/reviews/plan-review-r1.md`, `context/changes/foundation-baseline/reviews/plan-review-r2.md`
