---
requirements_sha256: "sha256:b0402269f6fa2eb8eb9c838b5523072f0eea799cc7a37d23458ed5d8433863f4"
base_sha: "9d103949ede53f5f39cc15ef4ca36d2c7798ba73"
research_sha256: null
ticket: "linear:RUN-12"
docs: {"context/product/nfr.md": "sha256:815078d64f9dfef5ea07954f95a5d98be736136c859fbbf0b0627316422cba95", "context/product/prd.md": "sha256:84587991284c4d7989a1a04dc8b609085a354b3efa6959aa198b1ed7b35af97c", "context/product/releases/mvp.md": "sha256:813e32b403525b8e22165cae7e6bff30bf5b8dc964ecc48e88a6fad227fb4072"}
plan_revision: 2
---

# Plan for iPhone post-run feedback and rating attribution

## Overview

After a new run lands in Apple Health, Today asks once how it felt (five choices, Flying 5 to Wrecked 1). The rating is saved on the device with the Health workout ID and the local completion day, and the next recommendation uses it through the rule that already exists in `ReadinessEvaluator`. A completed scheduled run replaces the pre-run decision on Today, and Week marks it done. Release capabilities FR-010, FR-012 (E-4). Design frames S-16, S-17, S-27, S-36, S-37, S-38, S-39.

Four steps:

- **P1 (tdd)** Domain: the workout ledger, run ingestion with backfill and the training-load overlap rule, rating save, the pending-card read, ratings in the recommendation inputs, the completed session and week progress.
- **P2 (implement)** Data and DemoData: SwiftData records in the existing store, the live ledger, the Health workout read, background delivery, dependency keys, the entitlement, and the Demo session with synthetic completion and date advance.
- **P3 (implement)** View models and wiring: ingestion inside Today's existing load, the rating card view model on every loaded state, the completed state with a minimal rendering so the app builds, the wellbeing chip, Week completion, Demo composition and the background observer at launch.
- **P4 (implement)** Views, previews, Demo controls and Maestro, with every new state launched and compared with its frame in light, dark and the largest text size.

## Current State Analysis

- The rating rule already exists and is tested: `ReadinessEvaluator.swift:66-111` takes the lowest score on the latest rated day within today and yesterday, and a score of 2 or less moves the suggestion one step toward rest and lowers the category (`WellbeingAvailabilityTests.swift`). Nothing feeds it: `AssembleRecoveryInputs.swift:38` and `DemoRecoveryHistory.swift:32` pass `wellbeingRatings: []`.
- The wellbeing factor holds only `deviation = 3 - score` (`ReadinessEvaluator.swift:106-110`). Its chip says "Wellbeing" (`TodayViewModel+Display.swift:211-225`), so the lower of two ratings is not visible (AC-9).
- Health workouts carry a stable ID (`HealthKitTypes.swift:40-44`, `HKWorkout.uuid`) and feed training load from a live 28-day read (`RecoveryHistoryAssembler.swift:54-79`). Load needs no stored copy, so backfill only has to record historical IDs as not ratable (AC-2).
- RUN-10 ships one SwiftData store, `Application Support/RunReady.store`, with `Schema([TrainingPlanRecord])` and no `VersionedSchema` (`PlanStore.swift:18-20`). Its JSON payload has its own version (`TrainingPlanRecord.swift:17-18`).
- Today loads from `.task` once and again only after `.background` then `.active`, with a load generation guard (`TodayViewModel.swift:79-115`, `TodayView.swift:23-26`). This is the launch-and-foreground entry for ingestion.
- No background delivery, observer or entitlement exists (`project.yml:38-41` has only `com.apple.developer.healthkit`).
- Demo Mode runs on a fixed clock (`DemoClock.swift:5`) with fixture inputs that plan a workout for every day (`DemoFixtureWorkoutSource.swift:12-14`).
- Size limits: `RunReadyTests/TodayViewModelTests.swift` is at the 400-line lint limit; `TodayViewModel` is 126 lines.

## Desired End State

- A run that ends after the first ingestion and on today or yesterday creates exactly one pending card, keyed to its Health workout ID, however many times it is ingested and from whichever path (launch, foreground, background delivery). Overlapping recordings of one run (the training-load rule: more than half of the shorter one) make one ledger entry and one card, also when the second recording arrives in a later ingestion or after the first was rated.
- Runs found at the first ingestion, or older than yesterday, are recorded as not ratable and still count in training load.
- Choosing a score saves it with the workout ID and local completion day. A failed save keeps the run pending and shows S-38. "Later" hides the card until the next load. A rated run is never prompted again, including after a relaunch.
- Today on a scheduled day with a completed run shows "Run done." (S-16 pending, S-37 after Later, S-17 rated). The pending card shows in every Today state that has loaded, including unscheduled and no-plan days, as soon as the run is ingested; a run from yesterday or an unscheduled day shows the compact card under that state's own content (S-36). A run completed today but before the first ingestion shows as completed with no card (accepted by the ticket). The wellbeing chip names the rating used ("Yesterday felt heavy", S-27). Any ledger or ingestion failure gives no card and no rating factor, never an error or a lower readiness (NFR-2).
- Week marks a planned session done when a run was completed that day.
- Demo Mode can finish a synthetic run and advance one day, so the whole loop can be shown without HealthKit. The `runDone` family of fixtures carries a synthetic three-session plan week and a next session, so S-17 and S-37 are reachable with "That’s 2 of 3 this week." and "Next up is your long run on Saturday."

## What We're NOT Doing

