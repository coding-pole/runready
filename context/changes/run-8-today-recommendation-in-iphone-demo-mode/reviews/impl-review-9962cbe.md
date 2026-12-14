<!-- IMPL-REVIEW-REPORT -->
# Implementation Review: Today recommendation in iPhone Demo Mode

- **Plan**: context/changes/run-8-today-recommendation-in-iphone-demo-mode/plan.md
- **Plan sha256**: sha256:887a6cf948dba43268837babbddee85ae109e4ba3f7b8ca48aef186831ac7375
- **Head**: 9962cbe232151d45818a1bfab2ad766a86993372
- **Base**: 0d1267d2331ab69dddcfb48924f8d66007f173a3
- **Code tree**: sha256:166eed11ea539642ebc50374ef3b033ab97a7d45d9f049349d9dc7a8217c7743
- **Snapshot**: sha256:0e70d3e41113fb775e1832aa6944fd1a0be5c7c8ff121f652363da9994f36c62
- **PR**: #4
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4, 5
- **Previous review**: none
- **Attempt**: impl-review-impl-review-a1
- **Date**: 2026-12-14
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 6 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-1…AC-9 are implemented at the head. Demo fixtures traced through `ReadinessEvaluator` give keep = high/keep, reduce = moderate/reduce (HRV deviation 1.6), rest = low/rest (deviation 3.0), missingSleep = incompleteData (`CompletenessCheck` `.today(.sleep)`). Reduce 30 min → "Easy · 20 min" (`Packages/RunReadyKit/Sources/Domain/Plan/WorkoutAdjustment.swift`), Rest keeps the original with no alternative (`RunReady/Features/Today/TodayViewModel.swift:102-105`). |
| Plan Adherence | PASS | Every planned **File** of P1–P5 exists as contracted. Minor harmless drift: `DataTests` also links the `Dependencies` product in `Packages/RunReadyKit/Package.swift` (a SwiftPM test target, not the app-hosted bundle plan-review F1 was about); `DemoDependencies.todayViewModel(fixture:)` is an unlisted helper that implements P5's "create the ViewModel inside `withDependencies`". |
| Scope Discipline | PASS | M4 passes; `Package.swift`, `Package.resolved`, `project.yml` were approved (`approvals/004-scope-extension.json`, `approvals/005-scope-extension.json`). No HealthKit, onboarding, profile, Watch or Domain policy change; `Readiness/`, `Recommendation/`, `Data/Decision/` untouched. |
| Safety & Quality | PASS | No secrets, network, analytics or health data leaving the device; only remote code is `swift-dependencies` 1.17.x pinned in `Package.resolved`. No `try!`, force unwrap, `@unchecked Sendable` or `nonisolated(unsafe)`. Cancellation handling noted as F4. |
| Architecture | PASS | Domain stays Foundation-only; DI keys live in `Data/Dependencies`; Demo composition stays in the app; `Dependencies` linked once to the app target (`project.yml`). |
| Standards & Patterns | PASS | Lint passed in every step. Naming / one-type-per-file and subview-ViewModel breaches are minor and noted as F2 and F3; a duplicated constant as F5. |
| Success Criteria | PASS | Local check passed at 6b9439e (same code tree); every automated AC ran in its step's `xcodebuild … test`; break checks went red in P2 and P4. The weak AC-5 source guard and AC-9 visual coverage are noted as F1 and F6. |

## Evidence

