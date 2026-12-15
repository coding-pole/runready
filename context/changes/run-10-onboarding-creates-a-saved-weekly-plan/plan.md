---
requirements_sha256: "sha256:29b9895435136417bb258df833ca18d2394039e06a5e9e5f666e73e68cb09570"
base_sha: "26a2dff40869c85576034bec597101a8fa476250"
research_sha256: null
ticket: "linear:RUN-10"
docs: {"context/product/nfr.md": "sha256:815078d64f9dfef5ea07954f95a5d98be736136c859fbbf0b0627316422cba95", "context/product/prd.md": "sha256:84587991284c4d7989a1a04dc8b609085a354b3efa6959aa198b1ed7b35af97c", "context/product/releases/mvp.md": "sha256:813e32b403525b8e22165cae7e6bff30bf5b8dc964ecc48e88a6fad227fb4072"}
plan_revision: 9
---

# Plan for onboarding that creates a saved weekly plan

## Overview

A new runner answers three onboarding questions (goal, workouts per week, available weekdays), reviews a one-week preview, corrects answers if needed, and saves a profile and plan on the device. After a relaunch, Today shows the saved plan's session for a scheduled day and, on an unscheduled day, a link to Week plus the next session instead of a recommendation (FR-001, FR-003, E-3).

Today the app has no onboarding and no persisted plan. `OnboardingProfile` validates answers (`Packages/RunReadyKit/Sources/Domain/Onboarding/OnboardingProfile.swift:10`), but nothing uses it. Today's planned session comes from `PlannedWorkoutSource.workout(for:)` (`Packages/RunReadyKit/Sources/Domain/Today/PlannedWorkoutSource.swift:5`), whose only implementation is a DEBUG-only fixed 30 min easy run (`Packages/RunReadyKit/Sources/Data/Dependencies/LivePlannedWorkoutSource.swift:16`). The Demo path goes Welcome to Today directly (`RunReady/RunReadyApp.swift:14`) and the Demo workout comes from the fixture (`Packages/RunReadyKit/Sources/DemoData/DemoRecoveryInputsRepository.swift:28`). There is no SwiftData, no Week screen, no tab navigation.

A pure Domain `PlanSketcher` turns a validated `OnboardingProfile` and today's `LocalDay` into a `WeeklyPlan` (sessions plus a shortfall count). A `TrainingPlanRepository` protocol (Domain) saves and loads one `SavedTrainingPlan` (profile and sessions) atomically. Data implements it with a SwiftData actor that lazily opens the store and maps `*Record` types, DemoData with an in-memory actor, so Demo and live stores can never touch each other (AC-8). `PlannedWorkoutSource` becomes async and is backed by the saved plan; `ResolveTodaySession` decides whether today is scheduled, unscheduled (with the next session) or has no plan, and `LoadTodayRecommendation` stays unchanged: the async source feeds `inputs.plannedWorkout` through `AssembleRecoveryInputs` (F11). Demo keeps its fixture workouts through a demo `PlannedWorkoutSource` (F1, fix A); the saved Demo plan drives only onboarding and Week. An `OnboardingViewModel` owns the editing, preview, saving and failed states and keeps answers on a failed save. Views, `AppRouter` phases and tab selection, and Maestro flows are wired last. No planning questions were needed; the approver's decisions on review r1 (F1 to F8) are folded in and the rest are derived from code and recorded as assumptions.

Requirements honored: FR-001, FR-003, E-3. NFR-1 (privacy): the profile and plan stay in a local SwiftData store, no network, fixtures synthetic (P4, P5, P7). NFR-2 (data completeness): the existing incomplete-data path in Today is untouched and an unscheduled day never shows a readiness decision, so missing data is never shown as poor recovery (P3, P8).

## Current State Analysis

- Domain value `OnboardingProfile` exists with typed errors (`Packages/RunReadyKit/Sources/Domain/Onboarding/OnboardingProfileError.swift:2`); it exposes `availability` in Calendar numbering (Sunday = 1) (`OnboardingProfile.swift:24`).
- `PlannedWorkout` (kind, minutes, `LocalDay`) and `WorkoutKind` (`.easy`, `.long`, ...) exist (`Packages/RunReadyKit/Sources/Domain/Plan/PlannedWorkout.swift:3`). `LocalDay` has `weekday(in:)` and `adding(days:in:)` (`Packages/RunReadyKit/Sources/Domain/LocalDay.swift:21`).
- `LoadTodayRecommendation` reads `inputs.plannedWorkout` (`Packages/RunReadyKit/Sources/Domain/Today/LoadTodayRecommendation.swift:27`). `AssembleRecoveryInputs` throws `.noTrainingPlan` when the source has no workout (`Packages/RunReadyKit/Sources/Domain/Health/AssembleRecoveryInputs.swift:19`). `PlannedWorkoutSource` is synchronous and is used by those two and by the Data keys (`Packages/RunReadyKit/Sources/Data/Dependencies/PlannedWorkoutSourceKey.swift:4`, `LiveRecoveryInputsRepository.swift:9`).
- `TodayViewModel` already has states `loading`, `incompleteData`, `ready`, `failed`, `healthAccessGuidance`, `noTrainingPlan` (`RunReady/Features/Today/TodayViewModel.swift:8`) and a DEBUG "test session" badge (`TodayViewModel.swift:51`).
- `AppRouter` holds only a phase enum, no tab or path (`RunReady/Navigation/AppRouter.swift:7`). `LaunchConfiguration` maps `-demoMode`/`-fixture` to a phase (`RunReady/Composition/LaunchConfiguration.swift:7`).
- Data has dependency keys only (`Packages/RunReadyKit/Sources/Data/Dependencies/`); no SwiftData code exists. `DemoDataTests` and `DataTests` targets exist (`Packages/RunReadyKit/Package.swift:23`). SwiftData is a system framework, so `Package.swift` and `project.yml` need no change.
- Caller inventory (grep at base, every changed signature is listed in the step that changes it): `PlannedWorkoutSource` conformers and callers (P3): `Domain/Health/AssembleRecoveryInputs.swift:19`, `Data/Dependencies/LivePlannedWorkoutSource.swift:4`, `Data/Dependencies/PlannedWorkoutSourceKey.swift:17` (`NoPlannedWorkoutSource`), `RunReadyTests/TodayLiveFakes.swift:46`, `Tests/DomainTests/AssembleRecoveryInputsTests.swift:22`, `RunReadyTests/TodayLiveStatesTests.swift:118`. `DomainError` exhaustive switch (P2): `RunReady/Features/Today/TodayViewModel.swift:100`. `suppliesTestSession` and `LivePlannedWorkoutSource()` (P4): `RunReady/Composition/LiveDependencies.swift:6`, `RunReadyTests/TodayLiveStatesTests.swift:118`, `Data/Dependencies/LiveRecoveryInputsRepository.swift:11`, `Data/Dependencies/PlannedWorkoutSourceKey.swift:5`. Demo factories `apply` and `todayViewModel` (P5): `RunReady/RunReadyApp.swift:22`, `RunReady/Features/Today/TodayView.swift:148,152,162`, `RunReadyTests/TodayViewModelTests.swift:11`, `RunReadyTests/DemoCompositionTests.swift:12,28`, `RunReadyTests/WelcomeFlowTests.swift:21`, `RunReadyTests/TodayLiveStatesTests.swift:90`. `TodayViewModel.init(isDemo:isTestSession:)` and `TodayView.init` (P8): `DemoDependencies.swift:21,32`, `LiveDependencies.swift:6`, `RunReadyTests/TodayLiveStatesTests.swift:20,52,108,114,116`, `RunReadyTests/AppSmokeTests.swift:6`, `RunReady/RunReadyApp.swift:19,22`, `TodayView.swift` previews. `LoadTodayRecommendation`, `LaunchConfiguration` and `WelcomeView` signatures do not change, so `LoadTodayRecommendationTests`, `DemoFixtureTests` and the `DependencyKeysTests` DomainError uses need no edit.