- Rating on Apple Watch or cross-device rating synchronization (FR-011. Later release).
- Proactive notifications for pending ratings.
- Ratings for workouts imported before this feature's new-workout detection window.
- Editing the week or preserving completed sessions while editing (RUN-11). This change only provides the completed-runs source RUN-11 will read.
- Physical-device verification of background delivery and the TestFlight build (RUN-16).
- A `Logging` boundary (none exists yet); ingestion failures are absorbed without logging.
- `RationaleTemplate` copy changes; the frames' rationale sentences are examples (design README).
- Restyling Week to S-18 beyond the done mark and the done count (RUN-11 owns Week).

## Implementation Approach

**Ingestion (D1).** One Domain use case, `IngestCompletedRuns`, is the only path from Health to the ledger. Today's `load()` calls it first, so launch and foreground both ingest (AC-7) inside the existing generation guard and with no new load trigger. The background observer calls the same use case. The ledger inserts by workout ID inside one actor call and a unique key, so concurrent background and foreground ingestion leave one record (AC-1, AC-12). Ingestion runs before the recommendation by decision (a slow Health read delays Today; accepted), and every failure in it is absorbed.

**Eligibility (D2).** The first ingestion stores `detectionStart = clock.now` and records every running workout in the 28-day load window as not ratable (backfill). Later ingestions read from seven local days before today through now. A new ID is ratable only when its end is after `detectionStart` and its local completion day (`LocalDay` of the end date, fixed at ingestion) is today or yesterday. Pending prompts are shown only for completion days of today or yesterday. Overlap (F3): before inserting, `IngestCompletedRuns` reads the ledger entries of the window and drops a new workout that overlaps more than half of the shorter one with a ledger entry (rated, pending or backfilled) or with an earlier workout of the same batch, using one shared Domain function `RunOverlap` that `RecoveryHistoryAssembler` also uses (behavior unchanged). Within a batch the order is the assembler's: start, longer first, ID. The first recording to reach the ledger wins.

**Ratings into the decision (D3).** A new Domain use case, `AttachRecentRatings`, reads ratings since yesterday and returns the inputs with them as `WellbeingRating`s. The live and Demo inputs repositories call it after assembling; `AssembleRecoveryInputs` and the evaluator rule are unchanged. A ratings read failure gives no ratings rather than an error: a missing rating is missing data, never poor recovery (NFR-2). The same holds for the pending-card read (`FindPendingRating`) and `IngestCompletedRuns` in Today: any failure gives no card and no factor, never `.failed`. The wellbeing `ReadinessFactor` carries the `WellbeingRating` it used, so the chip can name it.

**Completed session (D4).** A new use case, `FindCompletedRun`, returns the run completed today, if any. When `ResolveTodaySession` (unchanged) says `.scheduled` and a run is found (any ledger entry that ended today, rated or not, ratable or not), Today shows the completed state and skips the recommendation. On an unscheduled or no-plan day Today keeps its own content. The pending card (`FindPendingRating`: the newest ratable, unrated run since yesterday) is attached to every state except `.loading`. `CompletedRunSource` (completed runs between two days) is the seam RUN-11 reads for completed days.

**Every step compiles (D8).** Each step lists every file it must change to build, including each exhaustive switch over a changed enum. P1 is additive (new types, use cases, one defaulted field) except the new `DomainError` cases: the one switch over `DomainError` is `TodayViewModel+Display.swift:78`, extended in P1, and P1 also runs the app tests. P2 adds `DemoFixture` cases: the switches at `DemoRecoveryInputsRepository.swift:16` and `DemoRecoveryHistory.swift:53` change in P2; `DemoCompositionTests.swift:42` is a wildcard switch and compiles. P3 adds `TodayViewModel.State.completed`: the switches over `state` are `TodayViewModel.swift:45` (`usesQuietStyle`), `TodayViewModel+Display.swift:64` (`backdrop`), `RecommendationTodayContent.swift:28`, `QuietTodayContent.swift:27` and `DemoCompositionTests.swift:42`; all five change in P3 (a minimal arm in the two views that P4 replaces with `CompletedTodayContent`).

**Persistence (D5). New `@Model` types join the existing store's schema. No `VersionedSchema` yet: AGENTS.md requires one once TestFlight builds exist, and none do (RUN-16 makes the first). Adding entities is a lightweight change SwiftData migrates automatically. A Data test opens a store written with RUN-10's schema alone and reads its plan back.

**Demo (D6).** `DemoSession` in DemoData owns a mutable clock, a synthetic Health workout list and an in-memory ledger. "Finish a run" adds a workout ending at the advanced clock; "Next day" moves the clock one day. These exist only in DemoData and `DemoDependencies`; the live composition never references them (RUN-16).

**Presentation (D7).** The rating card is a reusable subview with its own `RatingCardViewModel`, created by `TodayViewModel` on each load with `withDependencies(from:)`. Dismissal lives in that child, so it resets on the next load (AC-4). It has a compact variant (under a decision) and a full one (the completed state). A successful save calls back into `TodayViewModel.load()`, so a rating of yesterday's run updates today's decision.

## Technical Assumptions

