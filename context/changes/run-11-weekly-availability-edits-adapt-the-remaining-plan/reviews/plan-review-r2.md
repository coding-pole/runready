<!-- PLAN-REVIEW-REPORT -->
# Plan review r2: weekly availability edits adapt the remaining plan

- **Plan**: context/changes/run-11-weekly-availability-edits-adapt-the-remaining-plan/plan.md
- **Plan sha256**: sha256:4d1390206499f240e33b57810795032b2b7cf1489b140b8ba10ff46013f12e74
- **Plan revision**: 2
- **Review round**: r2
- **Requirements sha256**: sha256:4e3b0534fbb6d169813dd8098a95b06752ae19ca69c19a9d0c70c6949851eb3e
- **Base**: 20d1e0469da4de6080fc6d122988133c84293a5e
- **Previous review**: reviews/plan-review-r1.md
- **Attempt**: plan-review-plan-review-a2
- **Mode**: Deep
- **Date**: 2026-12-16
- **Verdict**: SOUND
- **Findings**: 0 critical 0 warnings 2 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | All nine ACs map to a phase and a runnable check. D9 makes Demo Today follow the saved plan, so AC-7 holds on one continuous Demo session. D5 gives "0 of 3" for a missed Monday. |
| Lean Execution | PASS | Four phases, each tied to an AC. The compare-and-save and D9 are the only additions since r1 and both answer the rejection note. |
| Architectural Fitness | PASS | Domain stays Foundation-only. The new key follows `PlannedWorkoutSourceKey.swift`. No SwiftData entity change. The sheet lives in `AppRouter`. |
| Blind Spots | PASS | Two observations only: the atomicity of the compare-and-save is not asserted by a test that the default would fail (F7), and an unsaved rollover can leave a check-in that cannot be skipped (F8). |
| Plan Completeness | PASS | Files, contracts and commands are present. `onPlanChanged` and `plans` carry defaults, so each phase builds alone. |

## Grounding

Grounding: 11/11 paths ✓, 9/9 symbols ✓, brief↔plan ✓

Checked at the base: `DemoClock.swift`, `DemoSession.swift`, `DemoFixtureWorkoutSource.swift`, `DemoTrainingPlanRepository.swift`, `LiveTrainingPlanRepository.swift`, `TrainingPlanRepository.swift`, `WeekProgress.swift`, `WeekViewModel.swift`, `TodayViewModel.swift`, `DemoDependencies.swift`, `PlannedWorkoutSourceKey.swift`. Nine new files are new by design (M11).

Checks asked for this round:

1. Each phase alone: P1 adds Domain types, defaulted `init` arguments and a protocol requirement with an extension default, so every listed conformer (Live, Demo, Demo failing, Unimplemented, the five test fakes, `CountingLiveTrainingPlanRepository`, `PendingTrainingPlanRepository`) compiles unedited; `SavedTrainingPlan` and `WeeklyPlan` are already `Equatable` (`SavedTrainingPlan.swift:3`, `WeeklyPlan.swift:3`), which the default needs. P2 adds `DemoFixture` cases; the exhaustive switches at `DemoRecoveryHistory.swift:53` and `DemoRecoveryInputsRepository.swift:19` are named, `DemoSession.swift:34,54` have `default`, and `DemoTrainingPlanRepositoryTests.swift:34` and `DemoSessionTests.swift:111` hold because `plans` defaults to `nil` and the new fixtures seed no plan. P3 compiles because `onPlanChanged` has a default on both view models and both factory pairs, so `RunReadyApp.swift:52,53,60,63` and the previews stay valid until P4.
2. Rollover loop: Today's rollover write calls `onPlanChanged`, `planRevision` increments, `TodayView` and `WeekView` reload. The reload reads a plan of the current week, writes nothing and reports `wroteRollover == false`, so it stops. An unsaved rollover (ledger unreadable) and a lost compare-and-save never report a write, so they never call `onPlanChanged`. `.onChange(of:)` does not fire at launch, so the launch load is not doubled except by one redundant reload after a rollover write, which the generation guard (`TodayViewModel.swift:90-92,117`) makes safe.
3. Default of `save(_:ifStoredIs:)`: a protocol-extension default for a requirement is dispatched dynamically, so the P2 overrides on `LiveTrainingPlanRepository` and `DemoTrainingPlanRepository` are the ones called. The default stays in use only for test fakes, the failing Demo repository and `UnimplementedTrainingPlanRepository`, none of which is a live store. Residual risk in F7.
4. Monday-first Demo: `DemoSession.plan(for:)` puts sessions on Monday, Tuesday and Saturday, all inside one week in both Sunday-first and Monday-first calendars, so `DemoSessionTests` (3 sessions, 2 of 3, next is long) holds. `TodayIngestionTests.swift:139-141` reads "2 of 3" and `weekdaySymbols[6]`, a Sunday-first array independent of `firstWeekday`; the Saturday check at `DemoSessionTests.swift:105` uses `weekday(in:) == 7`, also independent. Tests that need Monday-first set `firstWeekday = 2` themselves (`WeekViewModelTests.swift:14`). `onboarding-demo.yaml` selects weekdays by Calendar number, so it is unaffected. Holds.
5. Demo composition: `DemoDependencies.weekViewModel` already sets clock, repository and ledger (`DemoDependencies.swift:84-93`), so the Week rollover over the Demo store reads the session ledger.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No (UI) criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | No manual mappings |
| M5 | pass | Every File path inside scope |
| M6 | pass | Step IDs stable against plan-history/plan-r1.md |
| M7 | pass | Pins match the snapshot |
| M8 | pass | Every step has a runnable check |
| M9 | pass | plan-brief.md exists |
| M10 | pass | Exclusions carried over |
| M11 | advisory | Nine listed paths are new files by design, none is a wrong path |
| M12 | pass | NFR-1 and NFR-2 cited |