## Desired End State

- A new live runner enters onboarding from Welcome via Health Access. A runner choosing Try Demo enters Demo onboarding from Welcome. Invalid answers stay in setup with a correction message. Valid answers reach a preview of the sketched week; the runner can go back, change answers, see the updated preview, and save.
- Save persists profile and plan atomically in the store for the current mode, then routes to Today. A failed save keeps the answers visible with a retry.
- Today reads the saved plan: a scheduled day shows its session and the recommendation; an unscheduled day shows a link to Week and the next session if any, with no decision. Week is a minimal read-only list of the saved sessions.
- A Demo save never alters the live profile.

## What We're NOT Doing

- No weekly availability interview or mid-week schedule editing. That is RUN-11.
- No HealthKit reads, workout detection, ratings, Watch app flow, Strava, or network service.
- No multi-week progression, race calendar, or physiological claims about session templates.
- No `VersionedSchema` migration: no TestFlight build exists yet (AGENTS.md).
- No change to the Watch target, the Decision (Foundation Models) code, or the Health code.

## Implementation Approach

Bottom-up, test-first where the test runner can see it: pure Domain logic (P1 to P3, `tdd`), Data persistence (P4, `tdd`), then DemoData and composition (P5), then presentation (P6 to P8) and flows (P9). Presentation phases are `implement` because the profile's `targeted_test` runs only the Swift package; their checks are `xcodebuild ... -only-testing` runs of `RunReadyTests` (the profile's `build` command). Each phase keeps the package and the app building, so a checkpoint never leaves the tree red.

Sketch rules (P1), chosen to satisfy AC-3 and the Scope text exactly:
- The week is the calendar week of today, from `calendar.firstWeekday`, from today onward to the last day of that week. Eligible days are those whose weekday is in `OnboardingProfile.availability`.
- Slots = number of eligible days. Scheduled runs = `min(workoutsPerWeek, slots)`; the shortfall `workoutsPerWeek - scheduled` is reported and no past day is scheduled (Technical Notes).
- The first run goes on the earliest eligible day. Each further run goes on the unchosen eligible day with the greatest distance (in days) to the nearest chosen day; ties go to the earlier day. AC-3 (Mon, Wed, Fri available from Monday, two runs) gives Monday and Friday.
- Templates: general fitness 30 min `.easy`; returning 20 min `.easy`; race training 30 min `.easy`, and when the plan has at least two sessions the final session is 40 min `.long`.

Save failure (AC-9) is a typed throw from the repository, mapped by the use case to `DomainError`, and a ViewModel state that retains the answers.

### Approved iPhone design (F22)

Follow `context/design/README.md`, `context/design/screens/SCREENS.md`, the light and dark frames, and `context/design/design-system/tokens.json` on the refreshed main baseline. P7 introduces the shared SwiftUI tokens for the roles used in RUN-10. P8 reuses them. Check both appearances and the largest accessibility text size. Use native scrolling and reflow controls when the available width cannot support 44-point touch targets in one row. Show the Demo badge on changed Demo screens after Welcome.

| Phase and state | Frame and application |
| --- | --- |
| P7 goal and week choices | S-03 and S-04. Use the go palette, two question screens, progress segments and separate choice groups. |
| P7 invalid week choices | S-05 and S-28. Show the applicable correction before committing to preview and disable preview while invalid. |
| P7 preview and save | S-06 and S-29. List the remaining local week with session cards on scheduled days and a shortfall notice when needed. Change answers returns to the interview with existing selections. |
| P7 save failure | S-30. Show the answers, Try again and Change answers. Saving has no dedicated frame. Use the preview styling with a progress indicator and prevent duplicate submits while saving. |
| P7 live launch gate | No dedicated frame. Reuse the neutral loading and retry roles from S-10 and S-12 with plan-specific copy. |
| P8 Today no plan, unscheduled and read failure | S-14, S-15, S-25 and S-12. Preserve the existing no-plan fallback. New setup starts at the launch gate, so the S-14 plan CTA does not create a second setup entry. Apply the retry styling to the new plan-read failure. Existing recommendation and Health states retain their current styling. |
| P8 read-only Week | Use the neutral heading and day-slot styles from S-18 with the native Today/Week tab bar. Display saved sessions and the Demo badge as applicable. Edit, Pause, completion and recommendation content in S-18 are outside RUN-10. Week loading, empty and failed have no dedicated frames. Use the neutral roles and state-specific copy. |

The approved design notes mention a 15-point corner for compact controls, but that value is absent from the token source. Use the existing control radius for onboarding choice buttons and record the token gap in the handoff.

### Dependency key audit

Keys whose behavior this change adds or changes, with every site that must set them and whether the test or preview value changes behavior:

- `trainingPlanRepository` (new, P4). `liveValue`: on-disk `LiveTrainingPlanRepository` at the default store URL, built lazily. `testValue`: reports an issue and throws, so any test or preview that forgets to set it fails loudly. Readers: `OnboardingViewModel` (P6), `LaunchGateViewModel` (P7), `WeekViewModel` (P8) and the saved-plan `plannedWorkoutSource` live value. Sites that set it: `DemoDependencies.apply` and the onboarding and week factories (shared demo repository, P5, P6, P8); `OnboardingViewModelTests` (fake or failing repository, P6); `LaunchGateViewModelTests` (fake, P7); `WeekViewModelTests` (fake, P8); `DemoCompositionTests` (demo repository, P5); the previews of `OnboardingView`, `PlanPreviewView`, `LaunchGateView` and `WeekView` (demo or `DemoFailingTrainingPlanRepository`, built in `withDependencies`). `TodayViewModel` does not read it. No site relies on the live value in tests.
- `plannedWorkoutSource` (changed, P3 to P8). `liveValue` becomes the saved-plan source (P4); `testValue` stays a source that answers no plan, now async. Readers: `TodayViewModel` (P8) and `LiveRecoveryInputsRepository` through `RecoveryInputsRepositoryKey`. Behavior change at P8: an unset source resolves `.noPlan` before the recovery repository is reached, so every site that builds a Today ViewModel sets it: `DemoDependencies.apply` (fixture source), the `todayViewModel(error:)` factory (fixture source), `TodayLiveStatesTests.liveViewModel` (fixed source), the `withDependencies` blocks in `TodayViewModelTests` at lines 31, 92 and 154 (fixture source), and `TodayView` previews (through the factories). `DemoCompositionTests` and `WelcomeFlowTests` go through the factories.
- `recoveryInputsRepository`, `recommendationDecider`, `appClock`: unchanged.

