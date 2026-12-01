# RunReady — Architecture

Status: agreed 2026-12-01 in an architecture Q&A (decisions D-1 … D-19 below). `AGENTS.md` holds the short, checkable rules. This file holds the shape and the reasons. Where they disagree, fix one of them, don't pick one silently.

## Decisions

| ID | Area | Decision |
| --- | --- | --- |
| D-1 | Pattern | Clean Architecture: Presentation / Domain / Data |
| D-2 | Modules | One local SPM package `RunReadyKit` (targets `Domain`, `Data`, `DemoData`). App targets hold Presentation + composition only |
| D-3 | Use cases | One struct per operation, verb-named, `callAsFunction`, init-injected repository protocols + `AppClock` |
| D-4 | Presentation | A `@Observable` ViewModel for **every** view, reusable subviews included |
| D-5 | DI | A DI library |
| D-6 | DI library | Point-Free `swift-dependencies`, **at the edge only**: Data registers `DependencyKey`s, ViewModels use `@ObservationIgnored @Dependency`. Domain never imports it |
| D-7 | Decision | The AI decides, bounded by rules (revised 2026-12-01 by shape D-1 / ADR-1 of `foundation-baseline`): `ReadinessEvaluator` computes the category, factors and a suggested option; Foundation Models picks the final keep/reduce/rest (any of the three) and must cite at least one factor; otherwise, or when FM is unavailable, the rules' suggestion stands |
| D-8 | Persistence | Domain entities are `Sendable` structs. SwiftData `@Model` types (`*Record`) live only in Data and are mapped inside `@ModelActor` repositories. No `@Query` in views |
| D-9 | Watch | The iPhone is the source of truth. The Watch has no SwiftData; it receives `WatchSnapshot` via `updateApplicationContext` and sends ratings via `transferUserInfo` |
| D-10 | Concurrency | App targets: `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` + approachable concurrency. Package: nonisolated by default, `Sendable` values, I/O in actors. Swift 6 mode everywhere |
| D-11 | Targets | iOS 27.0 / watchOS 27.0 minimum |
| D-12 | Errors | One typed error enum per boundary, typed throws; Data → `DomainError` in use cases → view state in ViewModels. Missing data is a result (`DataCompleteness`), not an error |
| D-13 | Navigation | A state-only `AppRouter` (phase, tab, per-tab typed paths, sheet), driven by `DeepLink` from URLs, notifications and the `-route` launch argument |
| D-14 | Testing | Pyramid: Domain + Data via `swift test`; ViewModels via Swift Testing + `.dependencies {}`; iOS flows via Maestro in Demo Mode; one XCUITest Watch smoke test; no snapshot tests |
| D-15 | Lint/format | `swift format` (toolchain) + SwiftLint (semantic and custom rules), both in `full_check` |
| D-16 | Naming | Feature folders in the app, concept folders in Domain, role suffixes (see AGENTS.md) |
| D-17 | Time | Domain gets `now`/`Calendar` from an `AppClock` protocol; calendar days are `LocalDay` values, never midnight `Date` arithmetic |
| D-18 | Logging | A thin `Logging` protocol in Domain (so use cases can log), an `os.Logger` implementation in Data, health values always `.private` |
| D-19 | UI testability | Typed `A11yID` namespace, `#Preview` per view state built on DemoData, launch arguments `-demoMode`, `-fixture`, `-route`, `-resetState` |

## Layers and the dependency rule

```
┌──────────────────────── App targets (Presentation) ───────────────────────┐
│ RunReady (iOS)                          RunReadyWatch (watchOS)            │
│  Features/*/ XxxView + XxxViewModel      Features/*/ XxxView + XxxViewModel│
│  Navigation/ AppRouter, DeepLink         Composition/                      │
│  Composition/ dependency wiring, A11yID                                    │
└───────────────┬──────────────────────────────────────┬────────────────────┘
                │ imports                              │ imports
┌───────────────▼────────────── RunReadyKit (SPM) ─────▼────────────────────┐
│ Data      LiveXxxRepository (HealthKit, SwiftData, WatchConnectivity,     │
│           Strava/ASWebAuthenticationSession, Keychain, FoundationModels), │
│           *Record @Model, mappers, OSLogLogger, DependencyKeys            │
│ DemoData  DemoXxxRepository, fixtures, FixedClock (Demo Mode + tests)     │
│              │ both import ▼                                              │
│ Domain    entities (Sendable structs), repository protocols, use cases,   │
│           ReadinessEvaluator, PlanSketcher, AppClock, Logging, DomainError│
│           Imports Foundation only.                                        │
└───────────────────────────────────────────────────────────────────────────┘
```

