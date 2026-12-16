<!-- IMPL-REVIEW-REPORT -->
- **Plan**: context/changes/run-11-weekly-availability-edits-adapt-the-remaining-plan/plan.md
- **Plan sha256**: sha256:4d1390206499f240e33b57810795032b2b7cf1489b140b8ba10ff46013f12e74
- **Head**: ba07b4b3892c473aeeb44af3000c1de1c611edbb
- **Base**: 20d1e0469da4de6080fc6d122988133c84293a5e
- **Code tree**: sha256:fd31ec8f048b21f9ad58eed7605150b9cf902ee6b1c8627361eded3801c64c70
- **Snapshot**: sha256:4e3b0534fbb6d169813dd8098a95b06752ae19ca69c19a9d0c70c6949851eb3e
- **PR**: #9
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4
- **Previous review**: reviews/impl-review-3b00ca2.md
- **Attempt**: impl-review-impl-review-a2
- **Date**: 2026-12-16
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 5 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-1 to AC-9 still hold at this head; the R1 repair adds tests and changes none of their assertions (see Evidence). |
| Plan Adherence | PASS | P1 to P4 planned files changed (M5); R1 touched only files of the same feature. |
| Scope Discipline | PASS | M4 passes. R1 did more than F1 (handoff items 2 to 8), all inside the feature's files and the approved scope; F5 and F6 note the two places it changed visible text or a test. |
| Safety & Quality | PASS | The check-in has an exit after a failed load, save or skip (F1 of the earlier review is resolved). |
| Architecture | PASS | `CurrentWeek.isSaved` is a Domain value; Domain still imports Foundation only; ViewModels receive plain closures, not the router. |
| Standards & Patterns | PASS | New id is in `A11yID`; one carried lint suppression (F2). |
| Success Criteria | PASS | Local check passed at 577ce40 with this code tree; CI passed; M8 and M9 pass. |

## Evidence

