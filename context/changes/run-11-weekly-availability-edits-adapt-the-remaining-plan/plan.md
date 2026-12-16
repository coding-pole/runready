---
requirements_sha256: "sha256:4e3b0534fbb6d169813dd8098a95b06752ae19ca69c19a9d0c70c6949851eb3e"
base_sha: "20d1e0469da4de6080fc6d122988133c84293a5e"
research_sha256: null
ticket: "linear:RUN-11"
docs: {"context/product/nfr.md": "sha256:815078d64f9dfef5ea07954f95a5d98be736136c859fbbf0b0627316422cba95", "context/product/prd.md": "sha256:84587991284c4d7989a1a04dc8b609085a354b3efa6959aa198b1ed7b35af97c", "context/product/releases/mvp.md": "sha256:813e32b403525b8e22165cae7e6bff30bf5b8dc964ecc48e88a6fad227fb4072"}
plan_revision: 2
---

# Plan for weekly availability edits that adapt the remaining plan

## Overview

The runner can edit this week's availability (run count and weekdays) from Week or from a new "Edit week" link on Today, pause the rest of the week, and answer or skip a short check-in when a new week starts. Only days from today on that have no completed run are replanned; completed and past days stay. Release capabilities FR-002, FR-004, US-01 (E-3). Design frames S-18, S-19, S-26, S-31, S-32, S-33, S-34, S-35.

Four steps:

- **P1 (tdd)** Domain: the plan week, the remaining-days replan, pause, the week rollover with the check-in state, edit and skip use cases, and week progress that counts the runs requested, and a compare-and-save for the rollover.
- **P2 (implement)** Data and DemoData: the plan payload v2 (reads v1), the atomic compare-and-save, the current-week dependency key, a Monday-first Demo calendar, Demo sources that read the saved plan, and four Demo fixtures that open every week state, including a rollover.
- **P3 (implement)** View models, router sheet and composition: the edit and check-in view model, Week actions and paused display, Today's rollover, Edit week link state and check-in trigger, refresh after a save or a rollover, Demo composition on the saved plan, one continuous Demo journey test.
- **P4 (implement)** Views, app wiring, identifiers, previews, Maestro flows and captures compared with the frames in light, dark and the largest text size.

## Current State Analysis

- The saved plan is one profile (goal, runs per week, weekdays) and one `WeeklyPlan` of dated sessions (`SavedTrainingPlan.swift:3-11`). Nothing knows which week it is, so a plan saved last week leaves Today on "There are no more runs planned this week." forever (`SavedPlanWorkoutSource.swift:9-11`).
- `PlanSketcher.sketch` plans from a day to the end of its calendar week (`clock.calendar.firstWeekday`), spreads the runs (first eligible day, then the day farthest from those picked) and makes the last run long for race training (`PlanSketcher.swift:6-38`). It is the only template code.
- Validation lives in `OnboardingProfile.init` (`OnboardingProfile.swift:10-25`); the copy "Pick at least one day." and "Pick one more day, or plan 3 runs." is `OnboardingViewModel.correction(for:)`, private (`OnboardingViewModel.swift:267-275`).
- The plan is a JSON payload in one SwiftData record with its own version, 1, and an unknown version fails to load (`TrainingPlanRecord.swift:11-48`). The store also holds RUN-12's ledger (`PlanStore.swift:18-20`). Saves replace the record in one transaction and roll back on failure (`LiveTrainingPlanRepository.swift:25-39`).
- Completed days come from `CompletedRunSource` (`CompletedRunSource.swift:4-6`); the ledger already leaves removed runs out (`LiveWorkoutLedgerRepository.swift:81-89`).
- `WeekProgress.make` counts only scheduled days that are done, in the calendar week of the first session (`WeekProgress.swift:15-29`). Week and Today's completed state use it (`WeekViewModel.swift:82-92`, `TodayViewModel+Completed.swift:60-69`).
- Today loads from `.task`, after background-then-active, on a day change and on retry, with a generation guard (`TodayViewModel.swift:89-122`, `TodayView.swift:23-30`). Today never reads `trainingPlanRepository` outside the completed state, and existing Today tests leave that key unimplemented (`TrainingPlanRepositoryKey.swift:6`), so a new read in `load()` must go through a key with a benign test value.
- Week is read-only, has no generation guard and no actions (`WeekViewModel.swift:59-69`, `WeekView.swift:14-25`). `AppRouter` has phase and tab but no sheet (`AppRouter.swift:29-30`).
- Demo: the fixed Demo instant is Tuesday 2026-12-01 in a Gregorian calendar with an empty locale, so its week starts on Sunday (`DemoClock.swift:5-11`); the frames are Monday-first, and no existing test reads the Demo calendar's first weekday (the week tests set `firstWeekday = 2` themselves, `WeekViewModelTests.swift:14`, `WeekCompletionTests.swift:13`; the seeded plan's days sit in both weeks). Seeded plans come from `DemoSession.seedPlan` for four rating fixtures only, and a test pins that set (`DemoSessionTests.swift:113-118`). With no seed, Demo Today takes its session from `DemoFixtureWorkoutSource` and its recommendation inputs from `DemoRecoveryInputsRepository.swift:30-33`, neither of which reads the saved plan (`DemoDependencies.swift:18-21`, pinned by `DemoCompositionTests.swift:30`).
- Size limits: `TodayViewModelTests.swift` is at 400 lines; `OnboardingViewModelTests.swift` is at 380.

## Desired End State

- Week (S-18) lists the week with done marks, "N of M runs done", a shortfall notice when runs do not fit (S-33), and "Edit week" and "Pause week". Today shows an "Edit week" link beside the Demo badge whenever a saved plan exists (S-26).
- Edit week (S-19) prefills the current answers, says which completed runs stay, and validates like onboarding (S-31, S-32). Saving replans only today and later days that have no completed run, then Today and Week reload. A failed save keeps the old plan and the answers.
- Pause week clears the remaining sessions and keeps completed and past ones (S-34). The usual availability returns at the next week boundary.
- On the first load in a new week the plan is rebuilt from the previous availability and the check-in (S-35) opens. "Plan my week" replans with the answers; "Skip, keep last week’s" keeps the rebuilt plan. An unanswered check-in opens again on the next load that week.
- Every week state can be opened in Demo Mode from a fixture.

