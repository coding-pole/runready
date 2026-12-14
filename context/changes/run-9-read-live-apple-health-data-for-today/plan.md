---
requirements_sha256: "sha256:0b32b6cf3c10be90f306687abed4a6859d950694832e3c450d217d53f5fa19f6"
base_sha: "86c26f297c39b5e21843e669a21ab33a6bf4705e"
research_sha256: null
ticket: "linear:RUN-9"
docs: {"context/product/nfr.md": "sha256:815078d64f9dfef5ea07954f95a5d98be736136c859fbbf0b0627316422cba95", "context/product/prd.md": "sha256:84587991284c4d7989a1a04dc8b609085a354b3efa6959aa198b1ed7b35af97c", "context/product/releases/mvp.md": "sha256:813e32b403525b8e22165cae7e6bff30bf5b8dc964ecc48e88a6fad227fb4072"}
plan_revision: 2
---

# Plan for reading live Apple Health data for Today

## Overview

Today currently gets its inputs from `UnavailableRecoveryInputsRepository`, which always throws `.inputsUnavailable` (`Packages/RunReadyKit/Sources/Data/Dependencies/UnavailableRecoveryInputsRepository.swift:5`); only Demo Mode shows a recommendation (`RunReady/RunReadyApp.swift:15`). After this change a runner with Health access sees a recommendation computed from their own HRV, resting heart rate, sleep and running workouts (FR-005, FR-008), or a completeness message (NFR-2).

## Current State Analysis

Today only works in Demo Mode. `LoadTodayRecommendation` is already wired to a `RecoveryInputsRepository`; the live value always fails. No HealthKit code, entitlement or usage string exists (`project.yml`).

## Desired End State

A runner with Health access sees a live recommendation or a specific completeness, guidance or failure state on Today; Demo Mode is unchanged.

## Implementation Approach

Design, following the existing layering (`LoadTodayRecommendation` already takes a `RecoveryInputsRepository`, `Domain/Today/LoadTodayRecommendation.swift:3`):

- Domain gets two small protocols, `HealthAccessRepository` (request read access) and `HealthDataRepository` (raw reads of HRV, resting HR, sleep intervals, workouts for a day range), a `HealthDataError` enum thrown with typed throws, and pure assembly logic. `RecoveryHistoryAssembler` turns raw reads into the existing `RecoveryHistory` (sleep attributed to the wake local day with overlapping asleep intervals merged and awake excluded, running workouts de-duplicated by time overlap (two runs overlapping by more than half of the shorter count once, keeping the longer; the Health workout ID is a secondary guard), minutes summed per local day, 28 prior days plus today). `AssembleRecoveryInputs` combines it with a temporary test-session `PlannedWorkout`. The existing `CompletenessCheck`/`PersonalBaseline` rules are reused unchanged (14-day minimum, `PersonalBaseline.swift:17`).
- Data gets `LiveHealthDataRepository` (HealthKit, iOS only, read-only, four types, no write) and `LiveRecoveryInputsRepository`, registered as the `liveValue` of the existing dependency key.
- Presentation: a Health access screen with its own ViewModel (explains the four read-only types before the system prompt), router phases for the live flow, and Today changes: read failure maps to the existing `failed` state with retry, an empty read shows incomplete data plus Health access guidance (never "denied", because HealthKit hides read denial), a test-session label, and a "no training plan yet" state, a refresh on foreground and on local-day rollover.

Decisions taken without asking (see Technical Assumptions): the planned workout comes from an optional `PlannedWorkoutSource` in Domain/Today; DEBUG builds supply a fixed, labeled 30 min easy test session and non-DEBUG builds supply none, so Today shows a "no training plan yet" state with no category or suggestion; the 28-day window plus today is read in one call and re-read on every refresh; no `Logging` protocol exists yet, so no logging is added.

## Testing Strategy

Domain logic is test-first (P1, P2) with synthetic readings and a fixed clock. The HealthKit adapter is tested through a fake store (P3). ViewModels are tested with fakes (P4). No test touches real HealthKit; AC-12 is the only device check.

## Scope

