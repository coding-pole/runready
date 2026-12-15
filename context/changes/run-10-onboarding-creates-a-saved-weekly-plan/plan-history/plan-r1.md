---
requirements_sha256: "sha256:5cb9078cce74f3eccf72900a352426eef5ec5f583dd197a9be614ad43a304a3b"
base_sha: "01b5de7f017ab0e7f0cc7b0c70e6898e004f28ee"
research_sha256: null
ticket: "linear:RUN-10"
docs: {"context/product/nfr.md": "sha256:815078d64f9dfef5ea07954f95a5d98be736136c859fbbf0b0627316422cba95", "context/product/prd.md": "sha256:84587991284c4d7989a1a04dc8b609085a354b3efa6959aa198b1ed7b35af97c", "context/product/releases/mvp.md": "sha256:813e32b403525b8e22165cae7e6bff30bf5b8dc964ecc48e88a6fad227fb4072"}
plan_revision: 1
---

# Plan for onboarding that creates a saved weekly plan

## Overview

A new runner answers three onboarding questions (goal, workouts per week, available weekdays), reviews a one-week preview, corrects answers if needed, and saves a profile and plan on the device. After a relaunch, Today shows the saved plan's session for a scheduled day and, on an unscheduled day, a link to Week plus the next session instead of a recommendation (FR-001, FR-003, E-3).

Today the app has no onboarding and no persisted plan. `OnboardingProfile` validates answers (`Packages/RunReadyKit/Sources/Domain/Onboarding/OnboardingProfile.swift:10`), but nothing uses it. Today's planned session comes from `PlannedWorkoutSource.workout(for:)` (`Packages/RunReadyKit/Sources/Domain/Today/PlannedWorkoutSource.swift:5`), whose only implementation is a DEBUG-only fixed 30 min easy run (`Packages/RunReadyKit/Sources/Data/Dependencies/LivePlannedWorkoutSource.swift:16`). The Demo path goes Welcome to Today directly (`RunReady/RunReadyApp.swift:14`) and the Demo workout comes from the fixture (`Packages/RunReadyKit/Sources/DemoData/DemoRecoveryInputsRepository.swift:28`). There is no SwiftData, no Week screen, no tab navigation.

Design in one paragraph. A pure Domain `PlanSketcher` turns a validated `OnboardingProfile` and today's `LocalDay` into a `WeeklyPlan` (sessions plus a shortfall count). A `TrainingPlanRepository` protocol (Domain) saves and loads one `SavedTrainingPlan` (profile and sessions) atomically. Data implements it with a SwiftData `@ModelActor` and `*Record` types, DemoData with an in-memory actor, so Demo and live stores can never touch each other (AC-8). `PlannedWorkoutSource` becomes async and is backed by the saved plan; `ResolveTodaySession` decides whether today is scheduled, unscheduled (with the next session) or has no plan, and `LoadTodayRecommendation` uses the resolved session in place of whatever the inputs carried. An `OnboardingViewModel` owns the editing, preview, saving and failed states and keeps answers on a failed save. Views, `AppRouter` phases and Maestro flows are wired last. Q-1 and others: none were needed; the decisions below are derived from code and recorded as assumptions.

Requirements honored: FR-001, FR-003, E-3. NFR-1 (privacy): the profile and plan stay in a local SwiftData store, no network, fixtures synthetic (P4, P5, P7). NFR-2 (data completeness): the existing incomplete-data path in Today is untouched and an unscheduled day never shows a readiness decision, so missing data is never shown as poor recovery (P3, P8).

## Current State Analysis