- Diff: 64 files, 20d1e04..ba07b4b; plan files 24/24 changed; the repair is 3b00ca2..ba07b4b (17 code and test files, 303 insertions, 40 deletions).
- Local check passed at 577ce40, same code tree as the head (M1, M2). CI at review: passed (no required checks configured).
- No test existing at base 20d1e04 was removed or weakened: `git diff --diff-filter=DM --name-only 20d1e04..HEAD` over `Packages/RunReadyKit/Tests`, `RunReadyTests`, `.maestro` and `RunReadyWatchUITests` lists nothing, so no base test or flow was deleted or modified. The one test the repair rewrote, `RunReadyTests/TodayWeekRefreshTests.swift:57`, was added by this change at P3, not at base (see F5). `TodayViewModelTests.swift`, the RUN-10 file, is untouched.
- "Not now": `EditWeekViewModel.swift:62` shows it only in check-in mode in `.failed` or `.saveFailed`; `EditWeekView.swift:138` wires it to `cancel()`, which saves nothing. `WeekRepairTests.swift:24` asserts after a failed load: `showsNotNow`, no Skip, `saveAttempts == 0`, stored plan unchanged and still `.pending`; `:46` covers a failed skip and a failed save; `:69` shows edit mode has no Not now (Cancel stays). `RunReadyApp.swift:110` sets `checkInPutOff` on cancel, `:92` stops the check-in reopening, `:105` clears it on finish and `:139` on background. Today's `showsEditWeek` goes false while loading (`TodayViewModel.swift:63`), so `checkInDue` flips again on the next load and `onChange` fires: the check-in comes back after a background or a reload, which matches "due again later". The reopen guard is `AppRouter.present` ignoring a second sheet (`AppRouter.swift:52`).
- `CurrentWeek.isSaved`: set from `resolution.persisted` (`PrepareCurrentWeek.swift:19`), false only when completed runs could not be read for a rollover (`:56`). Today uses it at `TodayViewModel.swift:71` and `:147`, Week at `WeekViewModel+Display.swift:51`. `CurrentWeekTests.swift` `aSavedWeekIsMarkedSavedAndAnUnsavedRolloverIsNot` asserts all three cases; `WeekRepairTests.swift:110` asserts Week's `isCheckInDue` for each. The two surfaces now agree.
- Isolated current-week step: `TodayViewModel.swift:122` is `try? await currentWeekSource.currentWeek()`, before `ResolveTodaySession`. A rollover save error or week-source failure no longer fails Today (`WeekRepairTests.swift:143`). A plan-read failure still fails Today, as before: `ResolveTodaySession` reads the plan itself inside the `do` and maps the error (`:125`, `:140`), and `TodayViewModelTests.swift` is byte-identical to base. The generation guard at `:145` still precedes every write (`weekPlan`, `weekIsSaved`, `state`, `rating`). The `defer` at `:143` announces a rollover this load wrote even when the load was overtaken, which is the intended exception.
- `onPlanChanged` after a rollover in Edit week: `EditWeekViewModel.swift:129` calls `onRolledOver` as soon as the load wrote one, before any save and so also on cancel; `RunReadyApp.swift` passes `planChanged` in Live and Demo. `WeekRepairTests.swift:80` asserts one call, and still one after cancel; `:98` asserts none when nothing rolled over. A second sheet cannot open on the resulting reload (guard above).
- Shortfall arithmetic: `RemainingWeekPlanner.swift:15-16` sets `toSchedule = workoutsPerWeek - done` and `shortfall = toSchedule - scheduled`, so `workoutsPerWeek - shortfall` equals done plus scheduled runs. `WeekViewModel+Display.swift:44` uses `max(requested - shortfall, 0)`; paused weeks show none (`:41`). `WeekRepairTests.swift:127` asserts "Only 2 of your 3 runs fit in the days left this week." for one done and one fit; AC-9 (one unscheduled run) is still asserted by `WeekAvailabilityTests.swift:37`. Onboarding's own message is unchanged (`OnboardingViewModel.swift:263`). See F6 for the wording.
- Counting start: `PrepareCurrentWeek.swift:34-45` clamps the counted runs to the day after the stored week; `CurrentWeekTests.swift` has a red-then-green test for a first weekday that moves the new week into the stored one, and one showing a run on day one still counts.
- AC-1 to AC-9: evidence lines of the earlier review hold at this head, and none of those tests changed.
- Targeted R1 evidence in `evidence/targeted/R1-a1.json` passed: package tests, 180 app tests, lint and 8 Maestro flows.

## Mechanical Checks

| Check | Status | Notes |
| --- | --- | --- |
| M1 | pass | Verified candidate 577ce40 has the PR head's code tree. |
| M2 | pass | Passing local check binds to this code tree. |
| M3 | pass | P1 to P4 checkpoints bind to the approved plan. |
| M4 | pass | All changed paths are inside the approved scope. |
| M5 | pass | Every planned file changed. |
| M6 | advisory | Unplanned paths are new tests, Maestro flows, Demo fixture support and small Domain use cases the plan's contracts describe in prose; R1 added `WeekRepairTests.swift`. None touches excluded areas. |
| M7 | advisory | Agent-chosen commands are the plan's targeted tests, the full suite, the xcodebuild test, lint, the no-deletion guard and Maestro runs. Each proves its row. |
| M8 | pass | Every automated AC ran and passed in its step. |
| M9 | pass | Source changes come with tests. |

## Prior Findings

| ID | Source review | Status | Evidence |
| --- | --- | --- | --- |
| F1 | reviews/impl-review-3b00ca2.md | resolved | RunReady/Features/Week/EditWeekViewModel.swift:62, RunReady/Features/Week/EditWeekView.swift:138, RunReadyTests/WeekRepairTests.swift:24 |
| F2 | reviews/impl-review-3b00ca2.md | persists | Packages/RunReadyKit/Sources/Domain/Plan/RemainingWeekPlanner.swift:6 |
| F3 | reviews/impl-review-3b00ca2.md | persists | Packages/RunReadyKit/Tests/DataTests/WeekPlanStoreTests.swift:57 |
| F4 | reviews/impl-review-3b00ca2.md | persists | Packages/RunReadyKit/Sources/Domain/Plan/EditWeekAvailability.swift:24 |