- SwiftData automatically migrates an unversioned store when an entity is added; the P2 store test proves this on the pinned SDK. If it fails, P2 introduces `RunReadySchemaV1`/`V2` with a lightweight stage inside the same files.
- Two repository actors open their own `ModelContainer` on the same store file, as `LiveTrainingPlanRepository` does today. They write different entities. `LedgerStateRecord` has a fixed unique key and each ledger transaction fetches fresh, so two ledger instances on one file still leave one detection start. The P2 tests cover both on one URL.
- Completion day is the local day, in the calendar and time zone in force when the run was ingested, of the workout's end date; it is stored and never recomputed (a later time zone change can leave it one day off; accepted). Training load keeps using the start date (`RecoveryHistoryAssembler.swift:75`).
- Background delivery uses `HKObserverQuery` on the workout type with `enableBackgroundDelivery(for:frequency: .immediate)` and the `com.apple.developer.healthkit.background-delivery` entitlement. The simulator cannot deliver it, so P2 tests the observer's Domain contract with a fake and RUN-16 verifies the live observer on a device.
- Chip wording for the wellbeing factor: "<Today|Yesterday> felt <label in lower case>" (S-27 "Yesterday felt heavy"); the S-17 rated chip: "Felt <label in lower case>". Rating labels and their accessibility labels come from the design README ("Flying, 5 of 5").
- "This week" is the plan week shown in the Week tab: the calendar week (from the clock calendar's first weekday) containing the saved plan's first session, as `WeekViewModel.swift:81-83` computes it; `WeekProgress` takes that logic and Week uses it. Progress ("That’s 2 of 3 this week.") and "Next up is …" appear only when a saved plan and a next session exist. `DemoFixtureWorkoutSource` stays as it is (`DemoTrainingPlanRepositoryTests` asserts no next session for every fixture); the four new Demo fixtures instead seed `DemoTrainingPlanRepository` with a three-session week (Monday, today Tuesday, Saturday long run) and one earlier ledger run, so the plan-backed source gives 2 of 3 and the Saturday long run.
- New dependency keys use benign `testValue`s (an empty ledger and no Health workouts), as `PlannedWorkoutSourceKey` does, so existing view-model tests that never set them keep passing unchanged.

## Rollout and Rollback

Ships with the first TestFlight build (RUN-16); no build exists yet. The change only adds tables to the store; the plan record and its payload are untouched. Pause signal: a duplicate, missing or repeated rating card on a device during RUN-16. Rollback: revert the PR. Before the first TestFlight build a store that the reverted schema cannot open is reset by reinstalling, which is acceptable for a pre-release prototype with synthetic or personal test data.

## Scope

```yaml
allowed:
  - "Packages/RunReadyKit/Sources/Domain/**"
  - "Packages/RunReadyKit/Sources/Data/**"
  - "Packages/RunReadyKit/Sources/DemoData/**"
  - "Packages/RunReadyKit/Tests/**"
  - "RunReady/Features/Today/**"
  - "RunReady/Features/Week/**"
  - "RunReady/Design/**"
  - "RunReady/Composition/**"
  - "RunReady/RunReadyApp.swift"
  - "RunReady/RunReady.entitlements"
  - "RunReadyTests/**"
  - ".maestro/**"
  - "project.yml"
requires_approval:
  - "Packages/RunReadyKit/Package.swift"
prohibited:
  - "RunReadyWatch/**"
  - "RunReadyWatchUITests/**"
  - "RunReady/Features/Onboarding/**"
  - "RunReady/Features/Welcome/**"
  - "RunReady/Features/HealthAccess/**"
  - "RunReady/Features/Launch/**"
  - "RunReady/Navigation/**"
  - "Config/**"
  - "context/design/**"
```

Test rules for every phase: no existing test may be removed, skipped or weakened. Existing call sites change only to pass a new required argument or to list a new enum case in an exhaustive `switch`. A test file that would pass 400 lines gets no new tests; they go in a new file with its own `@Suite struct`. Run `xcodegen generate` before an app build in any phase that adds app or test files.

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | `IngestCompletedRunsTests`: ingesting the same new workout twice leaves one pending entry with that Health ID; two IDs recording one run (overlap over half) leave one entry, also when the second arrives later or after the first was rated |
| AC-2 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | First ingestion records a historical workout as not ratable, no pending entry, and `AssembleRecoveryInputs` still counts it in training load |
| AC-3 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayRatingTests test` | For each of the five choices, the ledger holds that score with the workout ID and its local completion day |
| AC-4 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayRatingTests test` | After Later the card is hidden; the next `load()` shows the same pending card again |
| AC-5 | P2 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DataTests\.'` | `WorkoutLedgerRepositoryTests`: after a rating is saved, a repository reopened on the same store file returns no pending entry for that workout |
| AC-6 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayRatingTests test` | A failing save shows "That didn’t save. Pick again.", the workout stays pending, and a second choice saves |
| AC-7 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayIngestionTests test` | With no observer event, the launch `load()` and a background-then-active reload each ingest a newly completed run and show its card |
| AC-8 | P2 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DemoDataTests\.'` | `DemoSessionTests`: the Demo pair `ratingCounted` (yesterday's run rated 2 in the ledger) and `keep`, run through the ledger, `AttachRecentRatings` and the evaluator, give rules Reduce and Keep. P1 `RatingAttributionTests` runs the same path in Domain with a fake source that ignores `since` |
| AC-9 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayIngestionTests test` | Ratings 4 and 2 on yesterday in a fake ledger, read through `AttachRecentRatings` and the evaluator, with a decider that keeps Keep: the visible chip is "Yesterday felt heavy" |
| AC-10 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | A rating dated two local days ago, held by a fake source that returns every rating whatever `since` is, gives no wellbeing factor through `AttachRecentRatings` and the evaluator |
| AC-11 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayIngestionTests test` | A scheduled day with a run completed today gives the completed state and never calls the recommendation inputs |
| AC-12 | P2 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DataTests\.'` | On one store file with two `LiveWorkoutLedgerRepository` instances, `MonitorCompletedRuns` (fake background event) and a foreground `IngestCompletedRuns`, overlapping in time through a slow fake Health read, leave exactly one `pending()` entry; the sequential background-then-foreground case does too |

