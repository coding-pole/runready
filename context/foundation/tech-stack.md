---
starter_id: custom
custom_starter:
  name: "SwiftUI (Xcode iOS App + watchOS App, generated with XcodeGen)"
  docs_url: "https://developer.apple.com/documentation/swiftui"
package_manager: spm
project_name: runready
prd_sha256: "sha256:b26d31916f9dd95e05bd78a142746821a9f85f11230bac504fc5855fde9aed8f"
hints:
  language_family: swift
  team_size: solo
  deployment_target: testflight
  ci_provider: none
  ci_default_flow: none
  bootstrapper_confidence: best-effort
  path_taken: custom
  quality_override: false
  self_check_answers:
    typed: true
    from_official_starter: true
    conventions: true
    docs_current: true
    can_judge_agent: true
  has_auth: true
  has_payments: false
  has_realtime: false
  has_ai: true
  has_background_jobs: true
---

## Why this stack

RunReady must ship an Apple Watch app (FR-011, FR-013) and read HealthKit data (FR-005, FR-010) on iPhone and Watch only, so native Swift/SwiftUI is the most direct fit: one XcodeGen project with iOS and watchOS targets, a local Swift package for shared code, HealthKit background delivery, WatchConnectivity so each workout is rated once, and ASWebAuthenticationSession for Strava, the only auth. PRD v2 has the on-device AI decide (ADR-1), so Apple Foundation Models runs on device and no cloud LLM is used, keeping health data on the device. Supporting choices: SwiftData, SPM only, iOS/watchOS 27 minimum, Clean Architecture with SwiftUI and Observation and no architecture framework, Point-Free swift-dependencies for injection at the edge only (a DI library, not an architecture framework), Swift Testing plus Maestro flows and one XCUITest Watch smoke test, and swift format with SwiftLint. Details are in context/foundation/architecture.md. Distribution is TestFlight with no CI in the 1-week MVP. No registry starter covers this, so scaffolding confidence is best-effort and manual steps are expected.
