---
starter_id: custom
custom_starter:
  name: SwiftUI (Xcode iOS App + watchOS App, generated with XcodeGen)
  docs_url: https://developer.apple.com/documentation/swiftui
package_manager: spm
project_name: runready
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

RunReady has to have an Apple Watch app (FR-011, FR-013) and read HealthKit data (FR-005, FR-010), and it targets iPhone + Watch only. That makes native Swift/SwiftUI the most direct fit: one project with iOS and watchOS app targets and shared code, HealthKit background delivery for workout detection, WatchConnectivity so each workout is rated only once across devices, and `ASWebAuthenticationSession` for Strava OAuth (the only auth; there is no RunReady account). Cross-platform options (Expo, Flutter) would still need a hand-written Swift Watch target, for no benefit. The solo developer chose on-device AI through Apple's Foundation Models framework and ruled out cloud LLM APIs, which keeps health data on the device as the privacy guardrail requires. Supporting choices: SwiftData for the local profile, plan and ratings; XcodeGen's `project.yml` instead of a hand-edited `.pbxproj`, so agents edit plain text; Swift Package Manager for dependencies; and plain SwiftUI with the Observation framework (`@Observable`) as the app architecture. The developer decided against third-party architecture libraries such as TCA, because they are too much for a 1-week MVP. Distribution goes through TestFlight. The 1-week MVP has no CI/CD on purpose.