Reachability: every new type or initializer used from a test target or the app is `public` (Domain: `PlanSketcher`, `WeeklyPlan`, `SavedTrainingPlan`, `TrainingPlanRepository`, `PersistenceError`, `SaveOnboardingPlan`, `ResolveTodaySession`, `TodaySession`; Data: `LiveTrainingPlanRepository` with `init(storeURL:)`, `SavedPlanWorkoutSource`, the `trainingPlanRepository` key; DemoData: `DemoTrainingPlanRepository`, `DemoFailingTrainingPlanRepository`, `DemoFixtureWorkoutSource`). `TrainingPlanRecord` and `PlanStore` stay internal to Data; tests reach them only through the public repository. App-target types (`OnboardingViewModel`, `LaunchGateViewModel`, `WeekViewModel`) are reached by `RunReadyTests` through `@testable import RunReady`.

## Phase 1: Sketch the weekly plan

Skill: tdd

Pure Domain logic for the sketch and the session templates. Covers AC-1 (count and eligible days), AC-3 and AC-4 at the Domain level. NFR-1 and NFR-2 do not apply: no data is stored or read.

### Changes Required

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/PlanSketcher.swift`
**Intent**: A `Sendable` struct (pure function `sketch(profile:from:calendar:) -> WeeklyPlan`) implementing the rules in Implementation Approach. Takes `LocalDay` and `Calendar` values, never reads the clock.
**Contract**: Sessions sorted by day, all on eligible days, none before `from`, none after the week's last day, count `min(workoutsPerWeek, slots)`.

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/WeeklyPlan.swift`
**Intent**: A `Sendable, Equatable` value: `sessions: [PlannedWorkout]` and `shortfall: Int`.
**Contract**: `shortfall == 0` unless the week had fewer eligible slots than requested runs.

**File**: `Packages/RunReadyKit/Tests/DomainTests/PlanSketcherTests.swift`
**Intent**: Swift Testing suite `PlanSketcherTests`: AC-3 case, count equals requested runs, all days eligible, templates per goal incl. the single-session race case, even spread for three runs, mid-week start with shortfall, week boundary with a non-Sunday `firstWeekday`. Fixed dates and a fixed `Calendar`; no `Date()`.

#### Automated Verification

- Sketch and template tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter PlanSketcherTests`.
- The whole package stays green via `xcrun swift test --package-path Packages/RunReadyKit`.

## Phase 2: Save the plan behind a repository

Skill: tdd

Domain contract for persistence and the use case that saves a validated profile with its plan. Covers AC-9 and AC-7 at the Domain level.

### Changes Required

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/SavedTrainingPlan.swift`
**Intent**: A `Sendable, Equatable` value holding the `OnboardingProfile` and the `WeeklyPlan` that were saved together.
**Contract**: Built only from a validated profile.

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/TrainingPlanRepository.swift`
**Intent**: Protocol with `save(_:) async throws(PersistenceError)` and `load() async throws(PersistenceError) -> SavedTrainingPlan?`. Saving replaces the previous plan atomically; a failed save leaves the previous plan intact.
**Contract**: `Sendable`; no framework types.

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/PersistenceError.swift`
**Intent**: The per-boundary error enum (D-12): `saveFailed`, `loadFailed`.

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/SaveOnboardingPlan.swift`
**Intent**: Use case struct (verb name, one `callAsFunction`). Takes `AppClock` and `TrainingPlanRepository` through `init`; sketches from today and saves, returns the saved plan; maps `PersistenceError` to `DomainError.planSaveFailed`.
**Contract**: A save error leaves nothing saved and surfaces `DomainError.planSaveFailed`.

**File**: `Packages/RunReadyKit/Sources/Domain/DomainError.swift`
**Intent**: Add `planSaveFailed` and `planLoadFailed` cases. `TodayViewModel` switches over this enum, so P8 handles the new cases; to keep each checkpoint building, P2 also adds a temporary mapping in `RunReady/Features/Today/TodayViewModel.swift` of both cases to the existing failed state.

**File**: `RunReady/Features/Today/TodayViewModel.swift`
**Intent**: Only the exhaustive-switch mapping for the two new `DomainError` cases (to `.failed`), so the app target still compiles.

**File**: `Packages/RunReadyKit/Tests/DomainTests/SaveOnboardingPlanTests.swift`
**Intent**: Tests with an in-test fake repository (`FakeTrainingPlanRepository`, an actor, in the same file): success saves the sketched plan; the repository error maps to `planSaveFailed`; a second save replaces the first (AC-7); a failing fake keeps the previous plan.

#### Automated Verification

- Use-case tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter SaveOnboardingPlanTests`.
- The whole package stays green via `xcrun swift test --package-path Packages/RunReadyKit`.
- The app target still builds with the new `DomainError` mapping via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.

## Phase 3: Resolve today's session from the saved plan

Skill: tdd

Make the planned-workout source async and let Today be scheduled, unscheduled or plan-less. Covers AC-6 at the Domain level. NFR-2: unscheduled days produce no decision and no data-completeness error.

### Changes Required

**File**: `Packages/RunReadyKit/Sources/Domain/Today/PlannedWorkoutSource.swift`
**Intent**: Make `workout(for:)` `async throws(DomainError)` and add `nextWorkout(after:) async throws(PersistenceError)` (the earliest planned session strictly after the day, or `nil`) plus `hasPlan() async throws(PersistenceError)`; the saved plan implements them in P4 and maps its `PersistenceError.loadFailed` to `DomainError.planLoadFailed` in `workout(for:)` (F21). A source with no saved plan answers `nil` / `false`; a read failure throws and is never read as "no plan".
**Contract**: `Sendable`. Ripple: `AssembleRecoveryInputs`, the Data keys and the tests listed in Current State Analysis.

**File**: `Packages/RunReadyKit/Sources/Domain/Today/ResolveTodaySession.swift`
**Intent**: Use case: for a day returns `TodaySession` = `.scheduled(PlannedWorkout)`, `.unscheduled(next: PlannedWorkout?)` or `.noPlan`. Takes `AppClock` and `PlannedWorkoutSource` through `init`. It maps a thrown `PersistenceError` from `nextWorkout(after:)` or `hasPlan()` to `DomainError.planLoadFailed` and propagates a `DomainError` from `workout(for:)`; a load error is never turned into `.noPlan` (F21).