## Findings

### F2 — A SwiftLint rule is disabled on `RemainingWeekPlanner.replan`
- **Severity**: OBSERVATION
- **Impact**: LOW — one targeted suppression of `function_parameter_count`, with a comment that cites the plan's fixed contract.
- **Dimension**: Standards & Patterns
- **Location**: Packages/RunReadyKit/Sources/Domain/Plan/RemainingWeekPlanner.swift:6
- **Standard**: AGENTS.md — never weaken a check to make it pass; the repository has precedent at Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionSource.swift:5
- **Carried from**: reviews/impl-review-3b00ca2.md F2
- **Detail**: Carried. The six-parameter signature is fixed by the approved plan. The suppression is one line, and lint passes. A human merger should know it exists. No human decision names it.
- **Fix**: None required.
- **Decision**: PENDING

### F3 — AC-3 is asserted on a directly saved plan, not on one produced by an edit
- **Severity**: OBSERVATION
- **Impact**: LOW — the round trip and the edit are each tested, but not joined in one test on a real store.
- **Dimension**: Success Criteria
- **Location**: Packages/RunReadyKit/Tests/DataTests/WeekPlanStoreTests.swift:57
- **Carried from**: reviews/impl-review-3b00ca2.md F3
- **Detail**: Carried. The store test saves a hand-built plan; the edit runs through fakes and the Demo session. The payload round trip covers every new field, so the risk is small. No human decision names it.
- **Fix**: None required.
- **Decision**: PENDING

### F4 — A mid-week edit also changes the profile that later weeks start from
- **Severity**: OBSERVATION
- **Impact**: LOW — after "Save changes", next week's rollover plans from the edited run count and days.
- **Dimension**: Spec Conformance
- **Location**: Packages/RunReadyKit/Sources/Domain/Plan/EditWeekAvailability.swift:24
- **AC**: AC-8 — "Pausing the current week clears only remaining sessions. The usual availability returns at the next week boundary."
- **Carried from**: reviews/impl-review-3b00ca2.md F4
- **Detail**: Carried. A pause keeps the profile, but an edit stores the edited one, so it becomes the usual availability until the next check-in answer or skip. The snapshot is silent for an edit. No human decision names it.
- **Fix**: None required unless the product owner wants edits to last one week only.
- **Decision**: PENDING

### F5 — A rewritten test keeps a name that now says the opposite
- **Severity**: OBSERVATION
- **Impact**: LOW — the next reader of `aRolloverSaveErrorGivesTheFailedState` will expect Today to fail.
- **Dimension**: Standards & Patterns
- **Location**: RunReadyTests/TodayWeekRefreshTests.swift:57
- **Standard**: Baseline smell, not a documented rule: a test name should state what it asserts.
- **Detail**: R1 reversed the rule on purpose (a week-step failure no longer fails Today) and changed the assertion at `:72` to `Issue.record` when the state is `.failed`. The handoff says the name was kept. The test was added by this change, so no base test was weakened, and the new assertions (`!showsEditWeek`, `!checkInDue`, no `onPlanChanged`) plus `WeekRepairTests.swift:143` hold the new rule.
- **Fix**: Rename it, for example `aRolloverSaveErrorDoesNotFailToday`.
- **Decision**: PENDING

### F6 — The shortfall sentence counts completed runs as runs that "fit in the days left"
- **Severity**: OBSERVATION
- **Impact**: LOW — with one run done, two requested and one fitting, Week says "Only 2 of your 3 runs fit in the days left this week", though one of the two is already done.
- **Dimension**: Spec Conformance
- **Location**: RunReady/Features/Week/WeekViewModel+Display.swift:44
- **AC**: AC-9 — "With two runs still requested and only one future eligible day, Week reports one unscheduled run."
- **Detail**: The count of unscheduled runs is right (`unscheduledRuns == 1`), and the arithmetic is consistent with the week's "n of N runs done" line. Only the shared onboarding wording, written for a fresh week, reads loosely here.
- **Fix**: Optional: word it for Week, for example "1 run doesn't fit in the days left this week", and keep onboarding's text.
- **Decision**: PENDING
