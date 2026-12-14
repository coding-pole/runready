---
requirements_sha256: "sha256:0e70d3e41113fb775e1832aa6944fd1a0be5c7c8ff121f652363da9994f36c62"
base_sha: "0d1267d2331ab69dddcfb48924f8d66007f173a3"
research_sha256: null
ticket: "linear:RUN-8"
docs: {"context/product/nfr.md": "sha256:815078d64f9dfef5ea07954f95a5d98be736136c859fbbf0b0627316422cba95", "context/product/prd.md": "sha256:84587991284c4d7989a1a04dc8b609085a354b3efa6959aa198b1ed7b35af97c", "context/product/releases/mvp.md": "sha256:813e32b403525b8e22165cae7e6bff30bf5b8dc964ecc48e88a6fad227fb4072"}
plan_revision: 3
---

# Plan for the Today recommendation in iPhone Demo Mode

## Overview

Deliver the first visible slice of E-1 (FR-008, FR-009, FR-014): a runner launches the iPhone app, taps **Try Demo** on a new Welcome screen, and sees a Today screen labelled Demo that shows a readiness category, the planned workout, a keep / reduce / rest suggestion with its alternative beside the original session, a rationale naming a computed factor, the supporting factors and an experimental-guidance disclaimer. The recommendation comes from the existing decision core (`ComputeDailyRecommendation` → `ReadinessEvaluator` → `DecisionPolicy`) fed by deterministic synthetic histories, a fixed clock and a demo decider. Missing data shows a data-completeness message (NFR-2); loading and failure states are explicit, with Retry. Demo Mode never touches HealthKit (there is no HealthKit code in this change).

Revision 2 addresses plan-review-r1 F1 as the approver asked (`approvals/001-plan.json`): package products are linked only into the app target, and P4 opens with a test proving a dependency override reaches the ViewModel. F2–F4 are left as they are, per the same note.

Revision 3 changes only P2's skill from `tdd` to `implement`. P2's tests live in a new `DemoDataTests` module that exists only after editing `Packages/RunReadyKit/Package.swift`, which is not a test path. Without that target, the targeted-test filter matches nothing and `swift test` exits 0, so no red run is possible. With the manifest edited first, the red run is refused as `impl-before-red` (P2 attempt a1, `handoffs/P2-a1.json`). P2 now writes the fixture tests alongside the code and is verified by the same commands. P1 is already committed at `5ce81cd` (Domain `WorkoutAdjustment`, `DomainError`, `RecoveryInputsRepository`, `TodayRecommendation`, `LoadTodayRecommendation` and their tests) and does not change.

## Current State Analysis

At base `0d1267d`:

- `RunReady/RunReadyApp.swift:7` shows `TodayView()`, a placeholder `Text("RunReady")` (`RunReady/Features/Today/TodayView.swift:5`) with identifier `today.title`; `RunReady/Composition/A11yID.swift:3` has only `Today.title`. There is no ViewModel, router, Welcome screen or Demo Mode.
- `Packages/RunReadyKit/Package.swift:12-19` declares `Domain`, `Data`, `DemoData` and the test targets `DomainTests`, `DataTests`; there is no `DemoDataTests` target and **no `swift-dependencies` package** yet, although AGENTS.md and archived D-6 require it at the edge.
- The decision core exists and is final for this change: `ComputeDailyRecommendation.swift:12` returns `DailyRecommendationResult` (`incompleteData` / `recommendation`) and never throws; `DecisionPolicy.swift:4-48` falls back to `RationaleTemplate.rules` on `.failed`, `.unavailable` and uncited AI answers; `DailyRecommendation` (`DailyRecommendation.swift:3`) carries `category`, `suggestion`, `rationale`, `factors`, `decidedBy`, but **not the planned workout**, which lives in `RecommendationInputs.plannedWorkout` (`RecommendationInputs.swift:7`).
- `PlannedWorkout` (`Domain/Plan/PlannedWorkout.swift:3`) has `kind`, `plannedMinutes`, `day`; nothing computes a reduced session yet.
- `ReadinessEvaluator.swift:56-63`: no negative factor → high/keep; one non-strong negative → moderate/reduce; otherwise low/rest. `PersonalBaseline.swift:17-24` needs ≥14 prior days; a constant baseline of 100 gives a half-width of 5 (`minimumBandMeanFraction`), so today 92 is a non-strong negative (deviation 1.6) and today 85 is strong (deviation 3) — enough to build Keep, Reduce and Rest fixtures. `CompletenessCheck.swift:26` reports `.today(.sleep)` when today's sleep is missing.
- `DemoData` holds only `FixedClock` (`DemoData/FixedClock.swift:5`); test fixtures (`Tests/DomainTests/RecoveryFixtures.swift`, `FakeRecommendationDecider.swift`) are test-only and not reusable from the app.
- `Data/Decision/LiveFoundationModelsDecider.swift:8` is `internal` with a default `init()`, so a dependency key in the `Data` module can use it as the live decider.
- `.swiftlint.yml:25-29` bans `Date()`, `Date.now`, `Calendar.current` in package sources; `.swiftlint.yml:56-60` restricts Domain imports to Foundation.
- `project.yml:34-41` links `Domain`, `Data`, `DemoData` into `RunReady`; `RunReadyTests` (`project.yml:57-65`) depends only on the app target. `RunReady.xcodeproj` is git-ignored (`.gitignore`), so every app build starts with `xcodegen generate`.
- Profile: `targeted_test` works only for package test modules (it filters `swift test` by the test file's parent folder); ViewModel tests run through the profile's `build` command (`xcodebuild … test`) on the installed `iPhone 18 Pro` / iOS 27.2 simulator. Maestro is installed at `~/.maestro/bin` but is not in the profile.

## Desired End State

- Launching the app shows **Welcome** with a **Try Demo** button. Tapping it (or launching with `-demoMode [-fixture <name>]`) enters Demo Mode: `AppRouter.phase == .demo(fixture)`, and Today is composed under a `withDependencies` override that installs the fixed demo clock, the demo recovery-inputs repository and the demo decider. No live profile is read or created.
- `TodayViewModel` exposes `state: loading | incompleteData | ready | failed`, plus `isDemo` and the disclaimer. `ready` maps a `TodayRecommendation` to display values: category, planned workout ("Tempo · 30 min"), suggestion, the alternative beside the original (Reduce → "Easy · 20 min"; Rest → skip today's run, original kept), rationale and factor rows. It contains no readiness or fallback rule; it calls the Domain use case `LoadTodayRecommendation` and maps its output.
- Demo fixtures `keep`, `reduce`, `rest`, `missingSleep`, `loading`, `retry` are deterministic and live in `DemoData`; `retry` fails its first load and then returns the Keep inputs; `loading` never completes.

## What We're NOT Doing

- No live HealthKit reads, permissions or HealthKit configuration. Those belong to RUN-9.
- No onboarding interview, persisted profile or weekly plan generation. Those belong to the E-3 plan tickets.
- No workout detection, post-workout rating, Watch UI or Watch synchronization.
- No changes to the Domain recommendation policy or product requirements.
- No `DeepLink` / `-route` handling and no tab structure: there is no routable destination yet beyond Welcome and Today (see Technical Assumptions).
- No SwiftData, no `-resetState` behavior (there is no persisted state to reset).

## Implementation Approach

Data → logic → wiring → UI. Domain gets only additive, policy-neutral types (written test-first): the reduced-session rule, a recovery-inputs repository protocol, a `DomainError`, and a `LoadTodayRecommendation` use case that asks the repository for today's inputs and runs the unchanged `ComputeDailyRecommendation`. `DemoData` provides the fixtures, a demo repository and a demo decider (test-first in a new `DemoDataTests` module). `Data` registers `swift-dependencies` keys with live values. The app adds `AppRouter`, Welcome, the Today ViewModel and view, the Demo composition, ViewModel tests and Maestro flows.

### Design decisions derived from the code and the conventions

| # | Decision | Source |
| --- | --- | --- |
| D1 | The reduced session is a Domain rule: `PlannedWorkout.adjusted(for:) -> WorkoutAdjustment`; Reduce → `.easy` with `plannedMinutes * 2 / 3` (integer division, i.e. rounded down; 30 → 20), Rest → original kept with no alternative, Keep → original. It is new plan logic, not a change to `DecisionPolicy` or `ReadinessEvaluator`, so it respects the "no policy change" exclusion and keeps the ViewModel rule-free. | Ticket scope bullet 6, technical notes; AGENTS.md "Views contain no logic" |
| D2 | `LoadTodayRecommendation` (Domain, `Sendable` struct, one `callAsFunction`) takes `AppClock`, `RecoveryInputsRepository` and `RecommendationDecider` through `init`, derives today's `LocalDay` from the clock, loads inputs, runs `ComputeDailyRecommendation` and returns `TodayRecommendation { workout, result, adjustment? }` (`adjustment` is `nil` for incomplete data). It throws `DomainError` only when inputs cannot be loaded. | AGENTS.md use-case convention; `DailyRecommendation` lacks the workout (`DailyRecommendation.swift:3`) |
| D3 | `RecoveryInputsRepository.inputs(for:) async throws(DomainError)`: the protocol throws `DomainError` directly because no boundary error enum exists yet; RUN-9's HealthKit repository maps `HealthDataError` to it. | D-12 (archived), Technical Assumptions |
| D4 | Dependency keys live in `Data/Dependencies/` (`appClock`, `recommendationDecider`, `recoveryInputsRepository`) with `liveValue`s: `LiveAppClock` (reads `swift-dependencies`' `\.date.now` and `\.calendar`, so no banned ambient-time API appears in the package), `LiveFoundationModelsDecider()`, and `UnavailableRecoveryInputsRepository` (throws `.inputsUnavailable` until RUN-9). `testValue`s report an unimplemented dependency. Previews and the Demo composition override values explicitly, so `Data` does not depend on `DemoData`. | D-6, D-17, `.swiftlint.yml:25-29`, `Package.swift:15-16` |
| D5 | Demo Mode is one function, `DemoDependencies.apply(_:fixture:)`, used by the app root's `withDependencies` and by the tests and previews. The demo decider echoes the rules' suggestion and cites the top computed factor, so the Demo shows an AI-path rationale that names a computed factor; it returns `.failed` when no factor exists. | AGENTS.md "Demo Mode is a `withDependencies` override at the app root"; ticket scope bullet 2 |
| D6 | `AppRouter` (`@Observable`, `phase: .welcome | .demo(DemoFixture)`) is the only navigation state. `WelcomeView` receives an `onTryDemo` closure from the app root; `WelcomeViewModel` holds only display text. Launch arguments are parsed once by `LaunchConfiguration` into the initial phase. | D-13, AGENTS.md "ViewModels never hold the router" |
| D7 | ViewModel tests use Swift Testing with `withDependencies` and in-test fakes (a suspendable repository, outcome-fixed deciders); fixture tests run in `DemoDataTests` through the real `ComputeDailyRecommendation`. Maestro covers the visible journey as a manual check. | D-14, ticket technical notes |

### NFRs

- **NFR-1 (privacy):** all data is synthetic and generated in `DemoData`; `swift-dependencies` is a compile-time DI library with no network or analytics; no HealthKit, network or logging of health values is added. P5 adds an automated check that no HealthKit symbol exists in the app or package sources.
- **NFR-2 (availability):** the `missingSleep` fixture must show the completeness message and no category or suggestion (AC-3, P2 and P4).

## Technical Assumptions

- `swift-dependencies` is added from `https://github.com/pointfreeco/swift-dependencies` with `from: "1.9.0"` (a 1.x release that provides `@Dependency`, `DependencyKey`, `withDependencies`, `\.date` and `\.calendar`). Resolving it needs network access during implementation; the resolved version is recorded in `Packages/RunReadyKit/Package.resolved`. The implementer checks the `@Dependency` capture semantics of the resolved version (values are captured when the ViewModel is created inside `withDependencies`).
- Only the `RunReady` app target links the `Dependencies` product (alongside `Domain`, `Data`, `DemoData`) through `project.yml`; `RunReadyTests` links no package product, because it is hosted in the app and a second static copy would split `swift-dependencies` state (plan-review-r1 F1). The tests reach `Dependencies`, `Domain` and `DemoData` through the test host (`@testable import RunReady` plus the module files in the shared build products directory).
- Without `-demoMode`, the app shows Welcome only: there is no live path until RUN-9 and E-3, and the live `recoveryInputsRepository` is a placeholder that throws.
- `DeepLink` and `-route` are deferred: there is no destination to route to yet. The `-demoMode` and `-fixture` launch arguments set the initial `AppRouter` phase through `LaunchConfiguration`.
- The demo clock is fixed at 2026-12-01 07:00 in a GMT Gregorian calendar, matching the Domain test clock; the demo plan marks every weekday available, so no fixture hits the not-an-available-day path.
- Simulator `iPhone 18 Pro` with iOS 27.2 is installed (checked with `xcrun simctl list devices available`).

## Rollout and Rollback

Not applicable: no TestFlight build is cut by this change and there is no live data path. Rollback is reverting the PR; no data or schema migrates.

## Scope

```yaml
allowed:
  - "Packages/RunReadyKit/Sources/Domain/Plan/**"
  - "Packages/RunReadyKit/Sources/Domain/Today/**"
  - "Packages/RunReadyKit/Sources/Domain/DomainError.swift"
  - "Packages/RunReadyKit/Sources/DemoData/**"
  - "Packages/RunReadyKit/Sources/Data/Dependencies/**"
  - "Packages/RunReadyKit/Tests/DomainTests/**"
  - "Packages/RunReadyKit/Tests/DemoDataTests/**"
  - "Packages/RunReadyKit/Tests/DataTests/**"
  - "RunReady/**"
  - "RunReadyTests/**"
  - ".maestro/flows/**"
requires_approval:
  - "Packages/RunReadyKit/Package.swift"
  - "Packages/RunReadyKit/Package.resolved"
  - "project.yml"
prohibited:
  - "Packages/RunReadyKit/Sources/Domain/Readiness/**"
  - "Packages/RunReadyKit/Sources/Domain/Recommendation/**"
  - "Packages/RunReadyKit/Sources/Data/Decision/**"
  - "RunReadyWatch/**"
  - "RunReadyWatchUITests/**"
  - "Config/**"
```

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P4 | automated: `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | With demo dependencies and the `keep` fixture, `TodayViewModel` reaches `ready` with a category, the planned workout, the Keep suggestion, a rationale that names a factor in its factor rows, and non-empty factor rows |
| AC-2 | P4 | automated: `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | The `reduce` fixture (tempo, 30 min) shows the original "30 min" session and an "Easy · 20 min" alternative |
| AC-3 | P4 | automated: `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | The `missingSleep` fixture yields `incompleteData` with a completeness message naming sleep, and no category or suggestion |
| AC-4 | P4 | automated: `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | While a suspended fake repository has not returned, the state is `loading` with no decision, also on a reload after a previous `ready` |
| AC-5 | P5 | automated: `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | Under `DemoDependencies.apply`, the resolved repository is `DemoRecoveryInputsRepository` and the decider is `DemoRecommendationDecider`; the no-HealthKit source check in P5 passes |
| AC-6 | P4 | automated: `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | With the `retry` fixture the first load ends `failed`; `retry()` ends `ready` with the Keep recommendation |
| AC-7 | P4 | automated: `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | The `rest` fixture shows the Rest suggestion ("skip today's run") and the unchanged original session, with no alternative session |
| AC-8 | P4 | automated: `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | Parameterized over `.failed`, `.unavailable(.modelNotReady)` and a decision citing no computed factor: the displayed suggestion is the rules' suggestion and the rationale equals `RationaleTemplate.rules` for the same assessment |
| AC-9 | P5 | automated: `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | `AppRouter` starts at `.welcome` without launch arguments; the Try Demo action moves it to `.demo(.keep)`; the Today ViewModel built for that phase has `isDemo == true` and a Demo label; no profile is read |

## Phase 1: Today use case and reduced session in Domain

Skill: tdd

Add the policy-neutral Domain pieces the Today screen needs, test-first, without touching `Readiness/` or `Recommendation/`.

### Changes Required

- **File**: `Packages/RunReadyKit/Sources/Domain/Plan/WorkoutAdjustment.swift`
  - **Intent**: Express what happens to the planned session for each suggestion (D1).
  - **Contract**: `public enum WorkoutAdjustment: Sendable, Equatable { case keep(PlannedWorkout); case reduce(original: PlannedWorkout, alternative: PlannedWorkout); case rest(original: PlannedWorkout) }`, and `extension PlannedWorkout { public func adjusted(for suggestion: Suggestion) -> WorkoutAdjustment }`. Reduce: alternative kind `.easy`, minutes `plannedMinutes * 2 / 3`, same day.
- **File**: `Packages/RunReadyKit/Sources/Domain/DomainError.swift`
  - **Intent**: The use-case error enum (D-12).
  - **Contract**: `public enum DomainError: Error, Sendable, Equatable { case inputsUnavailable }`.
- **File**: `Packages/RunReadyKit/Sources/Domain/Today/RecoveryInputsRepository.swift`
  - **Intent**: The boundary that supplies today's inputs (D3).
  - **Contract**: `public protocol RecoveryInputsRepository: Sendable { func inputs(for day: LocalDay) async throws(DomainError) -> RecommendationInputs }`.
- **File**: `Packages/RunReadyKit/Sources/Domain/Today/TodayRecommendation.swift`
  - **Intent**: What Today renders.
  - **Contract**: `public struct TodayRecommendation: Sendable, Equatable { workout: PlannedWorkout; result: DailyRecommendationResult; adjustment: WorkoutAdjustment? }`.
- **File**: `Packages/RunReadyKit/Sources/Domain/Today/LoadTodayRecommendation.swift`
  - **Intent**: The use case (D2).
  - **Contract**: `public struct LoadTodayRecommendation: Sendable { init(clock: any AppClock, repository: any RecoveryInputsRepository, decider: any RecommendationDecider); func callAsFunction() async throws(DomainError) -> TodayRecommendation }`. Today = `LocalDay(date: clock.now, calendar: clock.calendar)`; the recommendation comes from `ComputeDailyRecommendation(clock:decider:)` unchanged; `adjustment = workout.adjusted(for: recommendation.suggestion)` for `.recommendation`, `nil` for `.incompleteData`.
- **File**: `Packages/RunReadyKit/Tests/DomainTests/WorkoutAdjustmentTests.swift`, `Packages/RunReadyKit/Tests/DomainTests/LoadTodayRecommendationTests.swift`
  - **Intent**: Red-green tests: 30 → 20 easy, 45 → 30, 31 → 20 (rounded down), Rest keeps the original, Keep keeps it; the use case asks the repository for the clock's day, passes the result through, sets the adjustment, returns `nil` adjustment for incomplete data, and rethrows `.inputsUnavailable`. Reuse `TestClock`, `RecoveryFixtures` and `FakeRecommendationDecider`; add an in-file fake repository.

#### Automated Verification

- Domain tests pass, including the new adjustment and use-case tests, via `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Phase 2: Deterministic Demo fixtures, repository and decider

Skill: implement

Give Demo Mode its synthetic data, with its tests written alongside in a new `DemoDataTests` module. The module needs a manifest edit first, so this phase cannot record a red run before production changes.

### Changes Required

- **File**: `Packages/RunReadyKit/Package.swift` *(requires approval)*
  - **Intent**: Add `.testTarget(name: "DemoDataTests", dependencies: ["DemoData", "Domain"])`.
- **File**: `Packages/RunReadyKit/Sources/DemoData/DemoFixture.swift`
  - **Contract**: `public enum DemoFixture: String, CaseIterable, Sendable, Hashable, Codable { case keep, reduce, rest, missingSleep, loading, retry }` with `public static let defaultFixture: DemoFixture = .keep`.
- **File**: `Packages/RunReadyKit/Sources/DemoData/DemoClock.swift`
  - **Contract**: `public enum DemoClock { public static let clock: FixedClock }` at 2026-12-01 07:00, Gregorian, GMT.
- **File**: `Packages/RunReadyKit/Sources/DemoData/DemoRecoveryHistory.swift`
  - **Intent**: Build `RecommendationInputs` per fixture from the demo clock's day: 14 prior days of HRV, resting HR and sleep at a constant baseline; today at baseline (keep), HRV mildly low (reduce, non-strong), HRV strongly low (rest), sleep missing today (missingSleep); all weekdays available; planned workout keep = easy 40 min, reduce = tempo 30 min, rest = intervals 45 min, missingSleep = easy 40 min. No `Date()`; dates derive from the demo calendar.
- **File**: `Packages/RunReadyKit/Sources/DemoData/DemoRecoveryInputsRepository.swift`
  - **Contract**: `public actor DemoRecoveryInputsRepository: RecoveryInputsRepository { public init(fixture: DemoFixture) }`. `loading` suspends until cancelled (then throws `.inputsUnavailable`); `retry` throws `.inputsUnavailable` on its first call and returns the Keep inputs afterwards; other fixtures return their inputs.
- **File**: `Packages/RunReadyKit/Sources/DemoData/DemoRecommendationDecider.swift`
  - **Contract**: `public struct DemoRecommendationDecider: RecommendationDecider { public init() }` returning `.decided(AIDecision(suggestion: assessment.suggested, citedFactors: [top factor], explanation: "Demo"))`, or `.failed` when there is no factor (D5).
- **File**: `Packages/RunReadyKit/Tests/DemoDataTests/DemoFixtureTests.swift`
  - **Intent**: Through the real `LoadTodayRecommendation`: keep → high/keep with an AI rationale naming a computed factor; reduce → moderate/reduce with a 20-min easy alternative; rest → low/rest with the original kept; missingSleep → `incompleteData` containing `.today(.sleep)`; retry → first call throws, second returns keep; every fixture is deterministic across two runs.

#### Automated Verification

- DemoData tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter '^DemoDataTests\.'`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Phase 3: swift-dependencies keys and live values in Data

Skill: implement

Introduce `swift-dependencies` at the edge (D4).

### Changes Required

- **File**: `Packages/RunReadyKit/Package.swift` *(requires approval)*
  - **Intent**: Add the `swift-dependencies` package (`from: "1.9.0"`) and the `Dependencies` product to `Data`. Domain and DemoData stay free of it.
- **File**: `Packages/RunReadyKit/Package.resolved` *(requires approval)*
  - **Intent**: The pinned resolution produced by `swift package resolve`.
- **File**: `Packages/RunReadyKit/Sources/Data/Dependencies/AppClockKey.swift`, `RecommendationDeciderKey.swift`, `RecoveryInputsRepositoryKey.swift`, `LiveAppClock.swift`, `UnavailableRecoveryInputsRepository.swift`
  - **Contract**: `extension DependencyValues { public var appClock: any AppClock; public var recommendationDecider: any RecommendationDecider; public var recoveryInputsRepository: any RecoveryInputsRepository }`; live values as in D4; `testValue`s that report an unimplemented dependency.
- **File**: `Packages/RunReadyKit/Tests/DataTests/DependencyKeysTests.swift`
  - **Intent**: The live recovery-inputs placeholder throws `.inputsUnavailable`; `LiveAppClock` returns the overridden `\.date` and `\.calendar` under `withDependencies`.
- **File**: `project.yml` *(requires approval)*
  - **Intent**: Declare the `swift-dependencies` package and link its `Dependencies` product to the `RunReady` app target only, then regenerate the project. `RunReadyTests` links no package product (F1): it is hosted in the app, and a second static copy would split `DependencyValues` state.

#### Automated Verification

- Package tests pass via `xcrun swift test --package-path Packages/RunReadyKit`.
- The app still builds and its existing tests pass via `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Phase 4: Today ViewModel and view

Skill: implement

Replace the placeholder with the real Today screen. Write the ViewModel tests first.

### Changes Required

- **File**: `RunReady/Features/Today/TodayViewModel.swift`
  - **Contract**: `@Observable final class TodayViewModel` with `@ObservationIgnored @Dependency(\.appClock)`, `(\.recoveryInputsRepository)`, `(\.recommendationDecider)`; `init(isDemo: Bool)`; `state: State` with `enum State { case loading, incompleteData(CompletenessDisplay), ready(TodayDisplay), failed(message: String) }`; `func load() async` (sets `.loading` first, clearing any earlier decision, then runs `LoadTodayRecommendation`); `func retry() async`; `isDemo`, `demoLabel`, `disclaimer`. Mapping only: category, workout text, suggestion text, alternative text (Reduce: easy session minutes; Rest: "Skip today's run", original kept), rationale text, factor rows (display name + impact), completeness message listing missing inputs. No readiness or fallback rule.
- **File**: `RunReady/Features/Today/TodayView.swift`
  - **Intent**: Render each state; Demo badge and disclaimer always visible in Demo; Retry button in `failed`; `#Preview` per state (loading, keep, reduce, rest, missing sleep, failed) built from DemoData under `withDependencies`.
- **File**: `RunReady/Composition/A11yID.swift`
  - **Intent**: `Today.demoBadge`, `disclaimer`, `loading`, `category`, `plannedWorkout`, `suggestion`, `alternative`, `rationale`, `factors`, `completeness`, `error`, `retry` (`"today.<element>"`).
- **File**: `RunReady/Composition/DemoDependencies.swift`
  - **Contract**: `enum DemoDependencies { static func apply(_ values: inout DependencyValues, fixture: DemoFixture) }` installing `DemoClock.clock`, `DemoRecoveryInputsRepository(fixture:)`, `DemoRecommendationDecider()` (D5).
- **File**: `RunReadyTests/TodayViewModelTests.swift`, `RunReadyTests/TodayTestFakes.swift`
  - **Intent**: The first test asserts that a `withDependencies` override (a fake repository and decider) reaches a `TodayViewModel` created inside it, so a linking mistake fails immediately and clearly (F1). Then AC-1, AC-2, AC-3, AC-6, AC-7 through `DemoDependencies.apply` with each fixture; AC-4 with a suspendable fake repository (state is `loading` with no decision before it resumes, also after a previous `ready`); AC-8 parameterized over failed / unavailable / uncited decider outcomes with the Keep inputs, comparing the rationale to `RationaleTemplate.rules` for the same assessment.
- **File**: `RunReadyTests/AppSmokeTests.swift`
  - **Intent**: Update the smoke test to the new `TodayView` initializer.

#### Automated Verification

- ViewModel tests pass via `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Phase 5: Welcome, AppRouter and the Demo entry

Skill: implement

Add the Welcome screen and the Demo entry path, compose Demo Mode at the app root, and update the Maestro flows.

### Changes Required

- **File**: `RunReady/Navigation/AppRouter.swift`
  - **Contract**: `@Observable final class AppRouter { enum Phase: Hashable, Codable { case welcome, demo(DemoFixture) }; private(set) var phase: Phase; init(phase: Phase = .welcome); func enterDemo(fixture: DemoFixture = .defaultFixture) }` (D6).
- **File**: `RunReady/Composition/LaunchConfiguration.swift`
  - **Contract**: `struct LaunchConfiguration { init(arguments: [String]); var initialPhase: AppRouter.Phase }`: `-demoMode` → `.demo(fixture)`, `-fixture <name>` picks the fixture (unknown names fall back to `.defaultFixture`), otherwise `.welcome`.
- **File**: `RunReady/Features/Welcome/WelcomeView.swift`, `RunReady/Features/Welcome/WelcomeViewModel.swift`
  - **Intent**: App name, one-line pitch, Try Demo button (`welcome.tryDemo`) that calls the `onTryDemo` closure; no live sign-in or profile; `#Preview`.
- **File**: `RunReady/RunReadyApp.swift`
  - **Intent**: Own the `AppRouter` built from `LaunchConfiguration(arguments: ProcessInfo.processInfo.arguments)`; show Welcome for `.welcome`; for `.demo(fixture)` create the `TodayViewModel(isDemo: true)` inside `withDependencies { DemoDependencies.apply(&$0, fixture: fixture) }` and show Today.
- **File**: `RunReady/Composition/A11yID.swift`
  - **Intent**: Add `Welcome.title`, `Welcome.tryDemo`.
- **File**: `RunReadyTests/WelcomeFlowTests.swift`, `RunReadyTests/DemoCompositionTests.swift`
  - **Intent**: AC-9: router starts at `.welcome`, `enterDemo()` → `.demo(.keep)`, the demo Today ViewModel has `isDemo` and a Demo label; `LaunchConfiguration` parses `-demoMode -fixture reduce`. AC-5: under `DemoDependencies.apply`, the resolved repository and decider are the DemoData types and a full load completes without any live dependency.
- **File**: `.maestro/flows/launch.yaml`, `.maestro/flows/today-demo.yaml`
  - **Intent**: Launch asserts `welcome.tryDemo`; the demo flow taps Try Demo and asserts `today.demoBadge`, `today.suggestion`, `today.rationale`, `today.disclaimer`.

#### Automated Verification

- App tests pass via `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- No HealthKit symbol exists in the app or package sources (AC-5) via `! git grep -nE '\bHealthKit\b|HKHealthStore|HKObjectType' -- RunReady Packages/RunReadyKit/Sources project.yml`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

#### Manual Verification

- AC-9 and AC-1: with the app installed on a booted iOS 27.2 simulator, `maestro test .maestro/flows` passes (Welcome → Try Demo → labelled Demo Today with a Keep suggestion, rationale and disclaimer).

## Testing Strategy

- Domain (P1) is test-first with `swift test`; DemoData (P2) adds its fixture tests in the same step (it needs a manifest edit first); both use a fixed clock and synthetic samples.
- Data keys (P3) get small Swift Testing checks with `withDependencies`.
- ViewModels (P4, P5) are tested with Swift Testing in `RunReadyTests` through the profile's `xcodebuild … test`; no snapshot tests.
- The visible journey is a Maestro flow in Demo Mode (manual, Maestro is not in the profile).

## References

- `context/changes/run-8-today-recommendation-in-iphone-demo-mode/handoff/requirements.md` (frozen snapshot)
- `context/product/releases/mvp.md#e-1`, `context/product/nfr.md` (NFR-1, NFR-2)
- `context/tech/architecture.md`, `context/.v1-archive/foundation/architecture.md` (D-6, D-12, D-13, D-14, D-17)

## Progress

### Phase 1: Today use case and reduced session in Domain

#### Automated

- [ ] 1.1 Domain tests pass with the adjustment and use-case tests
- [ ] 1.2 Lint passes

### Phase 2: Deterministic Demo fixtures, repository and decider

#### Automated

- [x] 2.1 DemoData fixture tests pass — 47f52a3
- [x] 2.2 Lint passes — 47f52a3

### Phase 3: swift-dependencies keys and live values in Data

#### Automated

- [x] 3.1 Package tests pass — 2ae612f
- [x] 3.2 App builds and existing tests pass — 2ae612f
- [x] 3.3 Lint passes — 2ae612f

### Phase 4: Today ViewModel and view

#### Automated

- [x] 4.1 Today ViewModel tests pass — 7c89f99
- [x] 4.2 Lint passes — 7c89f99

### Phase 5: Welcome, AppRouter and the Demo entry

#### Automated

- [x] 5.1 App tests pass with Welcome and Demo composition tests — 6b9439e
- [x] 5.2 No HealthKit symbol in sources — 6b9439e
- [x] 5.3 Lint passes — 6b9439e

#### Manual

- [ ] 5.4 AC-9 and AC-1 Maestro demo journey passes