```yaml
allowed:
  - "Packages/RunReadyKit/Sources/Domain/Health/**"
  - "Packages/RunReadyKit/Sources/Domain/Today/**"
  - "Packages/RunReadyKit/Sources/Domain/DomainError.swift"
  - "Packages/RunReadyKit/Sources/Data/Health/**"
  - "Packages/RunReadyKit/Sources/Data/Dependencies/**"
  - "Packages/RunReadyKit/Sources/DemoData/**"
  - "Packages/RunReadyKit/Tests/**"
  - "RunReady/Features/**"
  - "RunReady/Navigation/**"
  - "RunReady/Composition/**"
  - "RunReady/RunReadyApp.swift"
  - "RunReady/RunReady.entitlements"
  - "RunReadyTests/**"
  - "project.yml"
requires_approval: []
prohibited:
  - "Packages/RunReadyKit/Sources/Domain/Readiness/**"
  - "Packages/RunReadyKit/Sources/Domain/Recommendation/**"
  - "RunReadyWatch/**"
  - "Config/**"
```

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P4 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | Access ViewModel exposes the four read-only types before any authorization call |
| AC-2 | P2 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Fake health reads with 28 days of history yield a recommendation with a cited factor |
| AC-3 | P4 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | Unavailable or empty reads show Health access guidance that does not say access was denied |
| AC-4 | P4 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | A read failure shows the failure state with retry, and a later success replaces it |
| AC-5 | P2 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Missing today data or baseline gives incompleteData with no category or suggestion |
| AC-6 | P2 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Empty history gives incompleteData and no workout or values from a sample |
| AC-7 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Midnight-spanning, overlapping and awake sleep intervals are attributed and merged correctly |
| AC-8 | P3 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DataTests\.'` | The authorization request has an empty share set and exactly the four read types |
| AC-9 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | Two runs with different IDs over the same 30 minutes contribute 30 minutes |
| AC-10 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | 13 prior days keep the baseline warning, 14 clear it |
| AC-11 | P4 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | Reloading after the clock passes midnight uses the new day's inputs |
| AC-12 | P4 | manual: on a signed iPhone Debug build with real Health history, open Today and confirm a cited decision | A cited keep, reduce or rest decision from real data |

## Phase 1: Assemble recovery history from raw Health reads

Skill: tdd

Pure Domain logic that turns raw reads into `RecoveryHistory`. Honors NFR-2 by producing no sample values.

#### Changes Required

**File**: `Packages/RunReadyKit/Sources/Domain/Health/HealthReadings.swift`, `HealthWorkout.swift`, `SleepInterval.swift`
**Intent**: Sendable value types for raw reads: HRV and resting HR samples (date, value), sleep intervals (start, end, asleep or awake), and running workouts (Health workout ID, start, duration).
**Contract**: Domain imports Foundation only; no HealthKit types leak.

**File**: `Packages/RunReadyKit/Sources/Domain/Health/RecoveryHistoryAssembler.swift`
**Intent**: Pure function building `RecoveryHistory` using the `AppClock` calendar. Sleep goes to the wake local day, overlapping asleep time is merged and counted once, awake is dropped. Running workouts are de-duplicated by time overlap: two runs whose intervals overlap by more than half of the shorter one count once, keeping the longer; equal workout IDs also count once as a secondary guard. Remaining minutes are summed per start local day as `trainingLoad`. HRV and resting HR keep the existing `DailySeries` rule (last sample per day by `recordedAt`); no rule changes. The window is the previous 28 local days plus today.
**Contract**: `static func assemble(_ readings: HealthReadings, today: LocalDay, calendar: Calendar) -> RecoveryHistory`.

**File**: `Packages/RunReadyKit/Tests/DomainTests/RecoveryHistoryAssemblerTests.swift`
**Intent**: Written first. Cases for midnight-spanning and overlapping sleep, two different workout IDs over the same 30 minutes contributing 30 minutes (AC-9), a shared ID guard, and 13 versus 14 distinct prior days through `CompletenessCheck.check`.
**Contract**: Swift Testing, fixed `TestClock`.

#### Automated Verification

- Domain tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.

## Phase 2: Domain repositories and input assembly

Skill: tdd

#### Changes Required

**File**: `Packages/RunReadyKit/Sources/Domain/Health/HealthDataRepository.swift`, `HealthAccessRepository.swift`, `HealthDataError.swift`
**Intent**: Protocols and the boundary error enum (`readFailed`, `unavailable`). `HealthDataRepository.readings(from:through:)` is `throws(HealthDataError)`. `HealthAccessRepository.requestReadAccess()` is also typed.
**Contract**: Sendable protocols, no HealthKit.

