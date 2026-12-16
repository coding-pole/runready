<!-- PLAN-REVIEW-REPORT -->
# Plan review r1: iPhone post-run feedback and rating attribution

- **Plan**: context/changes/run-12-iphone-post-run-feedback-and-rating-attribution/plan.md
- **Plan sha256**: sha256:cc7eff166a32474c91069603b6db63b170737ab7d41dec83a103f7fcdd24adc2
- **Plan revision**: 1
- **Review round**: r1
- **Requirements sha256**: sha256:b0402269f6fa2eb8eb9c838b5523072f0eea799cc7a37d23458ed5d8433863f4
- **Base**: 9d103949ede53f5f39cc15ef4ca36d2c7798ba73
- **Previous review**: none
- **Attempt**: plan-review-plan-review-a1
- **Mode**: Deep
- **Date**: 2026-12-16
- **Verdict**: REVISE
- **Findings**: 1 critical 4 warnings 5 observations
- **Blocking**: F1, F2, F3, F4, F6

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | WARNING | Every AC has a phase and a mapping row, but a run on an unscheduled day gets no card until the next day (F2), overlapping duplicate recordings can give two cards for one run (F3), and AC-12 cannot fail as described (F6). |
| Lean Execution | PASS | Each phase serves an AC or a frame. The Demo menu has no frame and is reported, as the snapshot asks. |
| Architectural Fitness | PASS | Follows the existing actor, dependency key and use case patterns (`LiveTrainingPlanRepository.swift`, `TrainingPlanRepositoryKey.swift`). Two containers on one file are consistent with the code today (F8). |
| Blind Spots | WARNING | P3 does not compile as planned (F1). The Demo cannot show the progress and "Next up" lines of S-17 and S-37 (F4). Time zone and ingestion latency are covered by observations (F5, F9). |
| Plan Completeness | FAIL | P3 omits two files that must change for the build (F1). Week for "this week" progress is not defined (F4). |

## Grounding

Grounding: 14/14 paths ✓, 12/13 symbols ✓, brief↔plan ✓

- Paths checked in the worktree: `ReadinessEvaluator.swift`, `AssembleRecoveryInputs.swift:38`, `DemoRecoveryHistory.swift:32`, `PlanStore.swift:18`, `HealthKitTypes.swift:42`, `RecoveryHistoryAssembler.swift`, `project.yml`, `DemoClock.swift`, `DemoFixtureWorkoutSource.swift`, `TodayViewModel.swift`, `TodayView.swift`, `TodayLiveStatesTests.swift`, `DemoCompositionTests.swift`, `RunReady.entitlements`.
- Symbols: `HealthStoring.runningWorkouts`, `ResolveTodaySession`, `LoadTodayRecommendation`, `towardRest`, `lowered`, `LocalDay`, `AppClock`, `LiveAppClock`, `PlannedWorkoutSource`, `TrainingPlanRepositoryKey`. One citation is off: the plan cites the exhaustive `DomainError` switch at `TodayViewModel+Display.swift:93`; it is at line 78 (F10).
- Verified: `towardRest()` maps keep to reduce (`Suggestion.swift:8-13`), and `wellbeingRating` takes the lowest score on the latest day inside yesterday to today (`ReadinessEvaluator.swift:66-77`).

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No (UI) criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | No manual mappings |
| M5 | pass | Every File path is inside scope |
| M6 | skipped | First review round |
| M7 | pass | Pins match the snapshot |
| M8 | pass | Every step has a runnable check |
| M9 | pass | plan-brief.md exists |
| M10 | pass | Snapshot exclusions are in What We're NOT Doing |
| M11 | advisory | All 14 listed paths are new files the plan creates on purpose (Domain/Rating, Data ledger records and keys, DemoSession, new tests, RatingCard views, the Maestro flow). No wrong path to existing code. |
| M12 | pass | NFR-1 and NFR-2 are cited |

## UI QA States

No ui-qa rows.

## Prior Findings

None. First round.

## Findings

### F1 — Phase 3 does not compile: the new Today state breaks exhaustive switches in Phase 4 files

- **Severity**: CRITICAL
- **Impact**: HIGH, P3's whole-app test run (3.2 to 3.4) fails and the "every step builds" decision D8 is false
- **Dimension**: Plan Completeness
- **Location**: Phase 3, P3 (`TodayViewModel.swift`, `TodayViewModel+Display.swift`); Phase 4, P4 (`RecommendationTodayContent.swift`, `QuietTodayContent.swift`)
- **Detail**: P3 adds `State.completed(CompletedDisplay)`. Switches over `viewModel.state` with no default arm exist at `RunReady/Features/Today/RecommendationTodayContent.swift:28` (last arm line 62), `QuietTodayContent.swift:27` (last arm line 59), `TodayViewModel.swift:45-48` (`usesQuietStyle`) and `TodayViewModel+Display.swift:64` (`backdrop`). The first two files are listed only in P4, but P3 verifies with an app build and `xcodebuild ... -only-testing:RunReadyTests/TodayRatingTests`. The build stops at "switch must be exhaustive". The plan names only `DemoCompositionTests.swift` as a P3 switch fix.
- **Fix**: Add to P3 the minimal arms for `.completed` in `RecommendationTodayContent.swift` and `QuietTodayContent.swift` (an `EmptyView` or the `usesQuietStyle`/`backdrop` value), and say P4 replaces them with `CompletedTodayContent`. ⭐ Recommended. The alternative is to introduce `.completed` in P4, but then the P3 view-model tests of AC-11 cannot exist.
- **Decision**: PENDING