**File**: `Packages/RunReadyKit/Sources/Domain/Today/TodaySession.swift`
**Intent**: The `Sendable, Equatable` enum above.

**File**: `Packages/RunReadyKit/Sources/Domain/Today/LoadTodayRecommendation.swift`
**Intent**: Not changed (F11, approver decision). The async `PlannedWorkoutSource` feeds `inputs.plannedWorkout` through `AssembleRecoveryInputs` for live, and the Demo source returns the fixture workout, so the existing Demo expectations (`Easy · 40 min`, `Tempo · 30 min`, `Intervals · 45 min`) do not change (F1). The listed file stays here only to mark that its `init` and `TodayRecommendation` are untouched.

**File**: `Packages/RunReadyKit/Sources/Domain/Health/AssembleRecoveryInputs.swift`
**Intent**: `await` the async source; behavior otherwise unchanged (still `.noTrainingPlan` when none).

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/LivePlannedWorkoutSource.swift`
**Intent**: Adapt to the async protocol only (behavior unchanged until P4 replaces it); the DEBUG placeholder stays reachable until P4.

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/PlannedWorkoutSourceKey.swift`
**Intent**: `NoPlannedWorkoutSource` (line 17) conforms to the async protocol and the new `nextWorkout(after:)` and `hasPlan()` requirements.

**File**: `Packages/RunReadyKit/Tests/DomainTests/ResolveTodaySessionTests.swift`
**Intent**: Scheduled day, unscheduled day with a later session, unscheduled day with none (`next == nil`), no plan; and a source whose reads throw yields `DomainError.planLoadFailed`, not `.noPlan` (F21); fake source in the file.

**File**: `Packages/RunReadyKit/Tests/DomainTests/AssembleRecoveryInputsTests.swift`
**Intent**: `FakePlannedWorkoutSource` (line 22) conforms to the async protocol and the new requirements; the tests at lines 73 and 137 are otherwise unchanged.

**File**: `RunReadyTests/TodayLiveFakes.swift`
**Intent**: `FixedPlannedWorkoutSource` (line 46) conforms to the async protocol and the new `nextWorkout(after:)` and `hasPlan()` requirements.

**File**: `RunReadyTests/TodayLiveStatesTests.swift`
**Intent**: Line 118 calls `LivePlannedWorkoutSource().workout(for:)`; add `await`/`try` for the async protocol.

#### Automated Verification

- Resolution tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter ResolveTodaySessionTests`.
- The whole package stays green via `xcrun swift test --package-path Packages/RunReadyKit`.
- The app target and its tests still build and pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.

## Phase 4: Persist the plan with SwiftData

Skill: tdd

Live `TrainingPlanRepository` and `PlannedWorkoutSource` on SwiftData. Covers AC-5 at the Data level. NFR-1: the store is local, no network, tests use synthetic values only.

### Changes Required

**File**: `Packages/RunReadyKit/Sources/Data/Persistence/TrainingPlanRecord.swift`
**Intent**: `@Model` class `TrainingPlanRecord` (goal, runs per week, available weekdays, sessions as primitive child values) plus a session `@Model` or Codable value type. Never leaves Data.
**Contract**: One current plan; mapped to and from `SavedTrainingPlan` with explicit mappers.

**File**: `Packages/RunReadyKit/Sources/Data/Persistence/LiveTrainingPlanRepository.swift`
**Intent**: `public actor LiveTrainingPlanRepository` with `public init(storeURL: URL)` (F19), so tests in `DataTests` and `RunReadyTests` can build one on a temporary store; `liveValue` passes the default live store URL. Implements `TrainingPlanRepository` and builds its `ModelContainer` and `ModelContext` lazily on first use inside the actor (so `DependencyKey.liveValue`, which cannot throw, never fails; F8). Container failures surface as `PersistenceError` from `load`/`save`. This is the `@ModelActor` pattern, written by hand because the macro builds its container at `init`. `save` deletes the previous record and inserts the new one in one transaction and throws `PersistenceError.saveFailed` on any SwiftData error. Wrapped in `#if canImport(SwiftData)`.

**File**: `Packages/RunReadyKit/Sources/Data/Persistence/SavedPlanWorkoutSource.swift`
**Intent**: Implements the async `PlannedWorkoutSource` from a `TrainingPlanRepository` (workout for day, next workout after day, has plan); read failures surface as `PersistenceError` (mapped to `DomainError.planLoadFailed` in `workout(for:)`).

**File**: `Packages/RunReadyKit/Sources/Data/Persistence/PlanStore.swift`
**Intent**: Builds a `ModelContainer` for a given store URL (default store URL for live, a temporary URL in tests), throwing a typed `PersistenceError` on failure. Called lazily by the repository.

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/TrainingPlanRepositoryKey.swift`
**Intent**: `DependencyKey` `trainingPlanRepository` (`liveValue` is the on-disk repository; `testValue` reports an issue and throws), per D-6.

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/PlannedWorkoutSourceKey.swift`
**Intent**: `liveValue` becomes the saved-plan source built from `trainingPlanRepository`; the DEBUG placeholder is retired.

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/LivePlannedWorkoutSource.swift`
**Intent**: Remove the DEBUG placeholder source and `suppliesTestSession` (replaced by the saved plan); update `LiveRecoveryInputsRepository` defaults accordingly.

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/LiveRecoveryInputsRepository.swift`
**Intent**: Default `plannedWorkouts` becomes the saved-plan source instead of `LivePlannedWorkoutSource()`.

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/RecoveryInputsRepositoryKey.swift`
**Intent**: Compile against the new source type; behavior unchanged.

**File**: `Packages/RunReadyKit/Tests/DataTests/TrainingPlanRepositoryTests.swift`
**Intent**: On a temporary on-disk store URL: save then load round-trips profile and sessions; a second container opened on the same URL (relaunch) loads the same plan (AC-5); a second save replaces the first; the saved-plan source returns the workout for a scheduled day, `nil` for others and the next session; a repository on an unusable store URL throws `PersistenceError` from `load` and `save` instead of crashing (F8).

**File**: `Packages/RunReadyKit/Tests/DataTests/DependencyKeysTests.swift`
**Intent**: Add a case for the new `trainingPlanRepository` key (the file has no use of the removed placeholder).

**File**: `RunReady/Composition/LiveDependencies.swift`
**Intent**: Line 6: drop `LivePlannedWorkoutSource.suppliesTestSession` (the Today test-session badge is removed in P8); pass `isTestSession: false` for now so the app compiles.

**File**: `RunReadyTests/TodayLiveStatesTests.swift`
**Intent**: Line 118: remove the `LivePlannedWorkoutSource.suppliesTestSession` expectation (the other `isTestSession` uses stay until P8).

#### Automated Verification

- Persistence tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter TrainingPlanRepositoryTests`.
- The whole package stays green via `xcrun swift test --package-path Packages/RunReadyKit`.
- The app target still builds and its tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.

