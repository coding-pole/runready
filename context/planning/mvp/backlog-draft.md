# Backlog draft: mvp

Migrated from the old roadmap. The tickets already exist as drafts; accepting this list and freezing the package publishes them to the tracker, if one is connected.

## E-1 · Onboarding, data sources and access

### mvp-onboarding-profile · Onboarding answers become a validated profile
Outcome: The answers of the onboarding interview (goal, workouts per week, available days) are held as one validated domain value that the rest of the app can rely on.
Scope: A Sendable `OnboardingProfile` value in the Domain target with validation (workouts per week within the available days, at least one available day, a known goal), typed errors, and Swift Testing tests. No UI, no storage, no HealthKit.
Depends on: none
Light candidate: no


## E-2 · Daily readiness recommendation

### mvp-today-view-state · Today screen state from the daily recommendation
Outcome: A daily recommendation result, or the incomplete-data result, maps to one state the Today screen can show: category, factors and suggestion, or the data-completeness message.
Scope: A pure mapping in Domain from `DailyRecommendationResult` to a `TodayViewState` with tests, including that insufficient data never yields a readiness assessment (NFR-2). No SwiftUI view yet.
Depends on: mvp-onboarding-profile
Light candidate: no


## E-3 · Post-workout feedback, Watch and demo

### mvp-watch-snapshot · Versioned Watch snapshot payload
Outcome: Today's recommendation and the pending ratings can be encoded into one versioned payload that the iPhone sends to the Watch and the Watch decodes.
Scope: A versioned Codable `WatchSnapshot` DTO in the Data target (separate from the domain entities) with encode and decode round-trip tests and a rejection of an unknown version. No WatchConnectivity transport yet.
Depends on: mvp-today-view-state
Light candidate: no