### F2 — A run on an unscheduled or no-plan day, or a non-ratable run, gets no prompt the same day

- **Severity**: WARNING
- **Impact**: MEDIUM, the approver should settle the behavior before the tests encode it
- **Dimension**: End-State Alignment
- **Location**: Phase 3, P3 (`TodayViewModel` rating placement)
- **AC**: AC-1
- **Detail**: The plan shows the pending card for today's run only with the completed state, and `.completed` only follows `.scheduled` (`ResolveTodaySession.swift:14`). On an `.unscheduled` or `.noPlan` day, only yesterday's run gets a card ("under ready, incomplete and unscheduled states for yesterday's run"). A runner who runs on a rest day, a common case, is asked only the next day, although the Desired End State says "after a new run lands, Today asks once". Also, `FindCompletedRun` reads all ledger runs, so a backfilled non-ratable run today shows "Run done." with no card. This is not decided in the plan or the snapshot.
- **Fix**: Decide and write it: show today's pending card on every Today state (new `RatingCardViewModel` placement in the quiet layout), and state whether a backfilled run today counts as completed. ⭐ Recommended. Or accept the next-day prompt for unscheduled days and say so in the plan and a test.
- **Decision**: PENDING

### F3 — Ingestion can create two cards for one real run

- **Severity**: WARNING
- **Impact**: MEDIUM, a duplicate prompt is the pause signal named in Rollout
- **Dimension**: Blind Spots
- **Location**: Phase 1, P1 (`IngestCompletedRuns`)
- **AC**: AC-1
- **Detail**: Training load already treats overlapping recordings of one run as one (`RecoveryHistoryAssembler.swift:55-70`, the more-than-half overlap rule, different IDs). The ledger dedupes only by ID, so a run recorded by the Watch and imported again by another app yields two ledger entries and two pending cards, and then two ratings for one run. AC-1 and AC-12 test only the same ID.
- **Fix**: In `IngestCompletedRuns`, drop a new workout that overlaps more than half with a ledger or incoming workout (the same rule as the assembler, shared as one function), and add a test with two IDs for one run. ⭐ Recommended. Or record the gap as accepted for the prototype.
- **Decision**: PENDING

### F4 — Demo Mode cannot show the progress and "Next up" lines of the frames, and "this week" is undefined