## UI QA States

No ui-qa rows: every AC is `(verify: test)` and none is marked (UI).

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F1 | r1 | resolved | D9 and P2/P3: Demo sources take `plans:` and answer from the saved plan once one exists; the continuous Demo session test is in the AC-7 row and in P3's `TodayWeekRefreshTests`. `DemoCompositionTests.swift:30` and the allCases tests hold. |
| F2 | r1 | resolved | D5: planned is the requested runs, never less than done; missed Monday reads "0 of 3"; paused shows no shortfall. AC-2 and AC-9 rows and P1/P3 contracts test it. Existing assertions hold (`TodayIngestionTests.swift:139`, `WeekViewModelTests.swift:112`). |
| F3 | r1 | resolved | D8 and P2: `DemoClock.calendar.firstWeekday = 2`; checked above that no existing assertion changes, with the revert path stated. |
| F4 | r1 | resolved | D3: rollover uses `save(_:ifStoredIs:)`, one transaction in Live and one actor call in Demo; a lost compare reloads. Tested in P1 and P2. The residual test-strength point is F7. |
| F5 | r1 | resolved | D3 and D4: an unreadable ledger returns the unsaved week with `checkIn` pending and retries on the next load; edit, pause and skip fail closed. Tested in P1. The residual point is F8. |
| F6 | r1 | resolved | D6, D7, P3: `onPlanChanged` has a no-op default on both view models and both factories; Week reloads after a rollover it wrote. |

## Findings

### F7 — Compare-and-save atomicity is not distinguishable from the default by the planned tests

- **Severity**: OBSERVATION
- **Impact**: LOW. The behaviour is right if the overrides are written as planned; the tests would not notice if an override silently fell back to the default.
- **Dimension**: Blind Spots
- **Location**: Phase 2 (P2), Live and Demo compare-and-save tests
- **Detail**: The P2 tests save a plan, change it, and call `save(_:ifStoredIs:)` one after the other. The extension default (load, compare, save) passes them too. In Swift an override with a slightly different signature (for example a different thrown error type) satisfies the requirement through the default without any error, so a typo would keep a non-atomic save in the live store. Only the rollover-versus-edit race the plan set out to close would be left open.
- **Fix**: Add one test per store that runs several concurrent `save(_:ifStoredIs:)` calls with the same expected plan and asserts exactly one returns `true`. For the Demo actor this fails with the default, because the default awaits twice.
- **Decision**: PENDING

### F8 — An unsaved rollover can open a check-in that cannot be skipped

- **Severity**: OBSERVATION
- **Impact**: LOW. It needs a persistently unreadable ledger, which also breaks other Today paths.
- **Dimension**: Blind Spots
- **Location**: Phase 3 (P3), `PrepareCurrentWeek`, `EditWeekViewModel.skip()`, check-in cover
- **Detail**: When completed runs cannot be read, the rollover returns the new week with `checkIn` pending and `wroteRollover == false`, so Today sets `checkInDue` and presents the full-screen check-in, which has no swipe-away and no Cancel. "Skip" and "Plan my week" both fail closed with `.planLoadFailed`, so the runner sees "That didn’t save. Try again." and can only retry or relaunch.
- **Fix**: Set `checkInDue` only when the rollover was persisted, or let the check-in cover offer a dismiss that saves nothing and reopens on the next load.
- **Decision**: PENDING