## Phase 5: Demo store and composition

Skill: implement

Separate synthetic store for Demo Mode, a demo workout source that keeps fixture workouts, and the composition that selects the store per mode. Covers AC-8 (F1, F2, F5). NFR-1: demo data is synthetic and in memory only.

### Changes Required

**File**: `Packages/RunReadyKit/Sources/DemoData/DemoTrainingPlanRepository.swift`
**Intent**: In-memory actor implementing `TrainingPlanRepository`. It shares no storage with the live repository, so a demo save cannot change the live profile.

**File**: `Packages/RunReadyKit/Sources/DemoData/DemoFailingTrainingPlanRepository.swift`
**Intent**: Public repository whose `save` or `load` always throws a given `PersistenceError`, for the save-failed and launch-gate-failed previews and tests.

**File**: `Packages/RunReadyKit/Sources/DemoData/DemoFixtureWorkoutSource.swift`
**Intent**: A `PlannedWorkoutSource` for a `DemoFixture` that returns the fixture's own workout for today (taken from `DemoRecoveryHistory`) and no next session. This keeps Demo fixtures and their tests unchanged (F1, fix A).

**File**: `Packages/RunReadyKit/Tests/DemoDataTests/DemoTrainingPlanRepositoryTests.swift`
**Intent**: A fresh demo repository starts empty, a save round-trips, and the fixture workout source returns each fixture's workout.

**File**: `RunReady/Composition/DemoDependencies.swift`
**Intent**: Only what compiles at P5: `apply` and the two `todayViewModel(...)` factories take the demo `TrainingPlanRepository` as a parameter and set `trainingPlanRepository` to it and `plannedWorkoutSource` to `DemoFixtureWorkoutSource`. No factory creates its own repository and there is no `static shared` (F2). The onboarding factory is added in P6 and the week factory in P8 (F13). Existing callers pass a repository explicitly.

**File**: `RunReady/RunReadyApp.swift`
**Intent**: The app root creates one `DemoTrainingPlanRepository` per Demo session (held as root state, not in `AppRouter`) and passes it to the Today factory; no other change at P5.

**File**: `RunReady/Features/Today/TodayView.swift`
**Intent**: Previews only (lines 148, 152, 162): build their view models through the factories with a demo repository, so the file compiles at P5.

**File**: `RunReadyTests/TodayViewModelTests.swift`
**Intent**: Line 11 (`apply`): pass a fresh `DemoTrainingPlanRepository()` explicitly.

**File**: `RunReadyTests/WelcomeFlowTests.swift`
**Intent**: Line 21 (`todayViewModel(fixture:)`): pass a fresh `DemoTrainingPlanRepository()` explicitly (F17).

**File**: `RunReadyTests/TodayLiveStatesTests.swift`
**Intent**: Line 90 (`todayViewModel(fixture:)`): pass a fresh `DemoTrainingPlanRepository()` explicitly (F17).

**File**: `RunReady/Composition/LiveDependencies.swift`
**Intent**: Not changed at P5 beyond a comment that live uses the on-disk store through the live keys.

**File**: `RunReadyTests/DemoCompositionTests.swift`
**Intent**: (a) Demo composition resolves `DemoTrainingPlanRepository` and `DemoFixtureWorkoutSource`, never the live ones; it is the repository instance passed in. (b) A save through the repository resolved under `apply` with the shared instance is visible through a second `apply` with the same instance (the Today factory scope). (c) AC-8 test (F5, F13): save through the demo-composed repository instance, then load from a `LiveTrainingPlanRepository` on a temporary on-disk store and assert `nil`. The cross-factory tests with onboarding and Week are added in P6 and P8.

#### Automated Verification

- The project is regenerated first via `xcodegen generate`, so new files under `RunReady/` and `RunReadyTests/` are in the Xcode project before any `xcodebuild` run (`project.yml` is unchanged).
- Demo store tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter DemoTrainingPlanRepositoryTests`.
- The app composition tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/DemoCompositionTests`. They include the shared-demo-repository test and the demo-save-leaves-live-store-empty test.

## Phase 6: Onboarding ViewModel

Skill: implement

State machine and display logic for the interview. Covers AC-1, AC-2, AC-7, AC-9. No framework code beyond Observation and Dependencies.

### Changes Required

**File**: `RunReady/Features/Onboarding/OnboardingViewModel.swift`
**Intent**: `@Observable final class` with an enum state (`editing`, `preview`, `saving`, `saveFailed`), the goal and week question steps and three answers (goal, runs per week, selected weekdays), displayable validation and eligibility for the preview through `OnboardingProfile` mapped to correction messages (`noAvailableDays`, `noWorkoutsPerWeek`, `moreWorkoutsThanAvailableDays`), a preview built by `PlanSketcher` from `@Dependency(\.appClock)`, `back()` to edit and re-preview, and `save()` through `SaveOnboardingPlan` with `@Dependency(\.trainingPlanRepository)`. On a save error the state is `saveFailed` and the answers are unchanged for retry. The preview shows the shortfall message when fewer slots remain than runs requested. Calls an `onSaved` closure on success; it never holds the router.
**Contract**: Display values are strings and small structs; weekday order follows `calendar.firstWeekday`.

**File**: `RunReady/Composition/DemoDependencies.swift`
**Intent**: Add `onboardingViewModel(...)` taking the same shared demo repository (F13).

**File**: `RunReady/Composition/LiveDependencies.swift`
**Intent**: Add `onboardingViewModel()` for live (resolves the live keys).

**File**: `RunReadyTests/DemoCompositionTests.swift`
**Intent**: Lines 12 and 28 (`apply`, `todayViewModel`) take a demo repository at P5. In P6, extend (F2): save through the onboarding factory's view model with the shared demo repository, then read through the Today factory's scope; the saved plan is visible.

**File**: `RunReadyTests/OnboardingViewModelTests.swift`
**Intent**: Swift Testing with a fixed `DemoClock`-style clock and a fake repository: valid answers reach a preview with exactly the requested session count on eligible days (AC-1); no weekdays and too many runs stay in editing with a message (AC-2); changing answers from the preview updates it and a save persists the corrected plan (AC-7); a failing repository yields `saveFailed` with the answers intact and a retry succeeds (AC-9); shortfall message.

#### Automated Verification