- **Severity**: WARNING
- **Impact**: MEDIUM, manual steps 4.10 to 4.12 compare against frames the Demo cannot produce
- **Dimension**: Plan Completeness
- **Location**: Technical Assumptions; Phase 2, P2 (Demo fixtures); Phase 3, P3 (`CompletedDisplay`); Phase 4, P4 captures
- **AC**: AC-11
- **Detail**: S-16 has only "Run done."; S-17 and S-37 add "That’s 2 of 3 this week." and "Next up is your long run on Saturday." (`context/design/screens/build.py:47,74`). In Demo Mode `DemoFixtureWorkoutSource.nextWorkout` returns `nil` (`DemoFixtureWorkoutSource.swift:16`) and `workout(for:)` returns a session every day, so "Next up" is always absent and "N of M" would read like "1 of 7". The plan says the lines "may be absent" but P2 does not touch that source, so they are certainly absent and S-17/S-37 cannot match. The week that "this week" covers (Monday start or the clock's first weekday, the window feeding `WeekProgress.make`) is not decided either.
- **Fix**: Make the `runDone` family fixtures use a three-run week with a saved-plan source and a next session (change `DemoFixtureWorkoutSource` or add a fixture source, and name the files in P2), define the week as the clock calendar's week containing today, and list S-17 and S-37 in P4's frame check. ⭐ Recommended. Or drop the two lines from the Demo captures and record the differences in the handoff.
- **Decision**: PENDING

### F5 — Ingestion sits on Today's critical path

- **Severity**: OBSERVATION
- **Impact**: LOW, no decision needed before approval
- **Dimension**: Blind Spots
- **Location**: Phase 3, P3 (`TodayViewModel.load()`)
- **AC**: AC-7
- **Detail**: Errors are absorbed (`IngestCompletedRuns` throws, `load()` ignores it; `AttachRecentRatings` and `FindCompletedRun` return a fallback), so a failed ingestion never turns Today into `.failed` or lowers readiness (NFR-2). Latency is not covered: the first ingestion reads 28 days of workouts and opens the store before `ResolveTodaySession`, with Today in `.loading`, and a hung store or Health read delays the recommendation with no timeout. The behavior of a failing pending-card read (no card, no error) is also not stated.
- **Fix**: State that a failing pending read gives no card, and consider running ingestion after `ResolveTodaySession` or with a short deadline so a slow read cannot hold the recommendation.
- **Decision**: PENDING

### F6 — AC-12's test can pass with a broken implementation

- **Severity**: WARNING
- **Impact**: MEDIUM, a requirement could ship unverified
- **Dimension**: End-State Alignment
- **Location**: Acceptance Mapping AC-12; Phase 2, P2 (`WorkoutLedgerRepositoryTests`)
- **AC**: AC-12
- **Detail**: AC-12 is verified by "a fake background event and a foreground ingestion run concurrently on a real store". With one `LiveWorkoutLedgerRepository` actor instance (what the dependency key shares, as `TrainingPlanRepositoryKey.swift:5`), every `record` call is serialized by the actor and the model has `@Attribute(.unique)`, so any ingestion that merely inserts unknown IDs passes. The test fails only if it opens two repository instances (two containers) or the use case races between its read and its write. It does not say which. The mapping is also the Data test, not the Today path that AC-12 describes (background completion, then foreground refresh, one card).
- **Fix**: Specify two ledger instances on one URL (the production shape if the key were rebuilt) plus a concurrent ingestion test through `IngestCompletedRuns` with a slow fake Health read, and assert on `pending()`, not only the record count. ⭐ Recommended. Or accept a single-instance test and say it proves only the unique constraint.
- **Decision**: PENDING

### F7 — AC-8 and AC-10 tests must run through the new code to be able to fail

- **Severity**: OBSERVATION
- **Impact**: LOW, test wording only
- **Dimension**: Plan Completeness
- **Location**: Phase 1, P1 (`RatingAttributionTests`); Acceptance Mapping AC-8, AC-10
- **AC**: AC-8
- **Detail**: The Keep to Reduce flip for a 2 already works in the evaluator today (`ReadinessEvaluator.swift:94-97`, `Suggestion.swift:8-13`, and `WellbeingAvailabilityTests.swift`), and the evaluator itself drops a rating older than yesterday (`ReadinessEvaluator.swift:66-71`). A test on the evaluator alone is green before the change. AC-8 and AC-10 can fail only if the test goes ledger, then `AttachRecentRatings`, then evaluator, with a fake source that returns every rating whatever `since` is. The AC-8 "paired fixture" (Demo `ratingCounted` against `keep`) is asserted in P2's `DemoSessionTests`, which is not in the mapping row.
- **Fix**: Word the P1 contract as a test through `AttachRecentRatings` (and the Demo pair), and add `DemoDataTests` to AC-8's mapping.
- **Decision**: PENDING

### F8 — One ledger-state row per store is not enforced

- **Severity**: OBSERVATION
- **Impact**: LOW
- **Dimension**: Architectural Fitness
- **Location**: Phase 2, P2 (`LedgerStateRecord`, `PlanStore.open`)
- **Detail**: `LedgerStateRecord { detectionStart }` has no unique key, so "sets the start once" relies on one actor. Two containers on one file are workable here: both open the same three-entity schema, the plan repository never reads ledger entities, and each repository keeps its own context (`LiveTrainingPlanRepository.swift:8-21`). A shared container would need new shared state and a change to the RUN-10 repository, so it is not simpler. Cross-container writes are not seen by an open context until it refetches.
- **Fix**: Give `LedgerStateRecord` a fixed `@Attribute(.unique)` key (for example `id = "ledger"`) and read with a fresh fetch inside each transaction.
- **Decision**: PENDING

### F9 — Completion day is frozen at ingestion in the calendar of that moment

- **Severity**: OBSERVATION
- **Impact**: LOW
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions; Phase 1, P1 (`TrackedWorkout.completionDay`)
- **AC**: AC-3
- **Detail**: Midnight is handled: the run's `completionDay` is its end in the clock calendar, a run ended at 23:50 and ingested at 00:10 is yesterday and stays eligible, and `refreshIfDayChanged` reloads at the day change (`TodayViewModel.swift:118`). A time zone change after ingestion leaves the stored day in the old zone, while `AttachRecentRatings` and the evaluator compare it with today in the new one, so a rating can fall one day off. `LiveAppClock` reads the autoupdating calendar, so the live zone does follow the device.
- **Fix**: Keep the stored day (AC-3 asks for it) but derive pending eligibility from the stored end date and the current calendar, and note the accepted one-day drift.
- **Decision**: PENDING

### F10 — A cited line is wrong

- **Severity**: OBSERVATION
- **Impact**: LOW
- **Dimension**: Plan Completeness
- **Location**: Current State Analysis; Phase 1, P1
- **Detail**: The plan cites `TodayViewModel+Display.swift:93` for the exhaustive `DomainError` switch; the switch is at `TodayViewModel+Display.swift:78`. The implementer will find it, so this does not block approval.
- **Fix**: Correct the line number in the next revision.
- **Decision**: PENDING