- Domain value `OnboardingProfile` exists with typed errors (`Packages/RunReadyKit/Sources/Domain/Onboarding/OnboardingProfileError.swift:2`); it exposes `availability` in Calendar numbering (Sunday = 1) (`OnboardingProfile.swift:24`).
- `PlannedWorkout` (kind, minutes, `LocalDay`) and `WorkoutKind` (`.easy`, `.long`, ...) exist (`Packages/RunReadyKit/Sources/Domain/Plan/PlannedWorkout.swift:3`). `LocalDay` has `weekday(in:)` and `adding(days:in:)` (`Packages/RunReadyKit/Sources/Domain/LocalDay.swift:21`).
- `LoadTodayRecommendation` reads `inputs.plannedWorkout` (`Packages/RunReadyKit/Sources/Domain/Today/LoadTodayRecommendation.swift:27`). `AssembleRecoveryInputs` throws `.noTrainingPlan` when the source has no workout (`Packages/RunReadyKit/Sources/Domain/Health/AssembleRecoveryInputs.swift:19`). `PlannedWorkoutSource` is synchronous and is used by those two and by the Data keys (`Packages/RunReadyKit/Sources/Data/Dependencies/PlannedWorkoutSourceKey.swift:4`, `LiveRecoveryInputsRepository.swift:9`).
- `TodayViewModel` already has states `loading`, `incompleteData`, `ready`, `failed`, `healthAccessGuidance`, `noTrainingPlan` (`RunReady/Features/Today/TodayViewModel.swift:8`) and a DEBUG "test session" badge (`TodayViewModel.swift:51`).
- `AppRouter` holds only a phase enum, no tab or path (`RunReady/Navigation/AppRouter.swift:7`). `LaunchConfiguration` maps `-demoMode`/`-fixture` to a phase (`RunReady/Composition/LaunchConfiguration.swift:7`).
- Data has dependency keys only (`Packages/RunReadyKit/Sources/Data/Dependencies/`); no SwiftData code exists. `DemoDataTests` and `DataTests` targets exist (`Packages/RunReadyKit/Package.swift:23`). SwiftData is a system framework, so `Package.swift` and `project.yml` need no change.
- Existing tests that touch the source or the use case and must be adapted in P3: `Packages/RunReadyKit/Tests/DomainTests/LoadTodayRecommendationTests.swift`, `AssembleRecoveryInputsTests.swift`, `Packages/RunReadyKit/Tests/DemoDataTests/DemoFixtureTests.swift`, `RunReadyTests/TodayLiveFakes.swift`, `RunReadyTests/TodayLiveStatesTests.swift`.

## Desired End State

- First launch (live or Demo) shows the onboarding questions. Invalid answers stay in setup with a correction message. Valid answers reach a preview of the sketched week; the runner can go back, change answers, see the updated preview, and save.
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

## Phase 3: Resolve today's session from the saved plan

Skill: tdd

Make the planned-workout source async and let Today be scheduled, unscheduled or plan-less. Covers AC-6 at the Domain level. NFR-2: unscheduled days produce no decision and no data-completeness error.

### Changes Required

**File**: `Packages/RunReadyKit/Sources/Domain/Today/PlannedWorkoutSource.swift`
**Intent**: Make `workout(for:)` `async throws(DomainError)` and add `nextWorkout(after:)` (the earliest planned session strictly after the day, or `nil`) plus `hasPlan()`; the saved plan implements it in P4. A source with no saved plan answers `nil` / `false`.
**Contract**: `Sendable`. Ripple: `AssembleRecoveryInputs`, the Data keys and the tests listed in Current State Analysis.

**File**: `Packages/RunReadyKit/Sources/Domain/Today/ResolveTodaySession.swift`
**Intent**: Use case: for a day returns `TodaySession` = `.scheduled(PlannedWorkout)`, `.unscheduled(next: PlannedWorkout?)` or `.noPlan`. Takes `AppClock` and `PlannedWorkoutSource` through `init`.

**File**: `Packages/RunReadyKit/Sources/Domain/Today/TodaySession.swift`
**Intent**: The `Sendable, Equatable` enum above.

**File**: `Packages/RunReadyKit/Sources/Domain/Today/LoadTodayRecommendation.swift`
**Intent**: Take the resolved scheduled workout into account: the recommendation is computed for the saved session, replacing the `plannedWorkout` that the inputs carry (Demo inputs carry a fixture workout; live inputs now carry the saved one). Add the source to `init`.
**Contract**: Public result type `TodayRecommendation` unchanged.

**File**: `Packages/RunReadyKit/Sources/Domain/Health/AssembleRecoveryInputs.swift`
**Intent**: `await` the async source; behavior otherwise unchanged (still `.noTrainingPlan` when none).

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/LivePlannedWorkoutSource.swift`
**Intent**: Adapt to the async protocol only (behavior unchanged until P4 replaces it); the DEBUG placeholder stays reachable until P4.

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/PlannedWorkoutSourceKey.swift`
**Intent**: Adapt the private no-plan test value to the async protocol.