- The project is regenerated first via `xcodegen generate`, so new files under `RunReady/` and `RunReadyTests/` are in the Xcode project before any `xcodebuild` run (`project.yml` is unchanged).
- ViewModel tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/OnboardingViewModelTests -only-testing:RunReadyTests/DemoCompositionTests`.

## Phase 7: Onboarding screens and routing

Skill: implement

SwiftUI views, accessible identifiers, router phases and app wiring. Covers the Scope line "Route both Demo and live setup through the interview". NFR-1: Demo and live use separate stores through composition (one demo repository owned by the app root per Demo session, F2).

### Changes Required

**File**: `RunReady/Design/DesignTokens.swift`
**Intent**: Shared SwiftUI token roles used by P7 and P8, sourced from `context/design/design-system/tokens.json`. Provide adaptive go and neutral colors and the used semantic type, spacing, size and corner values. Resolve appearance from the system. Apply system rounded fonts with `@ScaledMetric(relativeTo:)` per token. Keep token values out of view bodies.

**File**: `RunReady/Features/Onboarding/OnboardingView.swift`
**Intent**: Build the goal step (S-03) and week step (S-04), including visible validation (S-05, S-28), with the shared tokens. Use the ViewModel's state for selection, copy, validation and button eligibility. Each editing, validation, preview, saving and save-failed state has a DemoData preview. Use typed accessibility identifiers for each choice and step action.

**File**: `RunReady/Features/Onboarding/PlanPreviewView.swift`
**Intent**: One-week preview with Save my plan and Change answers (S-06, S-29), plus a save-failed state with the answers and retry (S-30). Use the shared tokens and a dedicated `PlanPreviewViewModel` for display rows.

**File**: `RunReady/Features/Onboarding/PlanPreviewViewModel.swift`
**Intent**: Maps `WeeklyPlan` to display rows and the shortfall note.

**File**: `RunReady/Composition/A11yID.swift`
**Intent**: Add an `Onboarding` namespace (`onboarding.goal.<id>`, `onboarding.weekday.<n>`, `onboarding.runs.<n>`, `onboarding.next`, `onboarding.continue`, `onboarding.error`, `onboarding.preview`, `onboarding.back`, `onboarding.save`, `onboarding.saveError`, `onboarding.retry`) and `launch.retry`/`launch.error`. P8 adds the `Week` identifiers (`week.title`, `week.session`, `today.weekLink`, `today.nextSession`).

**File**: `RunReady/Navigation/AppRouter.swift`
**Intent**: Add an `onboarding(Mode)` phase (Mode: demo fixture or live), transitions (Welcome to onboarding, onboarding saved to Today) and `apply(_ link: DeepLink)`. Keep the router the only navigation state and free of dependencies (no `@Dependency`, no repository access). P8 adds native Today and Week tab selection after setup, with the current live or Demo mode carried by the phase.

**File**: `RunReady/Navigation/DeepLink.swift`
**Intent**: Minimal `DeepLink` type (`onboarding`, `today`; the `week` tab route is added in P8) parsed from `-route <name>`; every `-route` goes through `DeepLink` to `AppRouter.apply` (F6).

**File**: `RunReady/Features/Launch/LaunchGateViewModel.swift`
**Intent**: Launch gate (F3): `@Observable` ViewModel that loads `@Dependency(\.trainingPlanRepository).load()` once at live launch and reports `returningRunner` (a saved plan exists), `newRunner` (the load succeeded and found none) or `failed` (the load threw). A returning live runner skips Welcome and Health access and goes straight to Today; a new runner sees Welcome. A load failure is never treated as a new runner (F15): the root shows a failed state with a retry control (`launch.error`, `launch.retry`) and never reaches Welcome or onboarding, so a stored plan is never overwritten after a failed load. Retry reloads. Demo launches never consult the live store.

**File**: `RunReady/Features/Launch/LaunchGateView.swift`
**Intent**: Loading and retryable failure states for the gate, using the neutral styling from S-10 and S-12 with plan-specific copy and a DemoData preview per state.

**File**: `RunReadyTests/LaunchGateViewModelTests.swift`
**Intent**: With a fake repository: a saved plan gives `returningRunner`, none gives `newRunner`, a load error gives `failed` (not `newRunner`), a retry after the error loads the plan, and no save is attempted after a failed load; the router stays free of dependencies (constructed with no dependency overrides).

**File**: `RunReadyTests/DeepLinkTests.swift`
**Intent**: `-route` arguments parse into `DeepLink` and `AppRouter.apply` moves to onboarding or Today at P7. P8 covers the Week tab route.

**File**: `RunReady/Composition/LaunchConfiguration.swift`
**Intent**: `-demoMode` keeps landing on Demo Today with the fixture workout (no seeded plan, F1), so existing fixtures, tests and flows still work. `-route <name>` is parsed into a `DeepLink` and applied through `AppRouter.apply`; `-route onboarding` enters the Demo interview for Maestro.

**File**: `RunReady/RunReadyApp.swift`
**Intent**: Switch on the new phases. The root creates one `DemoTrainingPlanRepository` per Demo session and passes it to every demo factory (F2). At live launch the root shows the launch gate: a returning runner goes to Today, a new runner to Welcome then HealthAccess then onboarding, a failed load to the retry state.

**File**: `RunReady/Features/Welcome/WelcomeView.swift`
**Intent**: Callbacks unchanged in shape; "Try Demo" now enters onboarding in Demo mode (the router decides).

**File**: `RunReadyTests/WelcomeFlowTests.swift`
**Intent**: Adapt to the new transitions (Welcome to onboarding, onboarding saved to Today).

**File**: `RunReadyTests/AppRouterTests.swift`
**Intent**: Router transitions and launch configuration cases.

#### Automated Verification

- The project is regenerated first via `xcodegen generate`, so new files under `RunReady/` and `RunReadyTests/` are in the Xcode project before any `xcodebuild` run (`project.yml` is unchanged).
- Router and Welcome tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/WelcomeFlowTests -only-testing:RunReadyTests/AppRouterTests`.
- Launch gate and DeepLink tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/LaunchGateViewModelTests -only-testing:RunReadyTests/DeepLinkTests`.
- The full app suite passes via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.

## Phase 8: Today reads the saved plan, and Week

Skill: implement

Today's scheduled and unscheduled states and the minimal Week list that the link points to. Covers AC-5 (Today shows the saved session) and AC-6. NFR-2: the incomplete-data path stays as is.

### Changes Required

**File**: `RunReady/Features/Today/TodayViewModel.swift`
**Intent**: Read `@ObservationIgnored @Dependency(\.plannedWorkoutSource)` and use `ResolveTodaySession` first (Demo's source always yields `.scheduled`, so Demo Today is unchanged). Because `plannedWorkoutSource.testValue` answers no plan, every setup that builds a Today ViewModel sets the source explicitly (F18): see the files below. `.scheduled` continues into the existing recommendation flow (`LoadTodayRecommendation`). `.unscheduled(next:)` adds state `unscheduled(UnscheduledDisplay)` with a message, the next session text (or none) and a Week-link label, with no category, suggestion or rationale. `.noPlan` keeps the existing `noTrainingPlan` state. Map a thrown `planLoadFailed` to the `failed` state with retry, never to `noTrainingPlan` (F21). Remove the DEBUG test-session badge and `isTestSession` (the placeholder source is gone).
**Contract**: Today never asks the decider on an unscheduled day.

**File**: `RunReady/Features/Today/TodayView.swift`
**Intent**: Render the unscheduled states (S-15, S-25), no-plan fallback (S-14) and retryable plan-load failure (S-12) using the shared neutral tokens. The See my week control calls `onShowWeek` to select the Week tab. Add previews with and without a next session. Remove the test-session badge and update every existing preview that passes `isTestSession` (F14).

**File**: `RunReady/Features/Week/WeekView.swift`
**Intent**: Read-only Week screen listing the saved sessions by local weekday with neutral styles from S-18. The native Today tab returns to Today. Add DemoData previews for loading, empty, ready and failed states.

**File**: `RunReady/Features/Week/WeekViewModel.swift`
**Intent**: Loads the saved plan via `@Dependency(\.trainingPlanRepository)`, maps sessions to display rows; states loading, empty, ready, failed.

**File**: `RunReady/RunReadyApp.swift`
**Intent**: Render the same native Today/Week `TabView` for the live or Demo main phase, with the selected tab bound to the router. Forward Today’s `onShowWeek` to the same selection API used by the tab bar. Compose each tab from the current mode, using the root-owned Demo repository for Week.

**File**: `RunReady/Navigation/AppRouter.swift`
**Intent**: Own typed, Codable Today/Week tab selection, initially Today after onboarding. Keep the current mode when switching, and route the Week deep link through `apply` to Week. The Today screen’s See my week control selects the Week tab.

**File**: `RunReady/Navigation/DeepLink.swift`
**Intent**: Add the `week` link.

**File**: `RunReady/Composition/A11yID.swift`
**Intent**: Add the Week title and row, Today and Week tab, and next-session and Week-link identifiers. Use stable IDs for distinct interactive or test-asserted elements.

**File**: `RunReady/Composition/DemoDependencies.swift`
**Intent**: Drop the `isTestSession` parameter from the Today factories; the error factory `todayViewModel(error:)` (lines 26-33) also sets `plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)` so the `.noTrainingPlan`, health and read-failure previews reach the failing recovery repository (F18). Add `weekViewModel(...)` taking the shared demo repository (F13, F14).

**File**: `RunReady/Composition/LiveDependencies.swift`
**Intent**: Drop the `isTestSession` argument (F14) and add `weekViewModel()`.

**File**: `RunReadyTests/DemoCompositionTests.swift`
**Intent**: Extend (F2): save through the onboarding factory, then read through the Week factory with the same demo repository and see the saved plan.

**File**: `RunReadyTests/AppRouterTests.swift`
**Intent**: Test Today selection after onboarding, both directions of tab selection, preservation of live or Demo mode, and application of the Week route.

**File**: `RunReadyTests/DeepLinkTests.swift`
**Intent**: Cover the Week route from the launch argument and its application to router-owned selection.

**File**: `RunReadyTests/TodayViewModelTests.swift`
**Intent**: Unscheduled day with a later session shows the next session and omits the decision; unscheduled with none; scheduled shows the saved session (AC-6), a source whose read throws shows `failed` and not `noTrainingPlan` (F21), plus an AC-5 case: a real `SavedPlanWorkoutSource` over a `LiveTrainingPlanRepository` on a temporary on-disk store, saved then read by a fresh repository on the same URL, makes Today show the saved session for a scheduled day.

**File**: `RunReadyTests/WeekViewModelTests.swift`
**Intent**: Ready, empty and failed states.

**File**: `RunReadyTests/TodayTestFakes.swift`
**Intent**: Shared fake source and repository helpers for the tests above.

**File**: `RunReadyTests/TodayLiveStatesTests.swift`
**Intent**: Lines 13 to 20, 52, 108, 114 and 116: remove the `isTestSession` parameter and expectations. The `liveViewModel` helper (lines 13-20) also sets `plannedWorkoutSource` (default `FixedPlannedWorkoutSource(workout: easyWorkout(on: today))`, with a parameter to override it) so those cases reach the recovery repository (F18). The test at line 98 passes `FixedPlannedWorkoutSource(workout: nil)` to the helper, resolves `.noPlan` and keeps its `noTrainingPlan` expectation.

**File**: `RunReadyTests/TodayViewModelTests.swift`
**Intent**: The `withDependencies` blocks at lines 31, 92 and 154 (explicit clock, repository, decider) also set `plannedWorkoutSource = DemoFixtureWorkoutSource(fixture: .keep)` (F18); line 10 goes through `apply`, which already sets it.

**File**: `RunReadyTests/AppSmokeTests.swift`
**Intent**: Line 6: construct `TodayView` with the new `onShowWeek` parameter.

#### Automated Verification

- The project is regenerated first via `xcodegen generate`, so new files under `RunReady/` and `RunReadyTests/` are in the Xcode project before any `xcodebuild` run (`project.yml` is unchanged).
- Today and Week tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/TodayViewModelTests -only-testing:RunReadyTests/WeekViewModelTests`.
- The full app suite passes via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.

