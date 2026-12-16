<!-- PLAN-REVIEW-REPORT -->
# Plan review r1: weekly availability edits adapt the remaining plan

- **Plan**: context/changes/run-11-weekly-availability-edits-adapt-the-remaining-plan/plan.md
- **Plan sha256**: sha256:59efebe54a3e48e26dcea415aef5ff08a5ec1dcee55dc4aaa7b1303dafe4c9bb
- **Plan revision**: 1
- **Review round**: r1
- **Requirements sha256**: sha256:4e3b0534fbb6d169813dd8098a95b06752ae19ca69c19a9d0c70c6949851eb3e
- **Base**: 20d1e0469da4de6080fc6d122988133c84293a5e
- **Previous review**: none
- **Attempt**: plan-review-plan-review-a1
- **Mode**: Deep
- **Date**: 2026-12-16
- **Verdict**: REVISE
- **Findings**: 0 critical 2 warnings 4 observations
- **Blocking**: F1, F2

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | WARNING | AC-7 holds for saved-plan sources, but in Demo Mode after onboarding Today keeps its fixture session (F1). Week progress can overstate the planned runs (F2). |
| Lean Execution | PASS | Four phases, each tied to an AC. No scope beyond the snapshot. |
| Architectural Fitness | PASS | Domain stays Foundation-only. New dependency key follows `PlannedWorkoutSourceKey`. No SwiftData entity change. |
| Blind Spots | PASS | Only observations: rollover and edit are not serialized (F4). Rollover ignores a ledger failure (F5). Frames are Monday-first, Demo is Sunday-first (F3). |
| Plan Completeness | PASS | Files, contracts and runnable commands present. `weekViewModel` default argument unstated (F6). |

## Grounding

Grounding: 12/12 paths ✓, 8/8 symbols ✓, brief↔plan ✓

Checked at the base: `PlanSketcher.swift`, `WeekProgress.swift`, `SavedTrainingPlan.swift`, `TrainingPlanRecord.swift`, `DemoClock.swift`, `DemoSession.swift`, `DemoFixture.swift`, `DemoDependencies.swift`, `DemoRoot.swift`, `WeekViewModel.swift`, `TodayViewModel.swift`, `SavedPlanWorkoutSource.swift`. Nine new files are new by design (M11).

Seven checks asked for beyond the skill:

1. Each phase alone: P1 only adds Domain types and defaulted init arguments, so it compiles and the app target is unaffected. P2 adds `DemoFixture` cases; the exhaustive switches the plan names (`DemoRecoveryHistory.swift:53`, `DemoRecoveryInputsRepository.swift:19`) are covered, and `DemoTrainingPlanRepositoryTests.swift:34` is parameterized over `allCases` and still holds. P3 compiles if `weekViewModel(... onPlanChanged:)` has a default, because `RunReadyApp.swift:53,63` changes only in P4 (F6).
2. Week boundary: the plan uses `firstWeekday` like `PlanSketcher.swift:8` and `WeekProgress.swift:21`, so it is consistent. The Demo calendar is Sunday-first (`DemoClock.swift`) while S-18, S-19, S-33 are Monday-first (F3).
3. Rollover: Today (`load`, midnight, foreground) and Week both call it; concurrent rollovers write the same plan. An in-flight rollover can overwrite an edit saved at the same moment (F4).
4. Completed and past days: replan keeps sessions before today and sessions on completed days; edit and pause fail closed when the ledger cannot be read. Rollover does not (F5).
5. Version 2 reads version 1: `Optional` fields decode to nil, missing `checkIn` gives answered, and P2 tests a RUN-12-shaped store. Holds.
6. AC tests that could not fail: AC-1 is checked on view-model labels only, the view comes in P4 (covered by Maestro). No AC test is vacuous.
7. Demo edit reaching Today: not on one continuous Demo session (F1).

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No (UI) criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | No manual mappings |
| M5 | pass | Every File path inside scope |
| M6 | skipped | First review round |
| M7 | pass | Pins match the snapshot |
| M8 | pass | Every step has a runnable check |
| M9 | pass | plan-brief.md exists |
| M10 | pass | Exclusions carried over |
| M11 | advisory | Nine listed paths are new files by design, none is a wrong path |
| M12 | pass | NFR-1 and NFR-2 cited |

## UI QA States

No ui-qa rows: every AC is `(verify: test)` and none is marked (UI).

## Prior Findings

First round: no earlier findings.

## Findings

