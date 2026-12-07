# Plan brief: decision core (daily keep / reduce / rest)

> Full plan: `context/changes/foundation-baseline/plan.md` (plan_revision 3, base `6146c22`)

## What & Why

Deliver DL-1 (Q-3): the Domain logic that turns a runner's recovery signals, recent wellbeing ratings, availability and today's planned workout into a readiness category, a keep / reduce / rest suggestion and a rationale naming its factors. The on-device AI makes the final call but must cite a rules factor; the rules decide whenever the AI is unavailable, fails, times out or cites nothing valid (Q-1, Q-2, ADR-1), and always on a day that is not an available training day (approver decision A1). No UI, no real data sources, no persistence.

Revision 2 answered plan-review-r1 (F1–F10) and the approver's rejection note (`approvals/002-plan.json`). Revision 3 applies the approver's rejection of revision 2 (`approvals/003-plan.json`), which adopts the plan-review-r2 fixes for F11–F14 as decisions A4–A7.

## Starting Point

A scaffold with `AppClock`, `LocalDay`, a `FixedClock` in DemoData and a placeholder `Data` target; no decision logic. `DomainTests` depends only on `Domain`. The profile's `targeted_test` takes the module from the test file's parent folder, so tests stay flat in `Tests/DomainTests/` and `Tests/DataTests/`. The pinned SDK (27.2) provides `SystemLanguageModel.default`, `.availability` with the three unavailable reasons, `@Generable`/`@Guide` and `respond(to:generating:)`; these APIs are unavailable on watchOS even though the module exists there, and the SDK also ships a server-side `PrivateCloudComputeLanguageModel` that this change must not use. The package's `Data` scheme builds for `generic/platform=watchOS` at base.

## Desired End State

`ComputeDailyRecommendation` (non-throwing, `AppClock` + `RecommendationDecider` injected) returns `.incompleteData(DataCompleteness)` or a `DailyRecommendation` that records `decidedBy` (`.ai` or `.rules(reason)`) and its non-empty cited factors. It skips the decider on incomplete data and on unavailable days. `ReadinessEvaluator` and `DecisionPolicy` are pure and deterministic for shuffled and duplicated inputs. `LiveFoundationModelsDecider` in `Data/Decision` runs on device only, with a timeout. SwiftLint rules guard against network APIs in the decision code, model calls in tests and ambient time in the package.

## Key Decisions Made