**File**: `Packages/RunReadyKit/Sources/Domain/Today/PlannedWorkoutSource.swift`, `Packages/RunReadyKit/Sources/Domain/Health/AssembleRecoveryInputs.swift`, `Packages/RunReadyKit/Sources/Domain/DomainError.swift`
**Intent**: `PlannedWorkoutSource` is an optional source (`workout(for:) -> PlannedWorkout?`). The use case takes `AppClock`, `HealthDataRepository` and the source through `init`. With no planned workout it throws `DomainError.noTrainingPlan` before any read (`RecommendationInputs.plannedWorkout` stays non-optional and `Domain/Recommendation/**` is untouched). Otherwise it reads, assembles and returns `RecommendationInputs` with empty ratings. `HealthDataError.readFailed` maps to `DomainError.healthReadFailed`; `HealthDataError.unavailable`, or a read where all four classes are empty, maps to `DomainError.healthUnavailable`; a partly filled read goes through the existing completeness rules.
**Contract**: `callAsFunction(for day: LocalDay) async throws(DomainError) -> RecommendationInputs`.

**File**: `Packages/RunReadyKit/Tests/DomainTests/AssembleRecoveryInputsTests.swift`
**Intent**: Written first. Through `LoadTodayRecommendation` with a fake `HealthDataRepository`: sufficient history yields a cited factor (AC-2), missing today or baseline gives `incompleteData` (AC-5), empty history throws `healthUnavailable` and shows no sample data (AC-6), read failure throws `healthReadFailed`, and a nil planned workout throws `noTrainingPlan`.
**Contract**: Fake repositories live in the test target.

#### Automated Verification

- Domain tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.

## Phase 3: Live HealthKit adapter and HealthKit capability

Skill: implement

#### Changes Required

**File**: `Packages/RunReadyKit/Sources/Data/Health/LiveHealthDataRepository.swift`, `LiveHealthAccessRepository.swift`
**Intent**: Actors wrapping `HKHealthStore` behind a small internal store protocol so tests use a fake. Reads HRV (SDNN), resting heart rate, sleep analysis and running workouts, maps HealthKit samples to Domain readings, maps failures to `HealthDataError`. Authorization requests an empty share set and exactly the four read types, exposed as a constant. Wrapped in `#if canImport(HealthKit)`, which also keeps the macOS package test run compiling. The four read types are kept in an adapter-independent Domain constant (`HealthReadType`, in `Domain/Health/HealthReadType.swift`) that the adapter maps to HealthKit types and the AC-8 tests compare against.
**Contract**: No HealthKit write API anywhere. Health values are never logged.

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/RecoveryInputsRepositoryKey.swift`, `Packages/RunReadyKit/Sources/Data/Dependencies/HealthAccessRepositoryKey.swift`, `Packages/RunReadyKit/Sources/Data/Dependencies/LiveRecoveryInputsRepository.swift`
**Intent**: `liveValue` becomes `LiveRecoveryInputsRepository` (health reads through `AssembleRecoveryInputs`); add the access dependency key; delete `UnavailableRecoveryInputsRepository` use from `liveValue` and keep `testValue`/`previewValue` behavior.
**Contract**: Domain stays free of `Dependencies`.

**File**: `Packages/RunReadyKit/Tests/DataTests/HealthAuthorizationTests.swift`
**Intent**: With the fake store, assert share set is empty and the read set is exactly the four types (AC-8); assert mapping of failures.
**Contract**: Swift Testing.

**File**: `project.yml`, `RunReady/RunReady.entitlements`
**Intent**: Define the HealthKit entitlement through `project.yml` (`entitlements:` properties, so XcodeGen generates the file; no hand-written entitlements file outside it) and add the `NSHealthShareUsageDescription` naming the four read-only types. No `NSHealthUpdateUsageDescription`. Regenerate with `xcodegen generate`; never hand-edit the `.pbxproj`.
**Contract**: Description string matches what the access screen says.

#### Automated Verification

- Data tests pass via `xcrun swift test --package-path Packages/RunReadyKit --filter '^DataTests\.'`.
- Full package tests pass via `xcrun swift test --package-path Packages/RunReadyKit`.
- Project regenerates via `xcodegen generate`.
- iOS app builds via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData build`.

## Phase 4: Today live states, access screen and live composition

Skill: implement

#### Changes Required

**File**: `RunReady/Features/HealthAccess/HealthAccessView.swift`, `HealthAccessViewModel.swift`
**Intent**: Pre-prompt screen listing HRV, resting heart rate, sleep and workouts as read-only inputs; a button calls the access dependency, then routes to Today. `#Preview` per state, `A11yID` identifiers.
**Contract**: ViewModel exposes the four labels without any authorization call before the button (AC-1).