NFR-1: all rating state stays in the local store or in memory (Demo); nothing new leaves the device and all fixtures are synthetic. NFR-2: a missing or unreadable rating, or any ledger or ingestion failure including a failing pending-card read, removes only the factor or the card and never turns into an error or a lower readiness (tests in P1 and P3).

## Phase 1: Domain ledger, ingestion and attribution

Skill: tdd

Write each test first, see it fail, then add the minimum. Imports Foundation only.

#### Changes Required

**File**: `Packages/RunReadyKit/Sources/Domain/Rating/TrackedWorkout.swift`, `WorkoutRating.swift`, `WorkoutLedgerRepository.swift`, `CompletedRunSource.swift`, `WellbeingRatingSource.swift` (new)
**Intent**: The ledger entities and boundaries.
**Contract**: `TrackedWorkout { id: String (Health workout ID), start: Date, end: Date, completionDay: LocalDay, isRatable: Bool }`. `WorkoutRating { workoutID, score (1...5, failable init), day: LocalDay }` with `var wellbeing: WellbeingRating`. `protocol CompletedRunSource: Sendable { func completedRuns(from: LocalDay, through: LocalDay) async throws(PersistenceError) -> [TrackedWorkout] }` (the RUN-11 seam). `protocol WellbeingRatingSource: Sendable { func ratings(since: LocalDay) async throws(PersistenceError) -> [WorkoutRating] }`. `protocol WorkoutLedgerRepository: CompletedRunSource, WellbeingRatingSource { detectionStart() -> Date?; record(_ workouts: [TrackedWorkout], detectionStart: Date) -> [TrackedWorkout] (sets the start once, inserts only unknown IDs, returns the inserted, atomically); pending(since: LocalDay) -> [TrackedWorkout] (ratable, unrated, newest first); saveRating(_ rating: WorkoutRating) }`, all `async throws(PersistenceError)`.

**File**: `Packages/RunReadyKit/Sources/Domain/Health/HealthWorkoutRepository.swift`, `Domain/Rating/WorkoutChangeMonitor.swift` (new)
**Intent**: A workouts-only Health read, and the background-delivery boundary.
**Contract**: `protocol HealthWorkoutRepository: Sendable { func runningWorkouts(from: Date, through: Date) async throws(HealthDataError) -> [HealthWorkout] }`. `protocol WorkoutChangeMonitor: Sendable { func start(onChange: @escaping @Sendable () async -> Void) async }`.

**File**: `Packages/RunReadyKit/Sources/Domain/Rating/IngestCompletedRuns.swift`, `RecordWellbeingRating.swift`, `MonitorCompletedRuns.swift`, `FindPendingRating.swift`, `Domain/Health/RunOverlap.swift` (new); `Domain/DomainError.swift`, `Domain/Health/RecoveryHistoryAssembler.swift`
**Intent**: D1, D2. Ingestion with backfill and eligibility, the rating save, and background ingestion through the same use case.
**Contract**: `IngestCompletedRuns(clock:, health: any HealthWorkoutRepository, ledger: any WorkoutLedgerRepository)`, `callAsFunction() async throws(DomainError)`; window 28 days on the first run, 7 days after; a new workout that overlaps a ledger entry or an earlier one of the batch by more than half of the shorter (`RunOverlap.overlapsMoreThanHalf`, extracted from the assembler's private function with unchanged behavior) is dropped. `RecordWellbeingRating(ledger:)`, `callAsFunction(workout: TrackedWorkout, score: Int) async throws(DomainError)` saves `WorkoutRating(workoutID: workout.id, score:, day: workout.completionDay)`. `MonitorCompletedRuns(monitor:, ingest:)` starts the monitor and runs the ingestion on each change, absorbing its error. `FindPendingRating(clock:, ledger: any WorkoutLedgerRepository)`, `callAsFunction() async -> TrackedWorkout?`: the newest pending run since yesterday; a read error gives `nil`. `DomainError` gains `ratingSaveFailed` and `ingestionFailed`; P1 adds both to the existing `.failed` arm of the one exhaustive switch over it (`TodayViewModel+Display.swift:78`), so the app keeps compiling.

**File**: `Packages/RunReadyKit/Sources/Domain/Rating/AttachRecentRatings.swift` (new), `Domain/Readiness/ReadinessFactor.swift`, `Domain/Readiness/ReadinessEvaluator.swift`, `RunReady/Features/Today/TodayViewModel+Display.swift` (error arm only)
**Intent**: D3. Ratings reach the evaluator, and the wellbeing factor carries the rating it used.
**Contract**: `AttachRecentRatings(clock:, ratings: any WellbeingRatingSource)`, `callAsFunction(_ inputs: RecommendationInputs, for day: LocalDay) async -> RecommendationInputs`: reads `ratings(since: yesterday)` and returns the inputs with them; a read error returns the inputs unchanged. `ReadinessFactor` gains `public let wellbeing: WellbeingRating?` with init default `nil`, so existing initializers compile; `ReadinessEvaluator.applyWellbeing` sets it. The rule itself is unchanged.

**File**: `Packages/RunReadyKit/Sources/Domain/Today/FindCompletedRun.swift`, `Domain/Plan/WeekProgress.swift` (new)
**Intent**: D4. The completed state and the week count shared by Today and Week.
**Contract**: `FindCompletedRun(clock:, completedRuns: any CompletedRunSource)`, `callAsFunction() async -> TrackedWorkout?`: the newest run completed today; a read error gives `nil` (the pre-run state stays). `TodaySession` and `ResolveTodaySession` are unchanged. `WeekProgress.make(plan: WeeklyPlan, completedDays: Set<LocalDay>, calendar: Calendar) -> WeekProgress { weekStart, done, planned, isDone(PlannedWorkout) }`, the week being the calendar week containing the plan's first session (the Week tab's week, `WeekViewModel.swift:81-83`).