**File**: `Packages/RunReadyKit/Tests/DomainTests/ResolveTodaySessionTests.swift`
**Intent**: Scheduled day, unscheduled day with a later session, unscheduled day with none (`next == nil`), no plan; fake source in the file.

**File**: `Packages/RunReadyKit/Tests/DomainTests/LoadTodayRecommendationTests.swift`
**Intent**: Adapt to the new `init` and async source; add a case that the saved session, not the inputs' workout, drives the adjustment.

**File**: `Packages/RunReadyKit/Tests/DomainTests/AssembleRecoveryInputsTests.swift`
**Intent**: Adapt fakes to the async protocol.

**File**: `Packages/RunReadyKit/Tests/DemoDataTests/DemoFixtureTests.swift`
**Intent**: Adapt any use of the source or of `LoadTodayRecommendation` to the new signatures.

**File**: `RunReady/Features/Today/TodayViewModel.swift`
**Intent**: Only the construction of `LoadTodayRecommendation` with the injected source, so the app still compiles; the new states come in P8.

**File**: `RunReadyTests/TodayLiveFakes.swift`
**Intent**: Adapt the fake source to the async protocol.

**File**: `RunReadyTests/TodayLiveStatesTests.swift`
**Intent**: Adapt to the changed signatures.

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
**Intent**: `@ModelActor` repository implementing `TrainingPlanRepository`. `save` deletes the previous record and inserts the new one in one transaction and throws `PersistenceError.saveFailed` on any SwiftData error. Wrapped in `#if canImport(SwiftData)`.

**File**: `Packages/RunReadyKit/Sources/Data/Persistence/SavedPlanWorkoutSource.swift`
**Intent**: Implements the async `PlannedWorkoutSource` from a `TrainingPlanRepository` (workout for day, next workout after day, has plan).

**File**: `Packages/RunReadyKit/Sources/Data/Persistence/PlanStore.swift`
**Intent**: Builds the on-disk live `ModelContainer` (default store URL) and an in-memory container for tests, returning a typed `PersistenceError` on failure.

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
**Intent**: On a temporary on-disk store URL: save then load round-trips profile and sessions; a second container opened on the same URL (relaunch) loads the same plan (AC-5); a second save replaces the first; the saved-plan source returns the workout for a scheduled day, `nil` for others and the next session; an in-memory store is separate from the on-disk store.

**File**: `Packages/RunReadyKit/Tests/DataTests/DependencyKeysTests.swift`
**Intent**: Adapt for the removed placeholder source and the new key.

**File**: `RunReady/Composition/LiveDependencies.swift`
**Intent**: Drop `LivePlannedWorkoutSource.suppliesTestSession` (the Today test-session badge is removed in P8); pass `isTestSession: false` for now so the app compiles.

**File**: `RunReadyTests/TodayLiveStatesTests.swift`
**Intent**: Adapt any use of the removed placeholder.

#### Automated Verification