## Phase 9: Flows, format and lint

Skill: implement

Maestro flows for the new path, then format and lint across the project.

### Changes Required

**File**: `.maestro/flows/onboarding-demo.yaml`
**Intent**: Welcome, Try Demo, select goal and weekdays and runs, assert the preview sessions, go back, change, save, select the native Week tab from Today, then assert the saved Demo plan on Week. It does not assert the Today workout (Demo Today keeps the fixture workout) and does no Demo relaunch (F12). Uses the `A11yID` identifiers.

**File**: `.maestro/flows/today-demo.yaml`
**Intent**: Launches with `-demoMode` (fixture workout, no seeded plan) and keeps its fixture and Keep assertions; it no longer taps Try Demo, since Try Demo now enters onboarding (F9).

**File**: `.maestro/flows/launch.yaml`
**Intent**: Uses the Welcome path; adapt only if its assertions changed. `onboarding-demo.yaml` also uses the Welcome path.

**File**: `RunReady/Features/Onboarding/OnboardingView.swift`
**Intent**: Formatting and lint fixes only, together with the other files touched in P1 to P8 (`swift format -i`).

#### Automated Verification

- Format and lint pass via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The package suite passes via `xcrun swift test --package-path Packages/RunReadyKit`.

#### Manual Verification

- With the app installed on a booted simulator, `maestro test .maestro/flows` passes. Also check the P7/P8 frame states in light and dark appearance and the largest accessibility text size, including validation copy, answer retention and access to both tabs (AC-2, AC-6, AC-9). Optional, not gating: in live mode (not Demo) on a simulator, quit and relaunch the app and confirm Today shows the saved plan's session (extra evidence for AC-5; the gating AC-5 evidence is the automated checks).

## Scope