**File**: `Packages/RunReadyKit/Tests/DomainTests/LedgerFakes.swift`, `IngestCompletedRunsTests.swift`, `RecordWellbeingRatingTests.swift`, `RatingAttributionTests.swift`, `CompletedSessionTests.swift` (new). Existing test files are not edited.
**Intent**: The failing tests first. An in-memory actor ledger fake and a fake Health workout source with a fixed clock. A ratings source fake that returns every rating whatever `since` is, so the age rule is tested in the code under test.
**Contract**: AC-1 (same workout ingested twice gives one pending; two IDs recording one run: in one batch, in a later ingestion, and after the first was rated; non-overlapping runs stay separate), AC-2 (first ingestion backfills as not ratable; load still counts it), eligibility edges (ended before `detectionStart`, completed two days ago, completed yesterday), AC-8 Domain part (ledger, `AttachRecentRatings`, evaluator end to end: rating 2 yesterday gives rules Reduce; removing it gives Keep), AC-9 Domain part (ratings 4 and 2 on yesterday: the factor carries score 2), AC-10 (rating two days ago gives no factor, through `AttachRecentRatings`), failing ledger reads give no card (`FindPendingRating`) and no factor, a failed save throws `.ratingSaveFailed` and the workout stays pending, `MonitorCompletedRuns` ingests on a fake change, `FindCompletedRun`, `WeekProgress` counts.

#### Automated Verification

- The Domain tests pass with `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- The Swift package tests pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- No test file was deleted: `sh -c '! git diff --diff-filter=D --name-only 9d103949ede53f5f39cc15ef4ca36d2c7798ba73 -- Packages/RunReadyKit/Tests RunReadyTests .maestro | grep .'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.

## Phase 2: Store, live Health, background delivery and the Demo session

Skill: implement

#### Changes Required

**File**: `Packages/RunReadyKit/Sources/Data/Persistence/TrackedWorkoutRecord.swift`, `LedgerStateRecord.swift`, `LiveWorkoutLedgerRepository.swift` (new); `PlanStore.swift`
**Intent**: D5. The ledger in the existing store.
**Contract**: `@Model TrackedWorkoutRecord { @Attribute(.unique) workoutID, start, end, completionYear/Month/Day, isRatable, score: Int?, ratedAt: Date? }`, `@Model LedgerStateRecord { @Attribute(.unique) id = "ledger", detectionStart: Date }`; each ledger transaction fetches fresh. `PlanStore.open` schema becomes `[TrainingPlanRecord, TrackedWorkoutRecord, LedgerStateRecord]`. `LiveWorkoutLedgerRepository` is an actor like `LiveTrainingPlanRepository` (lazy context, autosave off, one `transaction` per write, rollback on error) and maps records to Domain values inside the actor.