- Persistence tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter TrainingPlanRepositoryTests`.
- The whole package stays green via `xcrun swift test --package-path Packages/RunReadyKit`.
- The app target still builds and its tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.

## Phase 5: Demo store and composition

Skill: implement

Separate synthetic store for Demo Mode and the composition that selects the store per mode. Covers AC-8. NFR-1: demo data is synthetic and in memory only.

### Changes Required

**File**: `Packages/RunReadyKit/Sources/DemoData/DemoTrainingPlanRepository.swift`
**Intent**: In-memory actor implementing `TrainingPlanRepository`. It shares no storage with the live repository, so a demo save cannot change the live profile.

**File**: `Packages/RunReadyKit/Tests/DemoDataTests/DemoTrainingPlanRepositoryTests.swift`
**Intent**: Saving in the demo repository leaves a live-style repository (an in-memory `LiveTrainingPlanRepository`-independent fake, or a temp on-disk one via a test-only helper) unchanged; a fresh demo repository starts empty (AC-8).

**File**: `RunReady/Composition/DemoDependencies.swift`
**Intent**: `apply` also sets `trainingPlanRepository` to the demo repository and `plannedWorkoutSource` to a source backed by it. Keeps `todayViewModel(...)` helpers working.

**File**: `RunReady/Composition/LiveDependencies.swift`
**Intent**: Document that live uses the on-disk store through the live keys; add an `onboardingViewModel()` factory in P6 if needed.

**File**: `RunReadyTests/DemoCompositionTests.swift`
**Intent**: Demo composition resolves `DemoTrainingPlanRepository` and the demo-backed source, never the live ones (AC-8 at the app level).

#### Automated Verification

- Demo store tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter DemoTrainingPlanRepositoryTests`.
- The app composition tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/DemoCompositionTests`.

## Phase 6: Onboarding ViewModel

Skill: implement

State machine and display logic for the interview. Covers AC-1, AC-2, AC-7, AC-9. No framework code beyond Observation and Dependencies.

### Changes Required

**File**: `RunReady/Features/Onboarding/OnboardingViewModel.swift`
**Intent**: `@Observable final class` with an enum state (`editing`, `preview`, `saving`, `saveFailed`), the three answers (goal, runs per week, selected weekdays), validation through `OnboardingProfile` mapped to correction messages (`noAvailableDays`, `noWorkoutsPerWeek`, `moreWorkoutsThanAvailableDays`), a preview built by `PlanSketcher` from `@Dependency(\.appClock)`, `back()` to edit and re-preview, and `save()` through `SaveOnboardingPlan` with `@Dependency(\.trainingPlanRepository)`. On a save error the state is `saveFailed` and the answers are unchanged for retry. The preview shows the shortfall message when fewer slots remain than runs requested. Calls an `onSaved` closure on success; it never holds the router.
**Contract**: Display values are strings and small structs; weekday order follows `calendar.firstWeekday`.

**File**: `RunReadyTests/OnboardingViewModelTests.swift`
**Intent**: Swift Testing with a fixed `DemoClock`-style clock and a fake repository: valid answers reach a preview with exactly the requested session count on eligible days (AC-1); no weekdays and too many runs stay in editing with a message (AC-2); changing answers from the preview updates it and a save persists the corrected plan (AC-7); a failing repository yields `saveFailed` with the answers intact and a retry succeeds (AC-9); shortfall message.

#### Automated Verification

- ViewModel tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/OnboardingViewModelTests`.

## Phase 7: Onboarding screens and routing

Skill: implement

SwiftUI views, accessible identifiers, router phases and app wiring. Covers the Scope line "Route both Demo and live setup through the interview". NFR-1: Demo and live use separate stores through composition.

### Changes Required

**File**: `RunReady/Features/Onboarding/OnboardingView.swift`
**Intent**: Question screen for goal, runs per week and weekdays; no logic; a `#Preview` per state (editing, validation message, preview, saving, save failed) built on DemoData.

**File**: `RunReady/Features/Onboarding/PlanPreviewView.swift`
**Intent**: One-week preview with a Back control and a Save control (with its own ViewModel per AGENTS.md, a small `PlanPreviewViewModel` in the same folder that maps the preview to display rows).

**File**: `RunReady/Features/Onboarding/PlanPreviewViewModel.swift`
**Intent**: Maps `WeeklyPlan` to display rows and the shortfall note.

**File**: `RunReady/Composition/A11yID.swift`
**Intent**: Add `Onboarding` and `Week` namespaces (`onboarding.goal`, `onboarding.weekday.<n>`, `onboarding.runs`, `onboarding.continue`, `onboarding.error`, `onboarding.preview`, `onboarding.back`, `onboarding.save`, `onboarding.saveError`, `week.title`, `week.session`, `today.weekLink`, `today.nextSession`).

**File**: `RunReady/Navigation/AppRouter.swift`
**Intent**: Add `onboarding(Mode)` and `week` phases (Mode: demo fixture or live) and transitions: Welcome to onboarding, onboarding saved to Today, Today to Week. Keep it the only navigation state.

**File**: `RunReady/Composition/LaunchConfiguration.swift`
**Intent**: `-demoMode` keeps landing on Demo Today: it seeds a synthetic Demo plan (every day available, one run each day) so existing fixtures and flows still work; add `-route onboarding` as the entry to the interview in Demo for Maestro.

**File**: `RunReady/RunReadyApp.swift`
**Intent**: Switch on the new phases; the demo branch is a `withDependencies` override at the root; live goes HealthAccess then onboarding when no saved plan exists, otherwise Today.

**File**: `RunReady/Features/Welcome/WelcomeView.swift`
**Intent**: Callbacks unchanged in shape; "Try Demo" now enters onboarding in Demo mode (the router decides).