### F1 — Demo Mode edit does not change Today on a continuous session
- **Severity**: WARNING
- **Impact**: MEDIUM, decide before implementation whether Demo composition must route Today through the saved plan
- **Dimension**: End-State Alignment
- **Location**: Technical Assumptions (last bullet), D8, Phase 2 and Phase 3 composition
- **AC**: AC-7
- **Detail**: After "Try Demo" onboarding the fixture is `keep`, and `DemoDependencies.swift:18-21` sets `DemoFixtureWorkoutSource` because `seedPlan` is nil (`DemoCompositionTests.swift:30` pins it). The plan accepts that a Demo edit there "changes Week but not Today". Even with a saved-plan source, the recommendation card gets its session from `DemoRecoveryInputsRepository.swift:30-33` (`DemoRecoveryHistory.inputs(...).plannedWorkout`), not from the saved plan. AC-7 is tested only with a saved-plan source, so the tests pass while the Demo does not show the edit. The RUN-16 journey (setup, Today, completed run, rating, next-day recommendation, week change) runs on one Demo session and needs the edit to show on Today. The four new fixtures use the saved plan for the scheduled or unscheduled decision only.
- **Fix**: Fix A ⭐ Recommended: in Demo composition always use `SavedPlanWorkoutSource` over the shared Demo repository once a plan exists, and have `DemoRecoveryInputsRepository` take the planned workout from the saved plan for the day (fixture kind otherwise). Add a P3 test: onboard in Demo `keep`, edit to drop today, Today shows the unscheduled state. Fix B: keep the assumption, and ask the approver to confirm it is out of RUN-16's scope.
- **Decision**: PENDING

### F2 — Week progress counts missed past sessions as planned runs
- **Severity**: WARNING
- **Impact**: MEDIUM, wrong "N of M" figure the approver should settle before the formula is built
- **Dimension**: End-State Alignment
- **Location**: D2 and D5, Phase 1 `WeekProgress.make(saved:...)`
- **AC**: AC-2
- **Detail**: Replan keeps every session before today even when it was not completed, and schedules `max(0, runs - done)` new runs. D5 defines planned as done plus sessions not on a completed day plus shortfall, so the missed session counts. Example: 3 runs, Monday's session missed, edit on Tuesday gives Monday plus 3 new sessions, and Week reads "0 of 4 runs done" for a 3-run week. S-33 shows "1 of 3". AC-2 only requires leaving past days unchanged, not inflating the total.
- **Fix**: Define planned as `max(requested, ...)` bounded by the profile run count: done plus future sessions plus shortfall, ignoring missed past sessions, and add a test for a missed Monday.
- **Decision**: PENDING

### F3 — Demo captures are Sunday-first, the frames Monday-first
- **Severity**: OBSERVATION
- **Impact**: LOW, affects the manual frame comparison in 4.10 to 4.12 only
- **Dimension**: Blind Spots
- **Location**: What We're NOT Doing (Demo calendar), Phase 4 captures
- **Detail**: S-18, S-19 and S-33 draw Monday to Sunday and M T W T F S S. The Demo calendar starts on Sunday (`DemoClock.swift:5-11`), so rows and chips come out Sunday first. The plan keeps this on purpose but does not list it among the reported frame differences.
- **Fix**: Add the day order to the differences reported in the handoff, or capture with a Monday-first clock.
- **Decision**: PENDING

### F4 — Rollover and edit are read-modify-write without serialization
- **Severity**: OBSERVATION
- **Impact**: LOW, narrow timing window
- **Dimension**: Blind Spots
- **Location**: D3, D4, Technical Assumptions ("Two loads that roll over at the same time")
- **Detail**: The assumption covers two rollovers, not a rollover racing an edit. At midnight with the edit sheet open, Today's rollover (read old plan, save pending plan) can land after the edit's save and replace it with the old profile's plan.
- **Fix**: Re-check the stored week just before the rollover save, or skip the write when the plan is already current.
- **Decision**: PENDING

### F5 — Rollover treats an unreadable ledger as no completed runs
- **Severity**: OBSERVATION
- **Impact**: LOW, Skip keeps a wrong run count
- **Dimension**: Blind Spots
- **Location**: D4
- **Detail**: A rollover on a later weekday with a failed ledger read schedules runs as if none were done in the new week. Completed days are not dropped (no past sessions are created), but "Skip" keeps the over-scheduled plan and later loads return it unchanged.
- **Fix**: Leave `checkIn` pending when the ledger read failed, or document the effect.
- **Decision**: PENDING

### F6 — Week reload at midnight and the `weekViewModel` default
- **Severity**: OBSERVATION
- **Impact**: LOW
- **Dimension**: Plan Completeness
- **Location**: D6, D7, Phase 3 composition
- **Detail**: A rollover from Today does not raise `planRevision`, and Week loads only on appear (`WeekView.swift` `.task`), so Week can show the old week until it reappears. The factories `weekViewModel(... onPlanChanged:)` do not state a default, and `RunReadyApp.swift:53,63` still calls them without it at the end of P3.
- **Fix**: Bump `planRevision` after a rollover that wrote, and give `onPlanChanged` a default.
- **Decision**: PENDING
