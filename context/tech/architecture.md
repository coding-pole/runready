---
doc: architecture
version: 1
status: accepted
accepted_revision: "sha256:fc21816ec73e50b650751b74c171ae9909e4dc3700a16875f0b514ab7cd85834"
history:
  - { version: 1, date: 2026-12-13, change: "Placeholder created by the migration", by_change: "migration", adrs: [] }
---

# Architecture

## Context

RunReady is a single-user iPhone app with an Apple Watch companion. The user is a time-constrained runner who gets a daily keep / reduce / rest decision for the planned workout. There is no RunReady account and no backend: data lives on the user's devices. Around it are Apple Health (HealthKit) for recovery signals and workouts, Strava (and Garmin through Apple Health) as external sources, and Apple Foundation Models on the device for the final daily decision. The iPhone is the source of truth; the Watch shows the recommendation and sends wellbeing ratings back.

## Components

Clean Architecture in three layers, with dependencies pointing inward only (decisions D-1 to D-19 in the archived `context/.v1-archive/foundation/architecture.md`):

- Presentation: the iOS app and the watchOS app. Feature folders, an `@Observable` ViewModel for every view, a state-only `AppRouter` driven by `DeepLink`, and composition. No SwiftData `@Query` in views.
- Domain (`RunReadyKit/Domain`): imports Foundation only. Sendable entities, repository protocols, one verb-named use case per operation, `ReadinessEvaluator`, `PlanSketcher`, `DecisionPolicy`, `AppClock` and `Logging`.
- Data (`RunReadyKit/Data`) and DemoData: live repositories (HealthKit, SwiftData, WatchConnectivity, Strava, Keychain, Foundation Models), `*Record` models, mappers and dependency keys; DemoData holds the Demo Mode repositories, fixtures and a fixed clock. The SPM target graph enforces the dependency rule, and SwiftLint checks it as well.
- Daily recommendation flow: the rules compute the readiness category, the factors and a suggestion; the on-device model picks the final option and must cite at least one rules-computed factor, otherwise the rules' suggestion stands. The result records who decided (ADR-1).

## Data Model

The v1 architecture document names these concepts but does not define their fields. Fields are to be defined with the first tickets that need them.

- Domain entities as Sendable structs: the daily recommendation (category, factors, suggested option, who decided, rationale), the data-completeness result, wellbeing ratings per workout, the weekly plan sketch and the user's availability, the personal baseline of recovery signals, and calendar days as `LocalDay` values.
- SwiftData `*Record` types live in Data only and are mapped inside `@ModelActor` repositories.
- Watch payloads are versioned Codable DTOs (a snapshot of today's recommendation and pending ratings; a rating-submitted message), separate from the domain entities.

## Integrations

- HealthKit: recovery signals and workouts, with background delivery on the iPhone.
- WatchConnectivity: the iPhone sends a snapshot with `updateApplicationContext`; the Watch sends ratings with `transferUserInfo`; ratings are deduplicated by workout.
- Strava: ASWebAuthenticationSession; the credential is kept out of the public repository (open question in the PRD).
- Garmin: through Garmin Connect and Apple Health sync for the MVP.
- Apple Foundation Models: on device only; no cloud LLM.

## Cross-Cutting Concerns

- Authentication: Strava only, no RunReady account.
- Errors: one typed error enum per boundary with typed throws; missing data is a result (`DataCompleteness`), never an error.
- Logging: a thin `Logging` protocol in Domain, `os.Logger` in Data, health values always private.
- Time: `AppClock` and `LocalDay`; no midnight `Date` arithmetic.
- Concurrency: Swift 6 mode; MainActor default in the app targets, Sendable values and actors in the package.
- Testability: typed accessibility identifiers, a preview per view state, and the launch arguments `-demoMode`, `-fixture`, `-route`, `-resetState`.
- Testing pyramid: domain and data with `swift test`, ViewModels with Swift Testing, iOS flows with Maestro in Demo Mode, one Watch smoke test.
- Privacy: no health data leaves the device without consent (NFR-1).

## Risks

- Non-deterministic final suggestion from the on-device model: contained by the citation rule, the rules fallback, and tests that never call the real model (ADR-1).
- Garmin developer approval is outside the user's control: contained by the Apple Health fallback.
- Strava credential handling under the privacy guardrail: open.
- One-week timeline for full scope, acknowledged on 2026-11-30.
- Scaffolding confidence is best-effort because no registry starter fits: manual steps are expected.
- Follow-ups from v1 not yet gated: update `AGENTS.md` and the decision text to match ADR-1, and record the check commands in the repository profile once the scaffold exists.