**File**: `Packages/RunReadyKit/Sources/Data/Health/LiveHealthDataRepository.swift`, `Data/Health/LiveWorkoutChangeMonitor.swift` (new), `Data/Dependencies/LiveRecoveryInputsRepository.swift`
**Intent**: The workouts-only read, the background observer, and live ratings in the inputs.
**Contract**: `LiveHealthDataRepository` also conforms to `HealthWorkoutRepository` through the existing `HealthStoring.runningWorkouts` (no change to `HealthStoring`, so `FakeHealthStore` stays as it is). `LiveWorkoutChangeMonitor` (`#if canImport(HealthKit)`): `HKObserverQuery` on `HKObjectType.workoutType()`, `enableBackgroundDelivery(for:frequency: .immediate)`, runs `onChange` and then calls the completion handler; errors are absorbed. `LiveRecoveryInputsRepository` gains a required `ratings: any WellbeingRatingSource` (the key passes the live ledger) and applies `AttachRecentRatings` after `AssembleRecoveryInputs`. Its two existing test call sites (`RunReadyTests/TodayLiveStatesTests.swift:55,105`) only gain that argument, an empty source; their assertions are unchanged.

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/WorkoutLedgerRepositoryKey.swift`, `HealthWorkoutRepositoryKey.swift`, `WorkoutChangeMonitorKey.swift` (new); `RecoveryInputsRepositoryKey.swift`
**Intent**: Dependency registration.
**Contract**: `workoutLedgerRepository` (live: `LiveWorkoutLedgerRepository(storeURL: PlanStore.defaultURL)`; test: an empty ledger that stores nothing), `healthWorkoutRepository` (live: `LiveHealthDataRepository`, unavailable without HealthKit; test: no workouts), `workoutChangeMonitor` (live: `LiveWorkoutChangeMonitor`; test: never fires).

**File**: `project.yml`, `RunReady/RunReady.entitlements`
**Intent**: Background delivery entitlement.
**Contract**: `com.apple.developer.healthkit.background-delivery: true` under the app target's entitlements; regenerate with `xcodegen generate`. Read types and usage text are unchanged.

**File**: `Packages/RunReadyKit/Sources/DemoData/DemoSession.swift`, `DemoSessionClock.swift`, `DemoWorkoutLedgerRepository.swift`, `DemoHealthWorkoutRepository.swift` (new); `DemoFixture.swift`, `DemoRecoveryHistory.swift`, `DemoRecoveryInputsRepository.swift`, `DemoTrainingPlanRepository.swift`
**Intent**: D6. Synthetic completion and date advance, and fixtures that open the new states.
**Contract**: `DemoSessionClock: AppClock` (a `Mutex<Date>`, starting at `DemoClock.clock.now`). `DemoSession(fixture:)` owns the clock, the in-memory ledger and the synthetic workouts; `finishRun(minutes:)` adds a workout from now to now plus minutes and moves the clock to its end; `advanceDay()` moves the clock one day. New fixtures, each with the planned workout every other fixture has and a seeded plan week (F4): `DemoSession.seedPlan` is a three-session `SavedTrainingPlan` (Monday, today, Saturday long run) and the session's ledger holds one earlier completed run for Monday, so S-17 and S-37 read "2 of 3" and "Next up is your long run on Saturday". `DemoTrainingPlanRepository` gains `init(seed: SavedTrainingPlan? = nil)` so existing callers compile; `DemoFixtureWorkoutSource` is unchanged. The fixtures: `runDone` (keep inputs, a run ended today after detection start: S-16), `rateYesterday` (reduce inputs, yesterday's unrated run: S-36), `ratingCounted` (keep inputs, yesterday's run rated 2: S-27, the AC-8 pair of `keep`), `ratingSaveFails` (as `runDone`, the first save fails: S-38). `DemoRecoveryInputsRepository` gains an optional `ratings: (any WellbeingRatingSource)?` (default `nil`, so `init(fixture:)` callers compile) and applies `AttachRecentRatings` when set. Exhaustive switches over `DemoFixture` (`DemoRecoveryInputsRepository.swift:16`, `DemoRecoveryHistory.swift:53`) are extended; `DemoCompositionTests.swift:42` is a wildcard switch and needs no change. The new fixtures join `DemoFixture.allCases`, so `DemoTrainingPlanRepositoryTests` and `DemoFixtureTests` run over them unchanged.

**File**: `Packages/RunReadyKit/Tests/DataTests/WorkoutLedgerRepositoryTests.swift`, `PlanStoreMigrationTests.swift` (new); `Tests/DemoDataTests/DemoSessionTests.swift` (new)
**Intent**: Store and Demo behaviour.
**Contract**: Insert-once by ID, detection start set once, pending excludes rated and backfilled, AC-5 (rated workout not pending after reopening the store file), AC-12 (two `LiveWorkoutLedgerRepository` instances on one URL, `MonitorCompletedRuns` fake event and foreground `IngestCompletedRuns` overlapping in time through a slow fake Health read, asserted on `pending()`; plus the sequential background-then-foreground case; two ledger-state writers leave one detection start), a store written with `Schema([TrainingPlanRecord])` only (RUN-10) opens through `PlanStore`, its plan loads unchanged and a workout can be recorded, the plan and ledger repositories work on one URL. Demo: `finishRun` then ingestion gives one pending card; `advanceDay` moves the day; AC-8 pair: `ratingCounted` gives rules Reduce and `keep` gives Keep through the ledger and `AttachRecentRatings`; the seeded week gives 2 of 3 and a next session.

#### Automated Verification

- The Data tests pass with `xcrun swift test --package-path Packages/RunReadyKit --filter '^DataTests\.'`.
- The Demo tests pass with `xcrun swift test --package-path Packages/RunReadyKit --filter '^DemoDataTests\.'`.
- The Swift package tests pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- The project regenerates with `xcodegen generate`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- No test file was deleted: `sh -c '! git diff --diff-filter=D --name-only 9d103949ede53f5f39cc15ef4ca36d2c7798ba73 -- Packages/RunReadyKit/Tests RunReadyTests .maestro | grep .'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Phase 3: Today and Week view models and wiring

Skill: implement

#### Changes Required

**File**: `RunReady/Features/Today/TodayViewModel.swift`, `TodayViewModel+Display.swift`, `RecommendationTodayContent.swift`, `QuietTodayContent.swift`, `TodayViewModel+Completed.swift` (new)
**Intent**: Ingest in the existing load, the completed state, the rating prompt and the wellbeing chip.
**Contract**: `load()` keeps its generation guard and its single trigger set (`.task`, background-then-active, day change, retry); it first runs `IngestCompletedRuns` (error absorbed), then `ResolveTodaySession`; on `.scheduled` it asks `FindCompletedRun` and, with a run, shows the completed state without loading the recommendation; an unscheduled or no-plan day keeps its own state. No new load trigger and no load in `init`. `State` gains `.completed(CompletedDisplay)` (headline "Run done.", progress "That’s N of M this week." when a saved plan exists, the planned workout text, the message "You said it felt <label>." and/or "Next up is your <run> on <weekday>.", the chip "Felt <label>" when rated). New `rating: RatingCardViewModel?` from `FindPendingRating` for the newest pending run since yesterday (today's or yesterday's), set with every state except `.loading`, full variant in the completed state and compact under any other; a run completed today before the first ingestion has no pending entry, so it shows completed with no card. Progress and "Next up" come from `trainingPlanRepository.load()` and `plannedWorkoutSource.nextWorkout(after:)` through `WeekProgress`; a failure omits the lines. To compile with the new state, `usesQuietStyle` (`.completed` is false), `backdrop` and `theme` (`.go`, confirmed against S-16 in P4) handle `.completed`, and `RecommendationTodayContent` and `QuietTodayContent` get a minimal `.completed` arm (an `EmptyView`) that P4 replaces with `CompletedTodayContent`. The wellbeing `FactorRow.name` uses `factor.wellbeing` ("Yesterday felt heavy"). `state(for: DomainError)` already covers the new cases (P1). `demoActions: DemoActions?` (init parameter, `nil` in live) exposes `finishRun()` and `nextDay()`, each followed by `load()`.