- Diff: 38 files, 0d1267d..9962cbe; plan files 0/0 parsed by the runner (the plan lists several paths per **File** line, so M5/M6 could not match them); checked by hand, every planned path changed.
- Head reviewed: 9962cbe (PR #4), code tree sha256:166eed11ea53…, equal to the verified tree of 6b9439e (M1).
- Local check: `evidence/local-check-6b9439e.json`, `xcrun swift test --package-path Packages/RunReadyKit`, passed.
- CI at review: passed (`evidence/ci-9962cbe.json`; the profile declares no required checks, so the record is vacuous).
- Targeted: P1 red/green recorded (`evidence/targeted/P1-a1-tdd-1-red.log`, `-3-green.log`); P2 DemoDataTests + full package suite, break check red; P3 package tests + app `xcodebuild test`; P4 app tests (AC-1, AC-2, AC-3, AC-4, AC-6, AC-7, AC-8 in `RunReadyTests/TodayViewModelTests.swift`), break check red; P5 app tests (AC-5 `RunReadyTests/DemoCompositionTests.swift`, AC-9 `RunReadyTests/WelcomeFlowTests.swift`), source guard row 5.2, lint.
- AC-1: `RunReadyTests/TodayViewModelTests.swift` `keepFixtureShowsCategoryWorkoutKeepRationaleAndFactors` asserts category, workout, Keep text, non-empty factors and a rationale containing a factor name.
- AC-4: the gated fake asserts `.loading` before resume, also on a reload after `ready`.
- AC-8: parameterized over failed / unavailable / uncited, comparing the rationale with `RationaleTemplate.rules`.
- Manual: plan row 5.4 (Maestro journey for AC-9 and AC-1) is not done; the P5 handoff reports no Java runtime on the machine. It is a manual row, not a mapped automated AC.
- QA: none required (no `(UI)` criteria).

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | verified 6b9439e, head 9962cbe, same code tree |
| M2 | pass | `evidence/local-check-6b9439e.json` passed |
| M3 | pass | P1 5ce81cd, P2 47f52a3, P3 2ae612f, P4 7c89f99, P5 6b9439e |
| M4 | pass | every changed path in scope (approved scope extensions for the manifest, resolution and `project.yml`) |
| M5 | pass | nothing reported; the runner parsed no **File** paths, checked by hand |
| M6 | advisory | lists all 38 paths because the plan's **File** lines were not machine-parsed; by hand, every path belongs to a phase (`Package.resolved` P3, `.maestro/flows/*` P5, `DemoDataTests` P2) |
| M7 | advisory | agent-chosen commands are exactly the plan's Automated Verification commands; row 5.2 does not fully prove its claim (F1) |
| M8 | pass | every automated AC ran and passed in its step |
| M9 | pass | tests changed with source |

## Prior Findings

None — first implementation review.

## Findings

### F1 — The no-HealthKit source guard misses a bare `HealthKit` symbol

- **Severity**: OBSERVATION
- **Impact**: LOW — AC-5 holds today, but the automated guard behind row 5.2 would not catch a future `import HealthKit`.
- **Dimension**: Success Criteria
- **Location**: RunReady/Composition/DemoDependencies.swift:5
- **Detail**: Row 5.2 runs `! git grep -nE '\bHealthKit\b|HKHealthStore|HKObjectType' -- RunReady Packages/RunReadyKit/Sources project.yml`. With macOS git grep's extended regex, `\b` is not a word boundary, so the first alternative never matches: at this head the command exits 1 (guard "passes") although `HealthKit` appears at `RunReady/Composition/DemoDependencies.swift:5` and `Packages/RunReadyKit/Sources/DemoData/DemoRecoveryInputsRepository.swift:4` (comments). `git grep -nwE 'HealthKit'` finds both. Only `HKHealthStore` and `HKObjectType` are really guarded. AC-5 is still met: no HealthKit import or API exists in the diff, and `DemoCompositionTests` asserts the Demo types are resolved. The command comes from the approved plan, so the code follows the plan.
- **Fix**: In a later plan revision or follow-up, use `git grep -nwE 'import HealthKit|HKHealthStore|HKObjectType'` (or `-w`) so the guard catches an import.
- **Fix route**: amendment
- **Decision**: PENDING

### F2 — Test doubles break the `Fake*` naming and one-type-per-file rules

- **Severity**: OBSERVATION
- **Impact**: LOW — naming only; the tests work.
- **Dimension**: Standards & Patterns
- **Location**: RunReadyTests/TodayTestFakes.swift:5
- **Standard**: AGENTS.md — "Suffixes: … `Live*` / `Demo*` / `Fake*` for implementations … Each file holds one primary type and is named after it."
- **Detail**: `TodayTestFakes.swift` holds `GatedRecoveryInputsRepository` (`:5`), `FixedOutcomeDecider` (`:36`) and a free function `demoInputs` (`:44`); neither type has the `Fake` prefix and the file is named after none of them. The sibling `Packages/RunReadyKit/Tests/DomainTests/FakeRecommendationDecider.swift` follows the rule.
- **Fix**: Rename to `FakeGatedRecoveryInputsRepository` / `FakeOutcomeDecider` and split into one file each.
- **Decision**: PENDING

### F3 — `ReadyContent` subview has no ViewModel of its own

- **Severity**: OBSERVATION
- **Impact**: LOW — the subview only renders a display struct; no logic sits in it.
- **Dimension**: Standards & Patterns
- **Location**: RunReady/Features/Today/TodayView.swift:75
- **Standard**: AGENTS.md — "Every view, reusable subviews included, has its own `@Observable final class XxxViewModel` next to it."
- **Detail**: `private struct ReadyContent: View` takes `TodayViewModel.TodayDisplay` directly and shares `TodayView.swift`. It is private and logic-free, so the rule's intent (no logic in views) holds, but the letter does not.
- **Fix**: Inline `ReadyContent` into `TodayView`, or give it its own file and ViewModel if it becomes reusable.
- **Decision**: PENDING

### F4 — `load()` writes state after cancellation and has no single-flight guard

- **Severity**: OBSERVATION
- **Impact**: LOW — no visible effect in Demo Mode today.
- **Dimension**: Safety & Quality
- **Location**: RunReady/Features/Today/TodayViewModel.swift:52
- **Detail**: `load()` sets `.loading`, awaits `LoadTodayRecommendation`, and writes `.failed` on any error without checking `Task.isCancelled`. With the `loading` fixture, cancelling the view's `.task` makes `DemoRecoveryInputsRepository` throw `.inputsUnavailable`, so a disappearing view's model ends in `.failed`. The Retry button starts an unstructured `Task` (`RunReady/Features/Today/TodayView.swift:66`); overlap is unlikely because Retry is shown only in `.failed` and `load()` switches to `.loading` at once, but there is no load token. Worth handling before the live HealthKit path (RUN-9), where loads are slower.
- **Fix**: Skip the state write when `Task.isCancelled`, and keep one in-flight task (cancel the previous one) in `load()`.
- **Decision**: PENDING

### F5 — The 14-day baseline minimum is repeated as literals

- **Severity**: OBSERVATION
- **Impact**: LOW — copies can drift from the Domain threshold.
- **Dimension**: Standards & Patterns
- **Location**: RunReady/Features/Today/TodayViewModel.swift:140
- **Standard**: baseline smell — Duplicated Code
- **Detail**: `"\(signalName(signal)) history (at least 14 days)"` and `DemoRecoveryHistory.baselineDays = 14` (`Packages/RunReadyKit/Sources/DemoData/DemoRecoveryHistory.swift:6`) repeat `ReadinessThresholds.minimumBaselineDays` (`Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessThresholds.swift:7`).
- **Fix**: Read `ReadinessThresholds.minimumBaselineDays` in both places.
- **Decision**: PENDING

### F6 — AC-9's visible Demo label and the Welcome wiring are covered only by the manual Maestro row

- **Severity**: OBSERVATION
- **Impact**: LOW — the code is correct; the automated evidence is thinner than the criterion.
- **Dimension**: Success Criteria
- **Location**: RunReadyTests/WelcomeFlowTests.swift:14
- **Detail**: AC-9 reads "Tapping Try Demo on Welcome enters visibly labeled Demo Mode without a live profile." The test calls `router.enterDemo()` directly and checks `isDemo` and the constant `demoLabel == "Demo"`; it does not exercise `WelcomeView`'s button → `router.enterDemo()` (`RunReady/RunReadyApp.swift:14`) or that the badge renders (`RunReady/Features/Today/TodayView.swift:32-39`). Both are correct by reading. The end-to-end check is `.maestro/flows/today-demo.yaml`, manual row 5.4, which was not run (no Java runtime on the implementer's machine).
- **Fix**: Run `maestro test .maestro/flows` on a booted simulator before merging and record the manual row.
- **Decision**: PENDING