**File**: `RunReadyTests/WelcomeFlowTests.swift`
**Intent**: Adapt to the new transitions (Welcome to onboarding, onboarding saved to Today).

**File**: `RunReadyTests/AppRouterTests.swift`
**Intent**: Router transitions and launch configuration cases.

#### Automated Verification

- Router, Welcome and composition tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/WelcomeFlowTests`.
- The full app suite passes via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.

## Phase 8: Today reads the saved plan, and Week

Skill: implement

Today's scheduled and unscheduled states and the minimal Week list that the link points to. Covers AC-5 (Today shows the saved session) and AC-6. NFR-2: the incomplete-data path stays as is.

### Changes Required

**File**: `RunReady/Features/Today/TodayViewModel.swift`
**Intent**: Use `ResolveTodaySession` first. `.scheduled` continues into the existing recommendation flow (`LoadTodayRecommendation`). `.unscheduled(next:)` adds state `unscheduled(UnscheduledDisplay)` with a message, the next session text (or none) and a Week-link label, with no category, suggestion or rationale. `.noPlan` keeps the existing `noTrainingPlan` state. Handle `planLoadFailed` as `failed`. Remove the DEBUG test-session badge and `isTestSession` (the placeholder source is gone).
**Contract**: Today never asks the decider on an unscheduled day.

**File**: `RunReady/Features/Today/TodayView.swift`
**Intent**: Render the unscheduled state with a `NavigationLink`-style control that calls an `onShowWeek` closure; add the `#Preview` for it; remove the test-session badge.

**File**: `RunReady/Features/Week/WeekView.swift`
**Intent**: Minimal read-only Week screen listing the saved sessions by day, with a back-to-Today control.

**File**: `RunReady/Features/Week/WeekViewModel.swift`
**Intent**: Loads the saved plan via `@Dependency(\.trainingPlanRepository)`, maps sessions to display rows; states loading, empty, ready, failed.

**File**: `RunReady/RunReadyApp.swift`
**Intent**: Route the `week` phase and pass `onShowWeek` to Today.

**File**: `RunReadyTests/TodayViewModelTests.swift`
**Intent**: Unscheduled day with a later session shows the next session and omits the decision; unscheduled with none; scheduled shows the saved session (AC-5, AC-6).

**File**: `RunReadyTests/WeekViewModelTests.swift`
**Intent**: Ready, empty and failed states.

**File**: `RunReadyTests/TodayTestFakes.swift`
**Intent**: Shared fake source and repository helpers for the tests above.

**File**: `RunReadyTests/TodayLiveStatesTests.swift`
**Intent**: Remove the test-session expectations.

#### Automated Verification

- Today and Week tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/TodayViewModelTests`.
- The full app suite passes via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.

## Phase 9: Flows, format and lint

Skill: implement

Maestro flows for the new path, then format and lint across the project.

### Changes Required

**File**: `.maestro/flows/onboarding-demo.yaml`
**Intent**: Welcome, Try Demo, select goal and weekdays and runs, assert the preview, go back, change, save, assert Today and the planned session. Uses the `A11yID` identifiers.

**File**: `.maestro/flows/today-demo.yaml`
**Intent**: Adapt to the new Demo entry (`-demoMode` seeded plan) so it still asserts the Keep recommendation.

**File**: `.maestro/flows/launch.yaml`
**Intent**: Adapt only if the launch assertion changed.

**File**: `RunReady/Features/Onboarding/OnboardingView.swift`
**Intent**: Formatting and lint fixes only, together with the other files touched in P1 to P8 (`swift format -i`).

#### Automated Verification

- Format and lint pass via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The package suite passes via `xcrun swift test --package-path Packages/RunReadyKit`.

#### Manual Verification

- With the app installed on a booted simulator, `maestro test .maestro/flows` passes, including quitting and relaunching the app to confirm the saved plan's session shows on Today (evidence for AC-5).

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
| AC-5 | P4 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter TrainingPlanRepositoryTests` | Saved profile and plan survive a new container on the same store and the saved-plan source returns the scheduled session; P8 and P9 add the Today and relaunch evidence |
| AC-6 | P8 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/TodayViewModelTests` | Unscheduled day shows the Week link and the next session, with no decision |
| AC-7 | P6 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/OnboardingViewModelTests` | Going back, changing answers and saving persists the corrected plan |
| AC-8 | P5 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter DemoTrainingPlanRepositoryTests` | A demo save leaves the live store unchanged |
| AC-9 | P6 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test -only-testing:RunReadyTests/OnboardingViewModelTests` | A failing repository leaves the answers visible and a retry can succeed |