**File**: `RunReady/Features/Today/RatingCardViewModel.swift` (new)
**Intent**: D7. The rating card's state and actions.
**Contract**: `@Observable final class RatingCardViewModel`: `workout`, `question` ("How did it feel?" today, "How was yesterday’s run?" yesterday), `choices` best first (Flying 5, Good 4, Okay 3, Heavy 2, Wrecked 1; accessibility "Flying, 5 of 5"), `isDismissed`, `errorMessage` ("That didn’t save. Pick again."), `isSaving`, `laterLabel` "Later", `rateLabel` "Rate this run". `rate(_ score:) async` calls `RecordWellbeingRating`, clears the error and calls `onSaved` on success; on failure sets the error and stays pending. `dismiss()` and `reopen()` toggle `isDismissed`.

**File**: `RunReady/Features/Week/WeekViewModel.swift`
**Intent**: Week shows done sessions.
**Contract**: Reads `completedRuns` for the displayed week and takes its week start from `WeekProgress` (same week as before). `SessionDisplay` gains `isDone`; a done session's `minutesTitle` is "30 min, done"; the subtitle becomes "N of M runs done" when N > 0, otherwise it stays "M runs planned". A read failure shows no done marks.

**File**: `RunReady/Composition/DemoDependencies.swift`, `LiveDependencies.swift`, `RunReady/RunReadyApp.swift`
**Intent**: Composition and the observer at launch.
**Contract**: `DemoDependencies.apply` gains an optional `session: DemoSession?` and sets the session clock, ledger, Health workouts and a never-firing monitor; existing call signatures keep working (a session is made per fixture when none is passed). `weekViewModel(repository:session:)` gets the same overrides. For the `DemoSession` fixtures with a seed plan the plan repository is built with `DemoTrainingPlanRepository(seed:)` and the planned workout source is Data's `SavedPlanWorkoutSource` over it. `RunReadyApp` holds one `DemoSession` per Demo run as root state, beside `demoRepository`, and passes `DemoActions` only in Demo Mode. Live launch (not `-demoMode`) starts `MonitorCompletedRuns` once with the live monitor and ingestion. `LiveDependencies` imports no DemoData.

**File**: `RunReadyTests/TodayRatingTests.swift`, `TodayIngestionTests.swift`, `WeekCompletionTests.swift`, `RatingTestFakes.swift` (new); `DemoCompositionTests.swift` (new switch arm only)
**Intent**: View-model tests that can fail.
**Contract**: `@Suite struct` each. `TodayRatingTests`: AC-3 (parameterized over the five choices), AC-4 (Later, then a new `load()` shows the card), AC-6 (failing then succeeding save). `TodayIngestionTests`: AC-7 (launch load and background-then-active reload ingest without an observer event; an `.active` with no background does not load twice), AC-9 (ratings 4 and 2 yesterday, decider keeps Keep, chip "Yesterday felt heavy"), AC-11 (completed state, recommendation inputs never read), a rating of yesterday's run reloads the decision. `WeekCompletionTests`: done mark and subtitle. `DemoCompositionTests.swift:42-50` lists `.completed` in its switch. A failing ledger, ingestion or pending-card read gives no card, no rating factor and a non-failed state with unchanged readiness (NFR-2); an unscheduled day with a pending run shows its own state plus the card; a seeded Demo `runDone` gives "That’s 2 of 3 this week." and the Saturday next session.

#### Automated Verification

- The project regenerates with `xcodegen generate`.
- The rating tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayRatingTests test`.
- The ingestion and completed-state tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayIngestionTests test`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- The Swift package tests pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- The live composition has no Demo code: `sh -c '! grep -n "import DemoData" RunReady/Composition/LiveDependencies.swift'`.
- No test file was deleted: `sh -c '! git diff --diff-filter=D --name-only 9d103949ede53f5f39cc15ef4ca36d2c7798ba73 -- Packages/RunReadyKit/Tests RunReadyTests .maestro | grep .'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Phase 4: Rating and completed views, Demo controls, Maestro and frame check

Skill: implement

Build the views, then launch every state in the simulator and compare it with its frame in light, dark and at `accessibility-extra-extra-extra-large`. Any defect this exposes in the files of P1 to P3 is fixed here, within scope.

#### Changes Required

**File**: `RunReady/Features/Today/RatingCardView.swift`, `CompletedTodayContent.swift` (new); `TodayView.swift`, `RecommendationTodayContent.swift`, `QuietTodayContent.swift`, `TodayHeader.swift`, `TodayPreviewScenario.swift`
**Intent**: S-16, S-17, S-37, S-38, S-39 (go theme, `CompletedTodayContent`), S-36 (compact two-row choices with a Later link under today's card), S-27 (wellbeing chip text). `CompletedTodayContent` replaces the P3 placeholder arms; the card also renders under the unscheduled, no-plan and other states.
**Contract**: Choices use `DesignChoiceStyle` (list style in S-16, compact in S-36); the notice uses `DesignNotice`; Later and "Rate this run" use the existing button styles. Every text that can wrap has `.fixedSize(horizontal: false, vertical: true)`; nothing is pinned, so the S-39 card scrolls fully at the largest size. In Demo Mode the Today badge is a `Menu` with "Finish a run" and "Next day" (no frame; built from existing components and reported). One `#Preview` per new state on DemoData (`runDone`, Later, rated, `ratingSaveFails`, `rateYesterday`, `ratingCounted`).

**File**: `RunReady/Features/Week/WeekView.swift`
**Intent**: The done mark of S-18: a check icon on a done session, its accessibility label ending in ", done".

**File**: `RunReady/Composition/A11yID.swift`
**Intent**: Add only: `Today.rating(_ score:)` "today.rating.<score>", `ratingCard`, `ratingLater`, `rateRun`, `ratingError`, `completed`, `completedRating`, `demoMenu`, `demoFinishRun`, `demoNextDay`; `Week.sessionDone(_ index:)`.