| Decision | Source |
| --- | --- |
| The AI picks any of keep / reduce / rest and must cite at least one rules factor; otherwise the rules' suggestion stands; rules also stand when the AI is unavailable | Q-1, Q-2, ADR-1 |
| This run delivers the decision core only (DL-1), no UI | Q-3 |
| Custom Swift stack, iOS/watchOS 27, Swift Testing, SwiftLint + swift-format; work stays in the scaffolded `RunReadyKit` package | Q-4, Q-5 (scaffold) |
| Personal baseline standard deviation uses the sample divisor (n−1) | Q-6 |
| Amendment A1: training load stays neutral until 28 days of workout history exist; days without a workout count as zero after that | Q-7 (FB1.4) |
| Amendment A1: an accepted AI decision's rationale is the deterministic template; the model's explanation is never rendered | Q-8 (FB1.5) |
| **A1 (F1)** Availability is a hard rule: on an unavailable day the decider is not called, the result is the rules' rest with `.rules(.notAnAvailableDay)`; `DecisionPolicy` also ignores AI outcomes on such days; AC-5 mapped to P4 and P6, with a P6 test where a fake returning keep gets zero calls | Human approver Przemek, `approvals/002-plan.json` |
| **A2 (F2)** Completeness needs HRV, resting HR and sleep, each with a 14-of-28-day baseline and today's value (HRV/RHR: latest sample of today's local day; sleep: the night whose wake day is today); a partial-data category is deferred to DL-2 | Human approver Przemek, `approvals/002-plan.json` |
| **A3 (F3)** Data completeness wins over an unavailable day: `.incompleteData`, no rest suggestion, no decider call; pinned by a P4 test | Human approver Przemek, `approvals/002-plan.json` |
| **F4** P1 is now `Skill: tdd`: `LocalDayTests` and `SuggestionTests` go red before the helpers exist | Review F4 (fix A), approver note |
| **F5** `no_real_model_in_tests` bans model calls (`SystemLanguageModel.default`, `LanguageModelSession(`, `.respond(to:`, `LiveFoundationModelsDecider(`, `PrivateCloudComputeLanguageModel`), not type names | Review F5, approver note |
| **F6** The rules rationale always names the top two ranked factors (one if only one exists), even neutral ones; `citedFactors` is never empty | Review F6, approver note |
| **F7** `no_network_in_decision` also bans `NSURLConnection`, `CFNetwork`, `CFStream`, `import Network` and URL-loading `contentsOf:` initializers (narrowed by A4); the date rule covers Sources and Tests and bans `Date()`, `Date.now`, `Calendar/TimeZone/Locale.current` | Review F7, approver note |
| **F8** Every `Data/Decision` file naming a FoundationModels type, and its test, is guarded by `#if canImport(FoundationModels) && !os(watchOS)`; the guide is `.element(.anyOf(citableKeys)), .minimumCount(1)`; the model call is bounded by a 10 s task-group timeout mapped to `.failed`; a P7 check builds `Data` for watchOS | Review F8, approver note, scratch probe |
| **F9** Samples sorted and reduced to one value per signal per day (latest `recordedAt`; sum for load) before aggregation; future-dated samples ignored; wellbeing uses the latest rated day, lowest score on that day; ranking is a stated total order | Review F9, approver note |
| **A4 (F11)** The `.swiftlint.yml` guards move from P7 to P1, so P2–P6 lint enforces them; the network rule bans only `Data`/`String`/`NSData`/`NSString`/`NSArray`/`NSDictionary`/`XMLParser` `(contentsOf:` initializers, not `append(contentsOf:)`; the regex rules exclude comments and doc comments, and `^import Network\b` becomes its own rule without that exclusion; 7.3 stays the AC-10/AC-11 evidence | Human approver Przemek, `approvals/003-plan.json` |
| **A5 (F12)** Deviation is normalized and unitless (positive = unfavourable): HRV and sleep `(mean − today) / bandHalfWidth`, resting HR `(today − mean) / bandHalfWidth`, training load `(ratio − 1.0) / 0.3`, wellbeing `(3 − rating) / 1`, availability `0` (ranked first by rule); training load is a recovery factor in the category rule; wellbeing shifts one step afterwards; the availability override sets rest without changing the category; P3 adds a cross-unit ranking test | Human approver Przemek, `approvals/003-plan.json` |
| **A6 (F13)** Sleep is the sum of a wake day's samples, like training load; P2 tests a night plus a nap; P4 tests a rating dated tomorrow | Human approver Przemek, `approvals/003-plan.json` |
| **A7 (F14)** The timeout relies on cooperative cancellation (stated in the plan; no unstructured `Task` + continuation); the fast test uses a one-hour timeout, the slow test asserts cancellation with a flag, not elapsed time; `@unknown default` availability maps to `.modelNotReady` | Human approver Przemek, `approvals/003-plan.json` |
| **F10** Six deviations from architecture.md D-7 listed in the plan; the architecture.md update is a follow-up, not part of this change | Review F10, approver note |
| Decider protocol is non-throwing and returns `decided` / `unavailable(reason)` / `failed`, so no AI error reaches callers (AC-8) | Code: D-12, architecture D-7 flow |
| `DecisionPolicy` composes the final rationale, so an accepted AI answer always names its cited factors (AC-6) | Code: architecture D-7 |
| Test doubles (`FakeRecommendationDecider`, `TestClock`) live in `Tests/DomainTests/`; no `Package.swift` edit | Code: `Package.swift:17` |
| No `DependencyKey` registration yet; swift-dependencies is not a package dependency and wiring belongs to DL-2 | Code: `Package.swift` |

## Scope