## Testing Strategy

- Domain logic is test-first with Swift Testing and a fixed calendar and dates (no `Date()` in the package, SwiftLint enforces it): `PlanSketcherTests`, `SaveOnboardingPlanTests`, `ResolveTodaySessionTests`.
- Data tests use temporary on-disk SwiftData stores (not the default app store) and never touch HealthKit or the network.
- ViewModel tests run in `RunReadyTests` with fakes and `DemoClock`; there are no snapshot tests.
- Maestro runs the iOS flows in Demo Mode; the Watch smoke test is untouched.

## Technical Assumptions

- Week is not a tab and has no screen yet. Assumption: a minimal read-only Week screen is part of this change because AC-6 requires a link to it; RUN-11 owns editing. Risk: the later Week design may replace it.
- The week of the sketch is the calendar week from `calendar.firstWeekday`; after that week ends the saved plan yields no scheduled session and Today shows the unscheduled state without a next session. Multi-week behavior is out of scope. Risk: a runner reopening the app a week later sees no sessions until RUN-11.
- "As evenly as possible" is implemented as greedy maximum distance to the nearest chosen day with earlier-day tie-breaks (consistent with AC-3). Risk: for 3 or more runs another reading may differ; tests pin the chosen behavior.
- `PlannedWorkoutSource` is made async (it reads SwiftData) instead of caching a snapshot. Risk: touches RUN-9's assembler and tests; the public `TodayRecommendation` result is unchanged.
- `-demoMode` keeps landing directly on Demo Today with a seeded synthetic plan so existing fixtures and flows remain valid; the interview is reached through Welcome or `-route onboarding`.
- The DEBUG placeholder source and its Today badge are removed, as the Scope says to use the saved session instead.
- Plan does not need `-resetState`; Maestro uses `clearState: true`.

## Rollout and Rollback

Not applicable beyond a normal merge: there is no TestFlight build, backend or shipped schema yet. Rollback is reverting the change; the store is local and holds only this plan. Schema migration begins once TestFlight builds exist.

## References

- Frozen requirements: `handoff/requirements.md`
- `context/product/releases/mvp.md` (E-3), `context/product/nfr.md` (NFR-1, NFR-2)
- `context/tech/architecture.md`, `AGENTS.md`
- `Packages/RunReadyKit/Sources/Domain/Onboarding/OnboardingProfile.swift`
- `Packages/RunReadyKit/Sources/Domain/Today/LoadTodayRecommendation.swift`
- `RunReady/Features/Today/TodayViewModel.swift`

## Progress

### Phase 1: Sketch the weekly plan

#### Automated

- [ ] 1.1 Sketch and template tests pass
- [ ] 1.2 Whole package stays green

### Phase 2: Save the plan behind a repository

#### Automated

- [ ] 2.1 Use-case tests pass
- [ ] 2.2 Whole package stays green

### Phase 3: Resolve today's session from the saved plan

#### Automated

- [ ] 3.1 Resolution tests pass
- [ ] 3.2 Whole package stays green
- [ ] 3.3 App target and tests still pass

### Phase 4: Persist the plan with SwiftData

#### Automated

- [ ] 4.1 Persistence tests pass
- [ ] 4.2 Whole package stays green
- [ ] 4.3 App target still builds and tests pass

### Phase 5: Demo store and composition

#### Automated

- [ ] 5.1 Demo store tests pass
- [ ] 5.2 Composition tests pass

### Phase 6: Onboarding ViewModel

#### Automated

- [ ] 6.1 ViewModel tests pass

### Phase 7: Onboarding screens and routing

#### Automated

- [ ] 7.1 Router and Welcome tests pass
- [ ] 7.2 Full app suite passes

### Phase 8: Today reads the saved plan, and Week

#### Automated

- [ ] 8.1 Today and Week tests pass
- [ ] 8.2 Full app suite passes

### Phase 9: Flows, format and lint

#### Automated

- [ ] 9.1 Format and lint pass
- [ ] 9.2 Package suite passes

#### Manual

- [ ] 9.3 Maestro flows pass with relaunch (AC-5)