**File**: `.maestro/flows/rating-demo.yaml` (new), `.maestro/capture/rating-states.yaml`, `.maestro/capture-ax/rating-states-ax.yaml` (new)
**Intent**: The Demo loop and the captures.
**Contract**: The flow: `-demoMode -fixture keep`, Finish a run, Later, Rate this run, Heavy, Next day, assert "Go easy." and "Yesterday felt heavy". Captures for S-16, S-17, S-27, S-36, S-37, S-38 in light and dark, and S-39 at the largest size, each waiting for a state-specific identifier, from the fixtures `runDone` (S-16; S-37 after Later; S-17 after Good), `rateYesterday` (S-36), `ratingCounted` (S-27), `ratingSaveFails` (S-38). S-17 and S-37 include the progress and "Next up" lines.

#### Automated Verification

- The project regenerates with `xcodegen generate`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- The Swift package tests pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- No existing identifier was removed or renamed: `sh -c '! git diff --unified=0 9d103949ede53f5f39cc15ef4ca36d2c7798ba73 -- RunReady/Composition/A11yID.swift | grep -qE "^-[^-]"'`.
- The Maestro flows pass with `maestro test .maestro/flows`, after the build above and `xcrun simctl install booted .build/DerivedData/Build/Products/Debug-iphonesimulator/RunReady.app`.
- The capture flows run in both appearances with `sh -c 'for m in light dark; do xcrun simctl ui booted appearance $m && maestro test -e MODE=$m -e SHOTS=.build/qa/run-12 .maestro/capture || exit 1; done'`.
- The capture flows run at the largest text size with `sh -c 'xcrun simctl ui booted content_size accessibility-extra-extra-extra-large && for m in light dark; do xcrun simctl ui booted appearance $m && maestro test -e MODE=$m -e SHOTS=.build/qa/run-12 .maestro/capture-ax || exit 1; done; xcrun simctl ui booted content_size large'`.
- No test file was deleted: `sh -c '! git diff --diff-filter=D --name-only 9d103949ede53f5f39cc15ef4ca36d2c7798ba73 -- Packages/RunReadyKit/Tests RunReadyTests .maestro | grep .'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

#### Manual Verification

- AC-3, AC-6, AC-11: the captures of S-16, S-17, S-37 and S-38 in light and dark match their frames in theme, layout and copy, including "That’s 2 of 3 this week." and "Next up is your long run on Saturday." on S-17 and S-37 (remaining differences listed in the handoff).
- AC-9: the captures of S-27 and S-36 in light and dark show the wellbeing chip and the compact card as in the frames.
- AC-3: the S-39 capture at the largest text size shows every choice and Later in full, with nothing hidden behind the tab bar.

## Testing Strategy

Domain logic is test-first (P1) with fakes and a fixed clock. Store behaviour is tested on real temporary SwiftData files (P2). View models are tested with Swift Testing and dependency overrides (P3). Maestro covers the Demo loop (P4). Background delivery itself is tested only through its Domain contract; RUN-16 checks it on a device.

## References

- `context/design/README.md`, `context/design/screens/SCREENS.md` (S-16, S-17, S-27, S-36 to S-39)
- `context/changes/run-12-iphone-post-run-feedback-and-rating-attribution/handoff/requirements.md`
- `context/tech/architecture.md`

## Progress

### Phase 1: Domain ledger, ingestion and attribution

#### Automated

- [x] 1.1 Pass the Domain tests — d3784bb
- [x] 1.2 Pass the Swift package tests — d3784bb
- [x] 1.3 Delete no test file — d3784bb
- [x] 1.4 Pass lint and format — d3784bb
- [x] 1.5 Pass the whole app test target — d3784bb

### Phase 2: Store, live Health, background delivery and the Demo session

#### Automated

- [x] 2.1 Pass the Data tests — 31db070
- [x] 2.2 Pass the Demo tests — 31db070
- [x] 2.3 Pass the Swift package tests — 31db070
- [x] 2.4 Regenerate the project — 31db070
- [x] 2.5 Pass the whole app test target — 31db070
- [x] 2.6 Delete no test file — 31db070
- [x] 2.7 Pass lint and format — 31db070

### Phase 3: Today and Week view models and wiring

#### Automated

- [x] 3.1 Regenerate the project — 667d83f
- [x] 3.2 Pass the rating tests — 667d83f
- [x] 3.3 Pass the ingestion and completed-state tests — 667d83f
- [x] 3.4 Pass the whole app test target — 667d83f
- [x] 3.5 Pass the Swift package tests — 667d83f
- [x] 3.6 Keep Demo code out of the live composition — 667d83f
- [x] 3.7 Delete no test file — 667d83f
- [x] 3.8 Pass lint and format — 667d83f

### Phase 4: Rating and completed views, Demo controls, Maestro and frame check

#### Automated

- [x] 4.1 Regenerate the project — 3ad7139
- [x] 4.2 Pass the whole app test target — 3ad7139
- [x] 4.3 Pass the Swift package tests — 3ad7139
- [x] 4.4 Keep every existing accessibility identifier — 3ad7139
- [x] 4.5 Pass the Maestro flows — 3ad7139
- [x] 4.6 Run the capture flows in light and dark — 3ad7139
- [x] 4.7 Run the capture flows at the largest text size — 3ad7139
- [x] 4.8 Delete no test file — 3ad7139
- [x] 4.9 Pass lint and format — 3ad7139

#### Manual

- [ ] 4.10 AC-3, AC-6, AC-11: compare S-16, S-17, S-37 and S-38 with their frames
- [ ] 4.11 AC-9: compare S-27 and S-36 with their frames
- [ ] 4.12 AC-3: confirm S-39 at the largest text size
