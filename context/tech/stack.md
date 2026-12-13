---
doc: stack
version: 1
status: accepted
accepted_revision: "sha256:fd6a2e484e522067b7b78a6b8e00d1fe20bf78d566ea6ba67abc922d4d6be260"
starter_id: "custom"
project_name: "runready"
package_manager: "spm"
custom_starter: {"name":"SwiftUI (Xcode iOS App + watchOS App, generated with XcodeGen)","docs_url":"https://developer.apple.com/documentation/swiftui"}
hints: {"language_family":"swift","team_size":"solo","deployment_target":"testflight","ci_provider":"none","ci_default_flow":"none","bootstrapper_confidence":"best-effort","path_taken":"custom","quality_override":false,"self_check_answers":{"typed":true,"from_official_starter":true,"conventions":true,"docs_current":true,"can_judge_agent":true},"has_auth":true,"has_payments":false,"has_realtime":false,"has_ai":true,"has_background_jobs":true}
history:
  - { version: 1, date: 2026-12-13, change: "Migrated from the v1 tech stack", by_change: "migration", adrs: [] }
---

# Technology stack

## Stack

- Language and UI: Swift 6 mode, SwiftUI, Observation. Minimum iOS 27.0 and watchOS 27.0.
- Project: one XcodeGen project with an iOS app and a watchOS app, plus a local Swift package `RunReadyKit` (Domain, Data, DemoData). SPM only.
- Data and platform: SwiftData, HealthKit (background delivery), WatchConnectivity, ASWebAuthenticationSession for Strava, Apple Foundation Models (on device).
- Dependency injection: Point-Free swift-dependencies, at the edge only.
- Tests and checks: Swift Testing, Maestro flows (Demo Mode), one XCUITest Watch smoke test, swift format, SwiftLint.
- Distribution: TestFlight. No CI in the one-week MVP.

## Why this stack

RunReady must ship an Apple Watch app (FR-011, FR-013) and read HealthKit data (FR-005, FR-010) on iPhone and Watch only, so native Swift and SwiftUI are the most direct fit. One XcodeGen project holds the iOS and watchOS targets and a local Swift package holds the shared code. WatchConnectivity makes sure each workout is rated once. ASWebAuthenticationSession handles Strava, the only authentication. The on-device AI decides (ADR-1), so Apple Foundation Models runs on the device and no cloud LLM is used, which keeps health data on the device. Supporting choices: SwiftData; SPM only; Clean Architecture with SwiftUI and Observation and no architecture framework; swift-dependencies for injection at the edge only (a DI library, not an architecture framework); Swift Testing, Maestro and one Watch smoke test; swift format with SwiftLint. Distribution is TestFlight with no CI for the one-week MVP. No registry starter covers this stack, so scaffolding confidence is best-effort and manual steps are expected.

## Alternatives Considered

- A cloud LLM for the daily decision: not chosen, because it would send health data off the device, against the privacy guardrail (ADR-1).
- A third-party architecture framework: not chosen; Clean Architecture with plain SwiftUI and Observation is used, and the injection library is limited to the edge.
- A registry starter: none covers an iOS plus watchOS app, so a custom XcodeGen project is used and scaffolding is best-effort.
- CI in the MVP: not chosen, because the one-week MVP ships through TestFlight.
- Other platform stacks (for example cross-platform): the migrated documents record no such comparison, so none is listed here. Add one if you evaluated it.