## What We're NOT Doing

- No multi-week progression, race calendar, or proactive notification/prompt.
- No changes to completed workouts, ratings, HealthKit data, recommendation policy, or Watch sync.
- No new goals or session templates beyond those established by onboarding.
- No goal edit: Edit week changes run count and weekdays only; the goal stays from onboarding.
- No "Plan my week" button on Today's no-plan state (S-14): it starts onboarding, which is not this ticket. S-15 and S-25 keep "See my week".
- No decision card ("Go run.") inside Week's today row as S-18 draws it: Week does not compute recommendations. Today's row keeps the session card.
- No change to Week's shortfall copy: the RUN-10 text "Only 2 of your 3 runs fit in the days left this week." is asserted by `WeekViewModelTests.swift:112`; S-33's "1 run doesn’t fit in the days left." is reported as a frame difference.
- No `VersionedSchema`: no SwiftData entity changes, and no TestFlight build exists.

## Implementation Approach

**The plan week (D1).** `SavedTrainingPlan` gains `weekStart: LocalDay?`, `isPaused: Bool` and `checkIn: WeekCheckIn` (`answered`, `pending`, `skipped`), all defaulted in `init`, so every existing call site and `SaveOnboardingPlan` stay unchanged. The week is seven local days from `CalendarWeek.start(containing:calendar:)` (the `firstWeekday` rule `PlanSketcher` and `WeekProgress` already use). `resolvedWeekStart(calendar:)` returns the stored start, else the week of the first session, else `nil`.

**Remaining-days replan (D2).** `RemainingWeekPlanner.replan` keeps every session before today and the session of any completed day, counts done runs as the distinct days in the week with a completed run (scheduled or not, up to today), and schedules `max(0, runs - done)` runs on eligible days: today through week end, on a selected weekday, with no completed run. The spreading rule and the goal templates are extracted from `PlanSketcher` with unchanged behaviour (`PlanSketcherTests` unchanged); the last new run is long for race training when the week holds two or more sessions. `shortfall` is the runs that did not fit. Missed past sessions stay in the plan and do not count toward the runs to schedule. `pause` keeps the same kept sessions, drops the rest, sets `isPaused` and shortfall 0.

**Rollover (D3).** `PrepareCurrentWeek` loads the plan. When its resolved week ends before today's week, it builds today's week with the saved profile (the previous availability, FR-002) through the same replan, with completed runs of the new week counted, `isPaused` false and `checkIn` pending, saves it and returns it. The save is a compare-and-save: `TrainingPlanRepository` gains `save(_ plan:, ifStoredIs expected: SavedTrainingPlan) -> Bool`, a protocol requirement with a default in a protocol extension (load, compare, save), so the other conformers compile unchanged; `LiveTrainingPlanRepository` and `DemoTrainingPlanRepository` override it with the check and the replace in one transaction (one actor call). The rollover passes the plan it read; on `false` the stored plan changed meanwhile (an edit), nothing is written and the rollover reloads and returns what is stored, so an edit is never overwritten. If the completed runs of the new week cannot be read, the rollover returns the rebuilt week with `checkIn` pending without saving it, and the next load tries again. Missed weeks in between are not created. A plan of a current or later week is returned unchanged with no write. A legacy plan with no stored start and no sessions is rebuilt for the current week once, with `checkIn` answered (it may be the onboarding week).

**Edits (D4).** `EditWeekAvailability(profile:)` first applies the rollover, replans with the new profile (goal kept), clears `isPaused`, sets `checkIn` answered, and saves. It is both "Save changes" and the check-in's "Plan my week". `SkipWeekCheckIn` sets `checkIn` skipped. `PauseWeek` pauses. A completed-runs read failure fails edit, pause and skip with `.planLoadFailed` and saves nothing, because the replan could overwrite a done day; the rollover shows its unsaved week instead (D3), so Today never blocks. `CurrentWeekSource.currentWeek()` returns `CurrentWeek?` (`plan`, `wroteRollover: Bool`), true only when this call saved a rollover. A save failure throws `.planSaveFailed` and the repository keeps the old plan. No `DomainError` case is added.

**Progress (D5).** A new `WeekProgress.make(saved:completedDays:calendar:)` uses the resolved week and counts done as completed days in it, planned as the runs the runner asked for this week (`profile.workoutsPerWeek`), never less than done. Missed past sessions stay in the list and do not raise the total (3 requested, Monday missed, none done reads "0 of 3"), and a shortfall does not change it (S-33 "1 of 3"). A paused week shows its paused state, not a shortfall or an unscheduled run. Week and Today's completed text switch to it; every existing test plan has as many sessions as requested runs, so it gives what the old `make` gives and `TodayIngestionTests.swift:139` and `WeekCompletionTests.swift:67` hold. The old `make` stays for its tests.

**Today (D6).** A new Domain protocol `CurrentWeekSource` (`PrepareCurrentWeek` conforms, returning `CurrentWeek?`) is a dependency key whose test value returns `nil`, so Today tests that never set it see no plan week, no link and no check-in. Today's `load()` calls it first, inside the generation guard; a thrown error gives the failed state with retry. `showsEditWeek` is true when it returned a plan and the state is not `.loading`; `checkInDue` is true when the plan's check-in is pending. When `wroteRollover` is true Today calls `onPlanChanged` (an `init` closure, default no-op) so Week reloads after a midnight rollover; an unsaved rollover never calls it, so there is no loop. No new load trigger: the app increments a root `planRevision` after an edit, check-in or pause, and `TodayView` and `WeekView` reload in `.onChange(of:)`, which does not fire at launch.