- Dependencies point inward only: Presentation → Data/DemoData → Domain. The SPM target graph enforces it.
- Domain imports only `Foundation`. It must not import SwiftUI, SwiftData, HealthKit, WatchConnectivity, FoundationModels, Dependencies or OSLog. SwiftLint checks this as well.
- `Data` code that uses iOS-only frameworks (HealthKit background delivery, FoundationModels, `ASWebAuthenticationSession`) is wrapped in `#if canImport(...)` / `#if os(iOS)`, so the package builds for watchOS.

## Daily recommendation flow (D-7)

```
RecoveryRepository ─┐
RatingRepository  ──┼─▶ ComputeDailyRecommendation (use case)
PlanRepository    ──┘        │
                             ├─▶ ReadinessEvaluator (pure)  → RulesAssessment{category, factors[], suggested, completeness}
                             │
                             ├─▶ RecommendationDecider (protocol)
                             │       ├ FoundationModelsDecider (Data, @Generable)  → AIDecision{suggestion, citedFactors[], rationale}
                             │       └ RulesOnlyDecider (Domain fallback)
                             │
                             └─▶ DecisionPolicy (pure, Domain): accept the AI decision only if
                                 citedFactors ⊆ factors and is non-empty; else use `suggested`
                                 + a template rationale
```

- If `completeness` is insufficient, the result is `.incompleteData(missing:)`. The decider is not called, and the UI shows a data-completeness message (NFR).
- The AI may pick any of keep / reduce / rest. It is bounded by the citation rule, not by distance from the rules' suggestion (ADR-1).
- The final `DailyRecommendation` records `decidedBy: .rules | .ai(citedFactors:)`, so the rationale can always be traced back to its inputs (PRD OQ 3).
- Tests for `DecisionPolicy` and `ReadinessEvaluator` are deterministic. The FM decider is never called in unit tests.

## Watch sync (D-9, FR-011, FR-013)

```
iPhone                                               Watch
SwiftData + engine
  │ updateApplicationContext(WatchSnapshot)  ───────▶  cache snapshot (Codable, app group)
  │   { today: DailyRecommendationDTO,                 show recommendation + pending prompts
  │     pendingRatings: [WorkoutID], version }
  │ ◀─────── transferUserInfo(RatingSubmitted{workoutID, score, ratedAt})
  │ RecordWellbeingRating: dedupe by workoutID (first rating wins)
  └─ push a new snapshot → the Watch drops the prompt
```

- Payloads are versioned `Codable` DTOs in `Data/Sync`. They are not the Domain entities themselves.
- A rating made on the iPhone also triggers a new snapshot, so the Watch never asks again.

## Navigation (D-13)

- `AppRouter` (an `@Observable` app-target type) holds `phase` (`.onboarding` | `.main`), `tab` (`.today` | `.week` | `.settings`), `todayPath: [TodayRoute]`, `weekPath: [WeekRoute]` and `sheet: AppSheet?` (`.rating(WorkoutID)` | `.weeklyCheckIn` | …). All routes are `Hashable & Codable`.
- `DeepLink` parses `runready://…` URLs and is the single entry point for URLs, notification taps and the `-route` launch argument. `AppRouter.apply(_:)` turns it into router state.
- Views push with `NavigationLink(value:)`. ViewModels don't hold the router. When they need programmatic navigation, they expose an intent that the owning view forwards to the router.

## Testing pyramid (D-14)

| Layer | Tool | Where | Run |
| --- | --- | --- | --- |
| Domain (TDD) | Swift Testing | `Packages/RunReadyKit/Tests/DomainTests` | `swift test` on macOS |
| Data | Swift Testing, in-memory SwiftData, fake sessions | `Packages/RunReadyKit/Tests/DataTests` | `swift test` |
| ViewModels | Swift Testing + `.dependencies {}` | `RunReadyTests/` | `xcodebuild test` (iOS sim) |
| iOS flows (6 PRD MVP steps) | Maestro, Demo Mode, `-fixture`/`-route` | `.maestro/flows/` | `maestro test .maestro/flows` |
| Watch smoke | XCUITest | `RunReadyWatchUITests/` | `xcodebuild test` (watchOS sim) |

## Follow-ups outside this doc (not yet gated)

These decisions touch documents owned by other `cp-*` skills. Each one goes through the harness and isn't edited by hand.

1. **PRD Open Questions 2–3 → `cp-prd`.** Shaped in change `foundation-baseline` (D-1, ADR-1): the on-device AI decides from rules-computed factors, must cite one, and falls back to the rules; nothing leaves the device. The PRD v2 revision goes through `cp-prd`.
2. **`tech-stack.md` → `cp-tech-stack-selector`.** D-6 adds `swift-dependencies`, while the doc's "Why this stack" rules out third-party *architecture* libraries. It is a DI library, not an architecture framework, but the doc should say so explicitly. D-11 (iOS/watchOS 27), Maestro (D-14) and SwiftLint (D-15) are new toolchain entries.
3. **`cp-onboard`** must record `swift test`, `swift format lint`, `swiftlint` and `maestro test` in `.cp/repository-profile.yaml` once the scaffold exists.