**File**: `RunReady/Features/Today/TodayViewModel.swift`, `TodayView.swift`
**Intent**: Map `healthReadFailed` to `failed` with retry (AC-4). Map `healthUnavailable` to a Health access guidance state worded as "check Health access", not "denied" and not `failed` (AC-3). Map `noTrainingPlan` to a "no training plan yet" state with no category or suggestion (with a preview). Show a "Test session" label for the DEBUG workout and drop the "synthetic data" disclaimer for live mode. Add `refresh()` that reloads when foregrounded or when the clock day differs from the loaded day (AC-11); the view calls it on `scenePhase` active and `NSCalendarDayChanged`.
**Contract**: The ViewModel receives `isDemo` and the test-session flag through `init`; `AppClock` provides the day.

**File**: `RunReady/Navigation/AppRouter.swift`, `RunReady/RunReadyApp.swift`, `RunReady/Composition/A11yID.swift`, `RunReady/Composition/LaunchConfiguration.swift`, `Packages/RunReadyKit/Sources/DemoData/**`, `Packages/RunReadyKit/Sources/Data/Dependencies/PlannedWorkoutSourceKey.swift`
**Intent**: A `PlannedWorkoutSource` dependency key whose live value is the labeled fixed 30 min easy session under `#if DEBUG` and `nil` otherwise. Add `healthAccess` and `live` phases next to `demo`; the Welcome screen gains a "Use my Health data" path; live Today uses the dependency live values. DemoData adds fixtures and fakes the tests need.
**Contract**: Demo Mode is unchanged and never touches HealthKit.

**File**: `RunReadyTests/HealthAccessViewModelTests.swift`, `RunReadyTests/TodayLiveStatesTests.swift`
**Intent**: Cover AC-1, AC-3, AC-4, AC-11 and the no-plan state with fake repositories and `ManualClock`-style clocks.
**Contract**: Swift Testing.

#### Automated Verification

- Project regenerates via `xcodegen generate` before the tests.
- iOS app and ViewModel tests pass via `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- Lint passes via `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

#### Manual Verification

- AC-12: on a signed iPhone Debug build with sufficient real Health history, the morning check on Today shows a cited keep, reduce or rest decision.

## Technical Assumptions

- Planned workout: DEBUG supplies a fixed easy 30 min test session, labeled in the UI; non-DEBUG supplies none and Today shows "no training plan yet" (F2). AC-12 is checked on a signed Debug build.
- HealthKit does not reveal read denial, so unavailable or fully empty reads show Health access guidance, never "denied" and never `failed` (AC-3, F5).
- Ties: HRV and resting HR keep the existing `DailySeries` last-sample-by-`recordedAt` rule (F5).
- Sleep stages: asleep (core, deep, REM, unspecified) count; in bed and awake do not.
- NFR-1: no network, analytics or logging of Health values is added. NFR-2: every missing input goes through the existing `CompletenessCheck`; the failure and empty states never render a sample recommendation.

## Rollout and Rollback

Not applicable beyond a normal revert: no persistence or schema change, and the HealthKit entitlement and usage string revert with `project.yml`. Demo Mode is unaffected and remains the fallback.

## What We're NOT Doing

- No onboarding or persistence of a user profile or weekly training plan.
- No persistent prompt tracking, background delivery or rating UI. These are later tickets.
- No Watch app reads, WatchConnectivity, Strava or other external data sources.
- No change to the accepted data completeness thresholds or recommendation rules.

## References

- Frozen requirements: `handoff/requirements.md`
- [Release E-2](../../product/releases/mvp.md)
- [NFR-1 and NFR-2](../../product/nfr.md)
- [Architecture](../../tech/architecture.md)

## Progress

### Phase 1: Assemble recovery history from raw Health reads

#### Automated

- [x] 1.1 Domain tests pass for the history assembler — b660699

### Phase 2: Domain repositories and input assembly

#### Automated

- [x] 2.1 Domain tests pass for input assembly and completeness — 8483855

### Phase 3: Live HealthKit adapter and HealthKit capability

#### Automated

- [x] 3.1 Data tests pass for the HealthKit authorization set — b6b9bc0
- [x] 3.2 Full package tests pass — b6b9bc0
- [x] 3.3 Project regenerates — b6b9bc0
- [x] 3.4 iOS app builds — b6b9bc0

### Phase 4: Today live states, access screen and live composition

#### Automated

- [x] 4.1 iOS app and ViewModel tests pass — a305fbe
- [x] 4.2 Lint and format pass — a305fbe
- [x] 4.4 Project regenerates — a305fbe

#### Manual

- [ ] 4.3 Confirm AC-12 on a signed iPhone