```yaml
allowed:
  - "Packages/RunReadyKit/Sources/Domain/**"
  - "Packages/RunReadyKit/Sources/Data/Persistence/**"
  - "Packages/RunReadyKit/Sources/Data/Dependencies/**"
  - "Packages/RunReadyKit/Sources/DemoData/**"
  - "Packages/RunReadyKit/Tests/**"
  - "RunReady/**"
  - "RunReadyTests/**"
  - ".maestro/flows/**"
requires_approval:
  - "Packages/RunReadyKit/Package.swift"
  - "Packages/RunReadyKit/Package.resolved"
  - "project.yml"
  - "Config/**"
prohibited:
  - "RunReadyWatch/**"
  - "RunReadyWatchUITests/**"
  - "Packages/RunReadyKit/Sources/Data/Health/**"
  - "Packages/RunReadyKit/Sources/Data/Decision/**"
```

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P6 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/OnboardingViewModelTests` | Valid goal, weekdays and run count reach a preview with exactly that many sessions on eligible days |
| AC-2 | P6 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/OnboardingViewModelTests` | No weekdays or too many runs stay in editing with a correction message |
| AC-3 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter PlanSketcherTests` | Mon, Wed, Fri available from Monday with two runs schedules Monday and Friday |
| AC-4 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter PlanSketcherTests` | Templates per goal, including 30 easy plus 40 long for a race plan of two or more sessions |
| AC-5 | P8 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/TodayViewModelTests` | A scheduled day shows the saved session from a real saved-plan source on a temporary store; P4's `TrainingPlanRepositoryTests` prove the round trip across containers and the optional live-mode relaunch check (9.3) is extra, non-gating evidence |
| AC-6 | P8 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/TodayViewModelTests` | Unscheduled day shows the Week link and the next session, with no decision |
| AC-7 | P6 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/OnboardingViewModelTests` | Going back, changing answers and saving persists the corrected plan |
| AC-8 | P5 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/DemoCompositionTests` | A save through the demo-composed repository leaves a live repository on a temporary on-disk store empty (nil); the composition test also resolves only demo implementations |
| AC-9 | P6 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/OnboardingViewModelTests` | A failing repository leaves the answers visible and a retry can succeed |

## Testing Strategy

- Domain logic is test-first with Swift Testing and a fixed calendar and dates (no `Date()` in the package, SwiftLint enforces it): `PlanSketcherTests`, `SaveOnboardingPlanTests`, `ResolveTodaySessionTests`.
- Data tests use temporary on-disk SwiftData stores (not the default app store) and never touch HealthKit or the network.
- ViewModel tests run in `RunReadyTests` with fakes and `DemoClock`; there are no snapshot tests.
- Maestro runs the iOS flows in Demo Mode; the Watch smoke test is untouched.

## Technical Assumptions

- Week is a native read-only tab so the AC-6 link and Demo flow reach the same saved-plan screen. The S-18 editing and completion material remains with later tickets.
- The week of the sketch is the calendar week from `calendar.firstWeekday`; after that week ends the saved plan yields no scheduled session and Today shows the unscheduled state without a next session. Multi-week behavior is out of scope. Risk: a runner reopening the app a week later sees no sessions until RUN-11.
- "As evenly as possible" is implemented as greedy maximum distance to the nearest chosen day with earlier-day tie-breaks (consistent with AC-3). Risk: for 3 or more runs another reading may differ; tests pin the chosen behavior.
- `PlannedWorkoutSource` is made async (it reads SwiftData) instead of caching a snapshot. Risk: touches RUN-9's assembler and tests; the public `TodayRecommendation` result is unchanged.
- `-demoMode` keeps landing directly on Demo Today with the fixture workout (no seeded plan); the interview is reached through Welcome or `-route onboarding`, and the saved Demo plan drives only onboarding and Week.
- F7 (review r1): a runner whose saved week has ended stays on Today's unscheduled state until RUN-11; no re-entry to onboarding is added. Decision: keep as is (RUN-11 scope).
- F6 (review r1): `-route` still goes through a minimal `DeepLink`. The updated design uses router-owned Today/Week tab selection. The Week button selects the tab.
- The DEBUG placeholder source and its Today badge are removed, as the Scope says to use the saved session instead.
- Plan does not need `-resetState`; Maestro uses `clearState: true`.

## Rollout and Rollback

Not applicable beyond a normal merge: there is no TestFlight build, backend or shipped schema yet. Rollback is reverting the change; the store is local and holds only this plan. Schema migration begins once TestFlight builds exist.

## References

- Frozen requirements: `handoff-r2/requirements.md`
- Approved iPhone design: `context/design/README.md`, `context/design/screens/SCREENS.md`, `context/design/design-system/tokens.json`
- `context/product/releases/mvp.md` (E-3), `context/product/nfr.md` (NFR-1, NFR-2)
- `context/tech/architecture.md`, `AGENTS.md`
- `Packages/RunReadyKit/Sources/Domain/Onboarding/OnboardingProfile.swift`
- `Packages/RunReadyKit/Sources/Domain/Today/LoadTodayRecommendation.swift`
- `RunReady/Features/Today/TodayViewModel.swift`

## Progress

### Phase 1: Sketch the weekly plan

#### Automated

- [x] 1.1 Sketch and template tests pass — 5d475f5
- [x] 1.2 Whole package stays green — 5d475f5

### Phase 2: Save the plan behind a repository

#### Automated

- [x] 2.1 Use-case tests pass — ec5a56f
- [x] 2.2 Whole package stays green — ec5a56f
- [x] 2.3 App target still builds and tests pass — ec5a56f

### Phase 3: Resolve today's session from the saved plan

#### Automated

- [x] 3.1 Resolution tests pass — b4b24fc
- [x] 3.2 Whole package stays green — b4b24fc
- [x] 3.3 App target and tests still pass — b4b24fc

### Phase 4: Persist the plan with SwiftData

#### Automated

- [x] 4.1 Persistence tests pass — 49981b6
- [x] 4.2 Whole package stays green — 49981b6
- [x] 4.3 App target still builds and tests pass — 49981b6

### Phase 5: Demo store and composition

#### Automated

- [x] 5.1 Demo store tests pass — 4778ed6
- [x] 5.2 Composition tests pass — 4778ed6
- [x] 5.3 Project regenerated — 4778ed6

### Phase 6: Onboarding ViewModel

#### Automated

- [x] 6.1 ViewModel tests pass — 07e0608
- [x] 6.2 Project regenerated — 07e0608

### Phase 7: Onboarding screens and routing

#### Automated

- [x] 7.1 Router and Welcome tests pass — e397698
- [x] 7.2 Full app suite passes — e397698
- [x] 7.3 Launch gate and DeepLink tests pass — e397698
- [x] 7.4 Project regenerated — e397698

### Phase 8: Today reads the saved plan, and Week

#### Automated

- [x] 8.1 Today and Week tests pass — 5097dc7
- [x] 8.2 Full app suite passes — 5097dc7
- [x] 8.3 Project regenerated — 5097dc7

### Phase 9: Flows, format and lint

#### Automated

- [x] 9.1 Format and lint pass — d780209
- [x] 9.2 Package suite passes — d780209

#### Manual

- [ ] 9.3 Maestro flows pass with relaunch (AC-5)