**Week and the sheet (D7).** Week calls `onPlanChanged` after a rollover it wrote, and builds `PrepareCurrentWeek` from its own `appClock`, `trainingPlanRepository` and `workoutLedgerRepository`, so the existing Week tests keep their setup. `AppRouter` gains `sheet: Sheet?` (`editWeek`, `weekCheckIn`) with `present(_:)` (ignored while a sheet is shown) and `dismissSheet()`. Today's link and Week's button present `editWeek`; `checkInDue` presents `weekCheckIn`. Both are full-screen covers; the check-in cannot be swiped away. View models never hold the router.

**Demo (D8).** New fixtures `weekInProgress` (keep inputs; yesterday's run done and not ratable, so no card; today and a Saturday long run planned), `weekShortfall` (3 runs on Monday, Tuesday and Saturday, stored as left by an earlier edit: Monday done, Saturday planned, shortfall 1, read as "1 of 3"), `weekPaused` (paused after Monday's run) and `newWeek` (last week's plan, so the first load rolls over and opens the check-in). They use a new `DemoSession.weekSeed`; `initialPlan` (`seedPlan ?? weekSeed`) feeds `DemoRoot` and `DemoDependencies`, so `seedPlan` and its pinned test stay as they are. Six "Next day" taps (past Sunday) also roll the seeded week over. The Demo calendar becomes Monday-first (`firstWeekday = 2` in `DemoClock`, F3), matching S-18, S-19 and S-33; if the full app test target shows that an existing assertion would have to change, keep Sunday-first, revert only that line and report the difference in the handoff.

**Demo on the saved plan (D9).** Once the Demo repository holds a saved plan (from onboarding, an edit, a check-in or a pause), Today's session and the planned workout in its recommendation inputs come from that plan, like the live path. `DemoFixtureWorkoutSource` and `DemoRecoveryInputsRepository` gain an optional `plans: (any TrainingPlanRepository)? = nil`: with a saved plan they use its session for the day, otherwise the fixture workout; `DemoDependencies.apply` passes the shared repository to both. They stay the same types, so `DemoCompositionTests.swift:30` and every test that builds them without `plans` hold, and fixture launches without onboarding behave as before.

## Technical Assumptions

- Week boundary and time zone: days are `LocalDay(date: clock.now, calendar: clock.calendar)`; the week starts on `clock.calendar.firstWeekday`. A stored `weekStart` is never recomputed, so a later change of time zone or first weekday takes effect at the next rollover. A new week starts when today is after `weekStart + 6`; a clock earlier than the stored week changes nothing.
- Today is eligible unless it already has a completed run; then today's session stays, shown done.
- A run completed on an unscheduled day counts toward the week's runs (AC-2: one of three done leaves at most two). Week shows it as a done row "Run" with its minutes; Today's completed text counts it.
- A count at or below the runs already done schedules nothing more, with no shortfall; progress reads "2 of 2 runs done".
- Two runs on one day count once, because the plan has one session per day.
- Editing a paused week unpauses it. Pausing and then crossing the week boundary gives an unpaused week from the usual availability with a pending check-in (AC-8).
- Several missed weeks: one rollover to the current week; days already past in it get no sessions.
- Check-in skipped versus not answered: both leave the plan built from the previous availability; only skipped (or answered) stops the check-in from opening again that week.
- Validation: run count 1 to 7 and at most the number of selected weekdays, including past ones (S-19 selects Monday, which is done), through `OnboardingProfile.init` and the onboarding copy (made internal, unchanged).
- Copy without a frame: save failure "That didn’t save. Try again." in Edit week and Week; done note "Monday’s run is done and stays as it is." for one done day, "2 runs are done and stay as they are." for more; paused subtitle "Your usual week is back on <first weekday of next week>.".
- Two rollovers that run at the same time: the second compare-and-save finds the plan changed, writes nothing and returns what the first saved.
- After "Try Demo" onboarding Today follows the saved plan (D9); a fixture launched without onboarding keeps its fixture workout.

## Rollout and Rollback

Ships with the first TestFlight build (RUN-16); none exists yet. The payload moves to version 2 and still reads version 1, and the store's entities are unchanged. Pause signal: a week that does not roll over, or an edit that changes a done day, on a device during RUN-16. Rollback: revert the PR. A version 2 payload makes the reverted build fail to load the plan (unknown version), so before the first TestFlight build the runner reinstalls or onboards again; acceptable for a pre-release prototype with synthetic or personal test data.

## Scope

```yaml
allowed:
  - "Packages/RunReadyKit/Sources/Domain/**"
  - "Packages/RunReadyKit/Sources/Data/**"
  - "Packages/RunReadyKit/Sources/DemoData/**"
  - "Packages/RunReadyKit/Tests/**"
  - "RunReady/Features/Today/**"
  - "RunReady/Features/Week/**"
  - "RunReady/Features/Onboarding/OnboardingViewModel.swift"
  - "RunReady/Navigation/AppRouter.swift"
  - "RunReady/Design/**"
  - "RunReady/Composition/**"
  - "RunReady/RunReadyApp.swift"
  - "RunReadyTests/**"
  - ".maestro/**"
requires_approval:
  - "Packages/RunReadyKit/Package.swift"
  - "project.yml"
prohibited:
  - "RunReadyWatch/**"
  - "RunReadyWatchUITests/**"
  - "RunReady/Features/Onboarding/OnboardingView.swift"
  - "RunReady/Features/Onboarding/PlanPreviewView.swift"
  - "RunReady/Features/Welcome/**"
  - "RunReady/Features/HealthAccess/**"
  - "RunReady/Features/Launch/**"
  - "RunReady/Navigation/DeepLink.swift"
  - "RunReady/RunReady.entitlements"
  - "Config/**"
  - "context/design/**"
```

Rules for every phase: no existing test may be removed, skipped or weakened. Existing call sites change only to pass a new argument or to list a new enum case in an exhaustive `switch`. A test file that would pass 400 lines gets no new tests; they go in a new file with its own `@Suite struct`. Run `xcodegen generate` before an app build in any phase that adds app or test files. Any defect a phase's checks expose in files of earlier phases is fixed in that phase, within scope.

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/WeekAvailabilityTests test` | A saved week shows its sessions by day with done marks, the edit label "Edit week" and the pause label |
| AC-2 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | `WeekReplanTests`: three runs, one completed (on a scheduled day, and on an unscheduled day), edit keeps past and completed sessions byte for byte and schedules at most two; today completed is not rescheduled; three requested with Monday missed and none done keeps Monday, schedules three and reads "0 of 3" |
| AC-3 | P2 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DataTests\.'` | `WeekPlanStoreTests`: an edited, paused and pending-check-in plan reloads equal from a new repository on the same store file |
| AC-4 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/EditWeekViewModelTests test` | Saving with no day shows "Pick at least one day.", with 3 runs on 2 days "Pick one more day, or plan 2 runs."; the repository records no save and the plan is unchanged; a failing save keeps the old plan and the answers |
| AC-5 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/WeekCheckInTests test` | After a rollover Today has `checkInDue`; answering with new days and count saves a plan whose sessions follow them, check-in answered, and the next Today load is not due |
| AC-6 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/WeekCheckInTests test` | Skip leaves the new week planned from last week's profile with check-in skipped, and the check-in is not due again; without an answer it is due again on the next load |
| AC-7 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayWeekRefreshTests test` | Today on a scheduled day; an edit that drops today's weekday is saved; the next Today load shows the unscheduled state; an edit that adds today shows a session. One continuous Demo session on the saved plan: onboarding, Today, finish run, rate, next day, recommendation with the wellbeing factor, edit week, Today shows the changed session |
| AC-8 | P1 | automated: `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` | `WeekPauseTests`: pause keeps the completed Monday and past days and clears the rest; after the boundary the rollover plans from the usual profile, not paused, check-in pending |
| AC-9 | P3 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/WeekAvailabilityTests test` | Two runs still requested and one future eligible day: Week's display has `unscheduledRuns == 1`, a shortfall message and one remaining session; three requested with Monday missed and none done reads "0 of 3 runs done" with Monday shown as missed; a paused week shows the paused state with no shortfall and no unscheduled run |

NFR-1: plan changes stay in the local store or in memory (Demo); nothing leaves the device and every fixture is synthetic. NFR-2 does not apply to the plan itself; Today's data-completeness path is unchanged, and a week read or save failure shows the plan-failure state with retry, never a readiness result.

## Phase 1: Domain plan week, replan, rollover and edits

Skill: tdd

Write each test first, see it fail, then add the minimum. Imports Foundation only.

#### Changes Required

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/CalendarWeek.swift`, `WeekCheckIn.swift` (new); `SavedTrainingPlan.swift`
**Intent**: D1. The plan knows its week, pause and check-in state.
**Contract**: `CalendarWeek.start(containing: LocalDay, calendar: Calendar) -> LocalDay`, `days(from start:, calendar:) -> [LocalDay]`. `enum WeekCheckIn: String, Sendable, Codable { case answered, pending, skipped }`. `SavedTrainingPlan.init(profile:plan:weekStart: LocalDay? = nil, isPaused: Bool = false, checkIn: WeekCheckIn = .answered)`; `resolvedWeekStart(calendar:) -> LocalDay?`.

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/PlanSketcher.swift`, `RemainingWeekPlanner.swift` (new)
**Intent**: D2. One spreading rule and one template for onboarding and replans.
**Contract**: `PlanSketcher` exposes `static func spread(_ count: Int, over eligible: [Int]) -> [Int]` and `static func session(goal:isLong:day:) -> PlannedWorkout`; `sketch` output unchanged. `RemainingWeekPlanner.replan(profile:existing: WeeklyPlan, weekStart:, today:, completedDays: Set<LocalDay>, calendar:) -> WeeklyPlan` and `pause(existing:weekStart:today:completedDays:calendar:) -> WeeklyPlan`, as in D2.

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/TrainingPlanRepository.swift`
**Intent**: D3, an edit is never overwritten.
**Contract**: add the requirement `func save(_ plan: SavedTrainingPlan, ifStoredIs expected: SavedTrainingPlan) async throws(PersistenceError) -> Bool` and a protocol-extension default (load, compare, save). Every existing conformer (`LiveTrainingPlanRepository`, `DemoTrainingPlanRepository`, `DemoFailingTrainingPlanRepository`, `UnimplementedTrainingPlanRepository`, `FakeTrainingPlanRepository` in `SaveOnboardingPlanTests.swift:41`, `FakeGateRepository`, `FakeTrainingPlanRepository` in `OnboardingViewModelTests.swift:11`, `CountingLiveTrainingPlanRepository`, `PendingTrainingPlanRepository`) takes the default and is not edited in this phase.

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/CurrentWeekSource.swift`, `CurrentWeek.swift`, `PrepareCurrentWeek.swift`, `EditWeekAvailability.swift`, `PauseWeek.swift`, `SkipWeekCheckIn.swift` (new)
**Intent**: D3, D4.
**Contract**: `struct CurrentWeek: Sendable, Equatable { plan: SavedTrainingPlan; wroteRollover: Bool }`. `protocol CurrentWeekSource: Sendable { func currentWeek() async throws(DomainError) -> CurrentWeek? }`. `PrepareCurrentWeek(clock:repository:completedRuns:)` conforms; load failure `.planLoadFailed`, save failure `.planSaveFailed`; it saves through `save(_:ifStoredIs:)` and, on `false`, reloads and returns the stored plan; with a completed-runs read failure it returns the unsaved new week with `checkIn` pending and `wroteRollover` false; its internal `resolve()` also reports whether the week was persisted, and edit, pause and skip throw `.planLoadFailed` when it was not. `EditWeekAvailability(clock:repository:completedRuns:)`, `callAsFunction(profile: OnboardingProfile) async throws(DomainError) -> SavedTrainingPlan` (no plan: `.noTrainingPlan`). `PauseWeek` and `SkipWeekCheckIn` the same shape without a profile. All save through `TrainingPlanRepository.save` once.

**File**: `Packages/RunReadyKit/Sources/Domain/Plan/WeekProgress.swift`
**Intent**: D5.
**Contract**: add `static func make(saved: SavedTrainingPlan, completedDays: Set<LocalDay>, calendar: Calendar) -> WeekProgress`; the existing `make(plan:completedDays:calendar:)` is unchanged.

**File**: `Packages/RunReadyKit/Tests/DomainTests/WeekFakes.swift`, `WeekReplanTests.swift`, `WeekPauseTests.swift`, `CurrentWeekTests.swift`, `WeekEditTests.swift` (new). Existing test files are not edited.
**Intent**: The failing tests first, with `TestClock`, a fake plan repository that can fail saves and loads, records save calls and can change the stored plan between a load and a save, and the existing `FakeWorkoutLedger`.
**Contract**: AC-2 (one of three done, on a scheduled day and on an unscheduled day; at most two scheduled; past and completed sessions unchanged; today completed not rescheduled; today without a run eligible), count at or below done (nothing scheduled, shortfall 0), shortfall of one with one eligible day, race-training long run last, AC-8 (pause, then boundary), week boundary in a Monday-first and a Sunday-first calendar and across a time-zone offset, several missed weeks, stored week later than today unchanged with no save, legacy plan without start and sessions, rollover counting a run done earlier in the new week, check-in pending after rollover, answered after edit, skipped after skip, edit of a paused week unpauses, ledger failure fails edit and pause and leaves rollover working, failed save throws `.planSaveFailed` and the repository keeps the old plan, new `WeekProgress.make` counts (S-33 "1 of 3"; planned is the requested runs and never less than done; three requested with Monday missed and none done reads "0 of 3" and the missed session stays listed; paused shows no shortfall), an edit saved between the rollover's read and its save is not overwritten and the rollover returns the edited plan, the default `save(_:ifStoredIs:)` saves only when the stored plan equals the expected one, a completed-runs read failure at rollover returns the new week with `checkIn` pending, writes nothing and succeeds on the next call, and skip fails closed on it.

#### Automated Verification

- The Domain tests pass with `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'`.
- The Swift package tests pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- No test file was deleted: `sh -c '! git diff --diff-filter=D --name-only 20d1e0469da4de6080fc6d122988133c84293a5e -- Packages/RunReadyKit/Tests RunReadyTests .maestro | grep .'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.

## Phase 2: Payload v2, current-week key and Demo week fixtures

Skill: implement

#### Changes Required

**File**: `Packages/RunReadyKit/Sources/Data/Persistence/TrainingPlanRecord.swift`
**Intent**: Persist the week state without a SwiftData schema change.
**Contract**: `PlanPayload.currentVersion = 2`; new optional fields `weekStart: LocalDay?`, `paused: Bool?`, `checkIn: WeekCheckIn?`. Decoding accepts versions 1 and 2 (missing fields give `nil`, false, `.answered`); any other version still fails. Encoding always writes version 2.

**File**: `Packages/RunReadyKit/Sources/Data/Persistence/LiveTrainingPlanRepository.swift`
**Intent**: D3, one-transaction compare-and-save.
**Contract**: override `save(_:ifStoredIs:)`: inside one `context.transaction` fetch the record, decode it, return `false` without writing when it differs from `expected`, else replace it as `save` does; failure rolls back and throws `.saveFailed`.

**File**: `Packages/RunReadyKit/Sources/Data/Dependencies/CurrentWeekSourceKey.swift` (new)
**Intent**: D6.
**Contract**: `currentWeekSource` with `liveValue` `PrepareCurrentWeek(clock: appClock, repository: trainingPlanRepository, completedRuns: workoutLedgerRepository)` resolved like `PlannedWorkoutSourceKey`, and `testValue` a source that returns `nil` (`CurrentWeek?`).

**File**: `Packages/RunReadyKit/Sources/DemoData/DemoTrainingPlanRepository.swift`, `DemoClock.swift`, `DemoFixtureWorkoutSource.swift`
**Intent**: D3, D8, D9.
**Contract**: `DemoTrainingPlanRepository` overrides `save(_:ifStoredIs:)` (one actor call). `DemoClock.calendar.firstWeekday = 2`. `DemoFixtureWorkoutSource.init(fixture:plans: (any TrainingPlanRepository)? = nil)`: with a saved plan, `workout(for:)`, `nextWorkout(after:)` and `hasPlan()` answer from it as `SavedPlanWorkoutSource` does; without one, as today.

**File**: `Packages/RunReadyKit/Sources/DemoData/DemoFixture.swift`, `DemoSession.swift`, `DemoRecoveryHistory.swift`, `DemoRecoveryInputsRepository.swift`
**Intent**: D8, D9.
**Contract**: `DemoRecoveryInputsRepository.init(fixture:ratings:plans: ... = nil)` replaces the planned workout of the inputs with the saved plan's session for the day when there is one, else keeps the fixture workout. Cases `weekInProgress`, `weekShortfall`, `weekPaused`, `newWeek`, each with keep inputs: the exhaustive switches at `DemoRecoveryHistory.swift:53` and `DemoRecoveryInputsRepository.swift:19` list them; `DemoSession.swift:34` and `:54` have `default` arms; `DemoCompositionTests.swift:42` is a wildcard switch and is not edited. `DemoSession.weekSeed` and `initialPlan` as in D8; their ledgers hold Monday's run as not ratable with a detection start before it (`weekShortfall` stores shortfall 1 as described in D8); `seedPlan` is unchanged for every fixture.

**File**: `Packages/RunReadyKit/Tests/DataTests/WeekPlanStoreTests.swift`, `Tests/DemoDataTests/DemoWeekFixturesTests.swift` (new)
**Intent**: AC-3, the existing-store guarantee and the Demo fixtures.
**Contract**: AC-3 (edited, paused and pending plans reload equal through a new `LiveTrainingPlanRepository` on the same URL). A store written the way RUN-12 left it (the three entities, a version 1 payload encoded from the RUN-12 field set, two ledger rows, one rated) opens, loads its plan equal to the original with `checkIn` answered and no stored start, keeps both ledger rows and the rating, then takes an edited version 2 plan and still returns both rows. Unknown version 3 fails with `.loadFailed`. Demo: each new fixture's `initialPlan`, `PrepareCurrentWeek` over it rolls over only for `newWeek` (pending), `weekShortfall` has shortfall 1, `weekPaused` is paused, and six `advanceDay()` from `weekInProgress` (Monday-first) roll the week over. D9: `DemoFixtureWorkoutSource` and `DemoRecoveryInputsRepository` with `plans` give the saved session for the day once a plan is saved and the fixture workout while none is; the Demo calendar is Monday-first. Compare-and-save on `LiveTrainingPlanRepository` and `DemoTrainingPlanRepository`: stored plan equal to the expected one is replaced and returns `true`; a different one (an edit saved meanwhile) is kept, returns `false`, and a failed save keeps the old plan (Live in `WeekPlanStoreTests`, Demo in `DemoWeekFixturesTests`).

#### Automated Verification

- The Data tests pass with `xcrun swift test --package-path Packages/RunReadyKit --filter '^DataTests\.'`.
- The Demo tests pass with `xcrun swift test --package-path Packages/RunReadyKit --filter '^DemoDataTests\.'`.
- The Swift package tests pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- No test file was deleted: `sh -c '! git diff --diff-filter=D --name-only 20d1e0469da4de6080fc6d122988133c84293a5e -- Packages/RunReadyKit/Tests RunReadyTests .maestro | grep .'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Phase 3: View models, router sheet and composition

Skill: implement

#### Changes Required

**File**: `RunReady/Features/Week/EditWeekViewModel.swift` (new); `RunReady/Features/Onboarding/OnboardingViewModel.swift` (`correction(for:)` from `private` to internal only)
**Intent**: Edit week (S-19, S-31, S-32) and the check-in (S-35) in one view model.
**Contract**: `@Observable final class EditWeekViewModel`, `enum Mode { case edit, checkIn }`, `init(mode:onFinished:onCancel:)`. `State`: `loading`, `editing(correction: String?)`, `saving`, `saveFailed(message:)`, `failed(message:)`. `load()` runs `PrepareCurrentWeek` and prefills `workoutsPerWeek` and `selectedWeekdays` from the profile, plus the done note (edit) or "These are last week’s answers. Change what’s different." (check-in). `setWorkoutsPerWeek`, `toggleWeekday` update the correction live; `canSave`. `save()` validates through `OnboardingProfile` (invalid: correction, no repository call), then `EditWeekAvailability`, then `onFinished`; failure sets "That didn’t save. Try again." and keeps the answers. `skip()` (check-in) runs `SkipWeekCheckIn`. Labels: "Edit this week"/"What works this week?", "How many runs?", "Which days work?", "Save changes"/"Plan my week", "Cancel"/"Skip, keep last week’s".

**File**: `RunReady/Features/Week/WeekViewModel.swift`, `WeekViewModel+Display.swift` (new)
**Intent**: Week actions and the new states, with no change to `State`'s cases.
**Contract**: `init(isDemo:onPlanChanged: @escaping () -> Void = {})`. `load()` runs `PrepareCurrentWeek` from its own dependencies, with a generation guard like Today, and calls `onPlanChanged` when its rollover wrote. `WeekDisplay` gains `isPaused`, `unscheduledRuns`, `checkInDue`; paused title "Week paused" and subtitle as in Technical Assumptions; progress from the new `WeekProgress.make` (requested runs, missed past sessions shown as missed and not counted into the total); a paused week shows its paused state and no shortfall or unscheduled run; a done row "Run" for a completed day without a session. `pause() async` runs `PauseWeek`, reloads and calls `onPlanChanged`; failure sets `actionError`. Labels "Edit week", "Pause week". The shortfall message stays `OnboardingViewModel.shortfallMessage`.

**File**: `RunReady/Features/Today/TodayViewModel.swift`, `TodayViewModel+Completed.swift`
**Intent**: D6.
**Contract**: `@Dependency(\.currentWeekSource)`; `init(isDemo:demoActions:onPlanChanged: @escaping () -> Void = {})` (existing call sites unchanged); `load()` calls the source before `ResolveTodaySession`, inside the generation guard, and an error gives `Self.state(for: error)`; `onPlanChanged` runs when `wroteRollover` is true. New `showsEditWeek`, `checkInDue`, `editWeekLabel` "Edit week". Completed progress uses the new `WeekProgress.make`. No new trigger and no load in `init`.

**File**: `RunReady/Navigation/AppRouter.swift`
**Intent**: D7.
**Contract**: `enum Sheet: String, Hashable, Codable, Identifiable { case editWeek, weekCheckIn }`, `private(set) var sheet: Sheet?`, `present(_:)`, `dismissSheet()`; `apply(_:)` and `finishOnboarding()` clear it. No existing switch is over a new type.

**File**: `RunReady/Composition/DemoDependencies.swift`, `LiveDependencies.swift`, `DemoRoot.swift`
**Intent**: Composition.
**Contract**: `DemoRoot` and `DemoDependencies.apply` use `initialPlan`; `apply` sets `currentWeekSource` to `PrepareCurrentWeek` over the session clock, the Demo repository and the session ledger, and, for a fixture without a seed, `DemoFixtureWorkoutSource(fixture:plans: repository)` (D9) and `DemoRecoveryInputsRepository(fixture:ratings:plans: repository)` (the seeded branch keeps `SavedPlanWorkoutSource`). New factories `editWeekViewModel(mode:onFinished:onCancel:)` (live) and `editWeekViewModel(mode:repository:session:onFinished:onCancel:)` (Demo). The existing factories `weekViewModel` and `todayViewModel` (live and Demo, `LiveDependencies.swift:7,17`, `DemoDependencies.swift:31,84`) gain `onPlanChanged: @escaping () -> Void = {}`, so `RunReadyApp.swift:52,53,60,63` and the previews at `TodayView.swift:35,41`, `WeekView.swift:142` compile unchanged until P4. `LiveDependencies` imports no DemoData.

**File**: `RunReadyTests/WeekAvailabilityTests.swift`, `EditWeekViewModelTests.swift`, `WeekCheckInTests.swift`, `TodayWeekRefreshTests.swift`, `AppRouterSheetTests.swift`, `WeekTestFakes.swift` (new)
**Intent**: View-model tests that can fail.
**Contract**: `@Suite struct` each, Monday-first fixed clock. AC-1, AC-9, pause display and failure, unscheduled done row (`WeekAvailabilityTests`); AC-4, prefill, done note, live correction, `canSave`, AC-2 through the view model (`EditWeekViewModelTests`); AC-5, AC-6 (`WeekCheckInTests`); AC-7, `showsEditWeek` with a plan week, Today load failing on a rollover save error, no `checkInDue` or link with the test-value source, `onPlanChanged` called only when a rollover wrote, and one continuous Demo session built from the Demo factories: onboarding on `keep`, Today, finish run, rate, next day, recommendation with the wellbeing factor, edit week, Today shows the changed session (`TodayWeekRefreshTests`); present, ignore-while-shown, dismiss, cleared by `apply` (`AppRouterSheetTests`). Demo factories reach `weekInProgress` and `newWeek` with no live repository call. Existing Demo tests (`DemoCompositionTests.swift:30` among them) pass unedited.

#### Automated Verification

- The project regenerates with `xcodegen generate`.
- The Week tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/WeekAvailabilityTests test`.
- The edit tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/EditWeekViewModelTests test`.
- The check-in tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/WeekCheckInTests test`.
- The refresh tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayWeekRefreshTests test`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- The Swift package tests pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- The live composition has no Demo code: `sh -c '! grep -n "import DemoData" RunReady/Composition/LiveDependencies.swift'`.
- No test file was deleted: `sh -c '! git diff --diff-filter=D --name-only 20d1e0469da4de6080fc6d122988133c84293a5e -- Packages/RunReadyKit/Tests RunReadyTests .maestro | grep .'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Phase 4: Views, app wiring, Maestro and frame check

Skill: implement

Build the views, then launch every state in the simulator and compare it with its frame in light, dark and at `accessibility-extra-extra-extra-large`. Any defect this exposes in files of P1 to P3 is fixed here, within scope.

#### Changes Required

**File**: `RunReady/Features/Week/EditWeekView.swift` (new)
**Intent**: S-19, S-31, S-32, S-35 in the neutral theme.
**Contract**: Runs 1 to 7 and weekdays (calendar order, Calendar numbering for identifiers) as compact `DesignChoiceStyle` choices of at least 44 pt; the correction and save error in `DesignNotice`; the primary button disabled while `canSave` is false; secondary Cancel or Skip. Title and texts that can wrap use `.fixedSize(horizontal: false, vertical: true)`; at accessibility sizes the content scrolls and the seven choices wrap into rows. One `#Preview` per state on DemoData.

**File**: `RunReady/Features/Week/WeekView.swift`
**Intent**: S-18, S-33, S-34.
**Contract**: "Edit week" (primary) and "Pause week" (secondary) side by side, stacked at accessibility sizes, Pause hidden when paused; paused title and subtitle; the done "Run" row; the action error notice; `.onChange(of: planRevision)` reloads; `.onChange(of: checkInDue)` calls `onCheckInDue`. Init gains `planRevision: Int = 0`, `onEditWeek`, `onCheckInDue` with empty defaults, so existing previews compile. Previews for paused and shortfall.

**File**: `RunReady/Features/Today/TodayHeader.swift`, `TodayView.swift`
**Intent**: S-26.
**Contract**: An "Edit week" text link (underlined, `textSoft` on neutral, theme text on go/easy/rest) before the Demo badge when `showsEditWeek`, with a 44 pt target, stacked with the date at accessibility sizes. `TodayView` init gains `planRevision: Int = 0`, `onEditWeek`, `onCheckInDue` with empty defaults; `.onChange(of: planRevision)` calls `load()`; `.onChange(of: viewModel.checkInDue)` presents.

**File**: `RunReady/RunReadyApp.swift`
**Intent**: D7 wiring.
**Contract**: Root `@State planRevision`. `mainTabs` passes the closures (`router.present(.editWeek)`, `router.present(.weekCheckIn)`, increment) and `onPlanChanged: { planRevision += 1 }` to the Today and Week factories, and shows `.fullScreenCover(item:)` on `router.sheet` with `EditWeekView` from the live or Demo factory for the current mode; `onFinished` dismisses and increments; the check-in cover has `.interactiveDismissDisabled()`.

**File**: `RunReady/Composition/A11yID.swift`
**Intent**: Add only: `Today.editWeek`; `Week.editWeek`, `pauseWeek`, `paused`, `actionError`, `unplannedRun(_ offset:)`; `EditWeek.title`, `note`, `correction`, `saveError`, `save`, `cancel`, `skip`, `runs(_:)`, `weekday(_:)`.

**File**: `RunReadyTests/A11yIDWeekTests.swift` (new); `.maestro/flows/week-edit-demo.yaml`, `.maestro/flows/week-checkin-demo.yaml`, `.maestro/capture/week-states.yaml`, `.maestro/capture-ax/week-states-ax.yaml` (new)
**Intent**: Raw identifier strings, the Demo loops and the captures.
**Contract**: Demo calendar is Monday-first, so rows and chips run Monday to Sunday as in the frames. Edit flow on `weekInProgress`: Today "Edit week", clear the days (S-31 text), 3 runs on two days (S-32 text), a valid edit without Tuesday, Save; Today shows "No run planned today" (AC-7); Week tab, Pause week, "Week paused". Check-in flow on `newWeek`: the check-in opens, Skip, Today loads; relaunch, change days, "Plan my week", Week shows them. Captures: S-26, S-18 (`weekInProgress`), S-19, S-31, S-32 (by interaction), S-33 (`weekShortfall`), S-34 (`weekPaused`), S-35 (`newWeek`) in light and dark; S-18, S-19 and S-35 at the largest text size.

#### Automated Verification

- The project regenerates with `xcodegen generate`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- The Swift package tests pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- No existing identifier was removed or renamed: `sh -c '! git diff --unified=0 20d1e0469da4de6080fc6d122988133c84293a5e -- RunReady/Composition/A11yID.swift | grep -qE "^-[^-]"'`.
- The Maestro flows pass with `maestro test .maestro/flows`, after the build above and `xcrun simctl install booted .build/DerivedData/Build/Products/Debug-iphonesimulator/RunReady.app`.
- The capture flows run in both appearances with `sh -c 'for m in light dark; do xcrun simctl ui booted appearance $m && maestro test -e MODE=$m -e SHOTS=.build/qa/run-11 .maestro/capture || exit 1; done'`.
- The capture flows run at the largest text size with `sh -c 'xcrun simctl ui booted content_size accessibility-extra-extra-extra-large && for m in light dark; do xcrun simctl ui booted appearance $m && maestro test -e MODE=$m -e SHOTS=.build/qa/run-11 .maestro/capture-ax || exit 1; done; xcrun simctl ui booted content_size large'`.
- No test file was deleted: `sh -c '! git diff --diff-filter=D --name-only 20d1e0469da4de6080fc6d122988133c84293a5e -- Packages/RunReadyKit/Tests RunReadyTests .maestro | grep .'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

#### Manual Verification

- AC-1, AC-9: the captures of S-18, S-26, S-33 and S-34 in light and dark match their frames in theme, layout and copy, apart from the differences listed under What We're NOT Doing (listed again in the handoff). The day order is no longer a difference.
- AC-4, AC-5: the captures of S-19, S-31, S-32 and S-35 in light and dark match their frames, with Save disabled under a correction.
- AC-1, AC-5: at the largest text size S-18, S-19 and S-35 show every choice, label and button in full, with nothing clipped or hidden behind the tab bar, and every tap target at least 44 pt.

## Testing Strategy

Domain logic is test-first (P1) with fakes and a fixed clock. The payload and the existing store are tested on real temporary SwiftData files (P2). View models are tested with Swift Testing and dependency overrides (P3). Maestro covers the Demo loops and the captures (P4).

## References

- `context/design/README.md`, `context/design/screens/SCREENS.md` (S-18, S-19, S-26, S-31 to S-35)
- `context/changes/run-11-weekly-availability-edits-adapt-the-remaining-plan/handoff/requirements.md`
- `context/tech/architecture.md`

## Progress

### Phase 1: Domain plan week, replan, rollover and edits

#### Automated

- [x] 1.1 Pass the Domain tests — d7b5dcc
- [x] 1.2 Pass the Swift package tests — d7b5dcc
- [x] 1.3 Delete no test file — d7b5dcc
- [x] 1.4 Pass lint and format — d7b5dcc
- [x] 1.5 Pass the whole app test target — d7b5dcc

### Phase 2: Payload v2, current-week key and Demo week fixtures

#### Automated

- [x] 2.1 Pass the Data tests — f6122ce
- [x] 2.2 Pass the Demo tests — f6122ce
- [x] 2.3 Pass the Swift package tests — f6122ce
- [x] 2.4 Pass the whole app test target — f6122ce
- [x] 2.5 Delete no test file — f6122ce
- [x] 2.6 Pass lint and format — f6122ce

### Phase 3: View models, router sheet and composition

#### Automated

- [x] 3.1 Regenerate the project — 3d5d3fc
- [x] 3.2 Pass the Week tests — 3d5d3fc
- [x] 3.3 Pass the edit tests — 3d5d3fc
- [x] 3.4 Pass the check-in tests — 3d5d3fc
- [x] 3.5 Pass the refresh tests — 3d5d3fc
- [x] 3.6 Pass the whole app test target — 3d5d3fc
- [x] 3.7 Pass the Swift package tests — 3d5d3fc
- [x] 3.8 Keep Demo code out of the live composition — 3d5d3fc
- [x] 3.9 Delete no test file — 3d5d3fc
- [x] 3.10 Pass lint and format — 3d5d3fc

### Phase 4: Views, app wiring, Maestro and frame check

#### Automated

- [x] 4.1 Regenerate the project — 76cf484
- [x] 4.2 Pass the whole app test target — 76cf484
- [x] 4.3 Pass the Swift package tests — 76cf484
- [x] 4.4 Keep every existing accessibility identifier — 76cf484
- [x] 4.5 Pass the Maestro flows — 76cf484
- [x] 4.6 Run the capture flows in light and dark — 76cf484
- [x] 4.7 Run the capture flows at the largest text size — 76cf484
- [x] 4.8 Delete no test file — 76cf484
- [x] 4.9 Pass lint and format — 76cf484

#### Manual

- [ ] 4.10 AC-1, AC-9: compare S-18, S-26, S-33 and S-34 with their frames
- [ ] 4.11 AC-4, AC-5: compare S-19, S-31, S-32 and S-35 with their frames
- [ ] 4.12 AC-1, AC-5: confirm S-18, S-19 and S-35 at the largest text size