Allowed: `Packages/RunReadyKit/Sources/Domain/**`, `Packages/RunReadyKit/Sources/Data/Decision/**`, `Packages/RunReadyKit/Tests/DomainTests/**`, `Packages/RunReadyKit/Tests/DataTests/**`, `.swiftlint.yml`. Requires approval: `Package.swift`, `Package.resolved`, `project.yml`. Prohibited: the app, Watch, UI-test and Maestro folders, `Sources/DemoData/**`, `Config/**`, `context/foundation/**`.

## Phases at a Glance

| Step | Title | Skill | Deliverable |
| --- | --- | --- | --- |
| P1 | Decision core contracts | tdd | Domain value types, decider protocol, thresholds, `LocalDay` helpers (test-first), and the SwiftLint guards (A4) |
| P2 | Baseline deviation and data completeness | tdd | One-value-per-day series, personal baseline, signal deviation, completeness check (AC-2, A2) |
| P3 | Readiness evaluator core | tdd | Category, ranked factors, suggestion; determinism with shuffled and duplicated inputs (AC-1) |
| P4 | Wellbeing and availability in the rules | tdd | Low-rating shift, unavailable-day rest, completeness-wins case (AC-4, AC-5, A3) |
| P5 | Decision policy and template rationale | tdd | Citation check, fallback, unavailable-day override, top-two rationale, `decidedBy` (AC-6, AC-7, AC-9) |
| P6 | Compute daily recommendation use case | tdd | Orchestration; decider skipped on incomplete data and unavailable days; fallback on unavailable/failed (AC-3, AC-5, AC-8) |
| P7 | Live Foundation Models decider and on-device guards | implement | `@Generable` live decider with timeout, mapping/prompt/timeout tests, the SwiftLint guards run over it, watchOS build (AC-10, AC-11) |

Step changes from revision 2: the `.swiftlint.yml` change moves from P7 to P1 (A4); no step or Progress row is added, renamed or removed. Step changes from revision 1: P1 `implement` → `tdd`; new Progress row 7.6 (watchOS build of `Data`); new files `DailySeries.swift` (P2), `DecisionTimeout.swift`, `DecisionPromptBuilderTests.swift`, `DecisionTimeoutTests.swift` (P7). Step IDs P1–P7 and existing Progress rows are unchanged.

## Open Risks & Assumptions

- **Thresholds** (normal band ±1 SD with a 5 % floor, strong at 2 SD, ACWR 1.3/1.5/0.8, wellbeing ≤ 2 within today and yesterday, category mapping) are synthetic-tested constants, per the ticket exclusion on real-world tuning.
- **`@Generable` under `swift test`:** confirmed by the r1 reviewer's probe; P7 blocks rather than dropping `@Generable` if it fails. If `@Guide` rejects a non-literal key list, the literal lives in `citableKeys` and a Data test guards it against `ReadinessSignal.allCases`.
- **Timeout** relies on cooperative cancellation (A7): if `LanguageModelSession.respond` ignored cancellation, the `.failed` result would arrive late but unchanged. The test asserts cancellation with a flag, not elapsed time.
- **Normalized deviation** (A5) orders factors only; the category and strong thresholds are unchanged, so the formulas cannot change any suggestion, only which factors the rationale names first.
- **watchOS build check** uses `xcodebuild` on the package scheme `Data`, which is not a profile command; it was probed on a scratch copy and writes only under git-ignored `.build/`.
- **AC-4 at rest:** when the rules already suggest rest, a low rating cannot move further; the factor is still named. Tests use a keep/reduce baseline to show the move.
- **Follow-up (not in this change):** update `context/foundation/architecture.md` D-7 and its flow (at-least-one citation rule, availability bypass, `decidedBy` shape, repositories with DL-3/4/5).
- The live model call itself is not unit-tested (by design, AC-11); P7 has a manual reviewer check that it is on-device only.

## Success Criteria (Summary)

AC-1–AC-9 by Domain tests (`xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`), with AC-5 checked in both P4 (rules) and P6 (final result); AC-10 by `swiftlint --strict --quiet`; AC-11 by the full package suite plus the SwiftLint test guards. Every step has an automated check; P1–P6 record red and green runs.
