<!-- IMPL-REVIEW-REPORT -->
- **Plan**: context/changes/run-11-weekly-availability-edits-adapt-the-remaining-plan/plan.md
- **Plan sha256**: sha256:4d1390206499f240e33b57810795032b2b7cf1489b140b8ba10ff46013f12e74
- **Head**: 3b00ca21ba2eb04837e1163fbee1dc9961736a87
- **Base**: 20d1e0469da4de6080fc6d122988133c84293a5e
- **Code tree**: sha256:8b2bae1c8b17d2f7ee351afcb550a181cd709787242249932d743fa2e44d73c8
- **Snapshot**: sha256:4e3b0534fbb6d169813dd8098a95b06752ae19ca69c19a9d0c70c6949851eb3e
- **PR**: #9
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4
- **Previous review**: none
- **Attempt**: impl-review-impl-review-a1
- **Date**: 2026-12-16
- **Verdict**: NEEDS ATTENTION
- **Findings**: 0 critical 1 warnings 3 observations
- **Blocking**: F1

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-1 to AC-9 are implemented. Each has a test that asserts the stated behavior and would fail if it broke (see Evidence). |
| Plan Adherence | PASS | P1 to P4 planned files all changed; the extra paths (M6) are new tests, Demo fixtures and use cases the plan's contracts imply. |
| Scope Discipline | PASS | M4 passes; no change to ratings, recommendation policy, HealthKit or Watch sync. |
| Safety & Quality | WARNING | The new-week check-in cover has no way out when its load fails (F1). |
| Architecture | PASS | Domain files import Foundation only; compare-and-save sits behind the repository protocol; Live and Demo override it. |
| Standards & Patterns | PASS | One targeted lint disable with precedent (F2); otherwise sibling conventions, A11yID and ViewModel rules are followed. |
| Success Criteria | PASS | Local check passed at the same code tree; M8 and M9 pass; CI passed. |

## Evidence

- Diff: 63 files, 20d1e04..3b00ca2; planned files 100% changed (M5 pass).
- Local check passed at 76cf484 with the same code tree as the PR head.
- CI at review: passed (no required checks configured).
- No test existing at base 20d1e04 was removed or weakened: `git diff --diff-filter=DM --name-only 20d1e04..3b00ca2` over `Packages/RunReadyKit/Tests`, `RunReadyTests` and `.maestro` lists nothing; every test and flow path in the diff has status A. Targeted rows 1.3, 2.5, 3.9 and 4.8 record the same no-delete check as passing.
- AC-1: `RunReadyTests/WeekAvailabilityTests.swift:18` asserts the seven day rows, the done mark, "1 of 3 runs done", `editLabel == "Edit week"` and the pause label. It fails if any of them changes.
- AC-2: `Packages/RunReadyKit/Tests/DomainTests/WeekReplanTests.swift:31` and `:40` assert the exact sessions after a replan (kept Monday byte for byte, at most two new), `:49` the completed today, `:101` the missed-Monday case; `WeekEditTests.swift:27` runs it through `EditWeekAvailability`.
- AC-3: `Packages/RunReadyKit/Tests/DataTests/WeekPlanStoreTests.swift:57` saves edited, paused, pending and skipped plans and reloads them equal from a new repository on the same store file. `:104` reads a run-12 store. See F3.
- AC-4: `RunReadyTests/EditWeekViewModelTests.swift:87` and `:103` assert the two correction texts, `saveAttempts == 0` and an unchanged stored plan; `:118` a failing save keeps the plan and the answers.
- AC-5 and AC-6: `RunReadyTests/WeekCheckInTests.swift:38` (rollover makes the check-in due and keeps it due), `:60` (answer follows the new days, `.answered`, not due again), `:85` (skip keeps last week's profile, `.skipped`), `:105` and `:122` (failure keeps it due).
- AC-7: `RunReadyTests/TodayWeekRefreshTests.swift:77` (an edit that drops today leaves it unscheduled; one that adds it shows a session) and `:117` (one continuous Demo session through an edit).
- AC-8: `Packages/RunReadyKit/Tests/DomainTests/WeekPauseTests.swift:30` and `:42` (completed and past days kept, rest cleared), `:53` (after the boundary the usual profile plans, not paused, check-in pending).
- AC-9: `WeekAvailabilityTests.swift:37` (`unscheduledRuns == 1`, one remaining session), `:52` ("0 of 3 runs done", Monday missed), `:68` (paused shows no shortfall). The shortfall arithmetic is asserted in the Domain at `WeekReplanTests.swift:71`.
- Targeted evidence per step passed in `evidence/targeted/P1-a1.json` to `P4-a1.json`; the break checks for P2 and P3 are recorded. Manual rows 4.10 to 4.12 are left for humans, as the P4 handoff says.
- Rollover compare-and-save is atomic on Live (`LiveTrainingPlanRepository`, process-wide write lock) and Demo; other conformers take the protocol default, as the plan states.

## Mechanical Checks

| Check | Status | Notes |
| --- | --- | --- |
| M1 | pass | Verified candidate 76cf484 has the PR head's code tree. |
| M2 | pass | Passing local check binds to this code tree. |
| M3 | pass | P1 to P4 checkpoints bind to the approved plan. |
| M4 | pass | All changed paths are inside the approved scope. |
| M5 | pass | Every planned file changed. |
| M6 | advisory | The paths not named by the plan are new tests, Maestro flows, Demo fixture support and small Domain use cases (`CurrentWeek`, `PauseWeek`, `EditWeekAvailability`, `SkipWeekCheckIn`) that the plan's contracts describe in prose; none touches excluded areas. |
| M7 | advisory | The agent-chosen commands are the plan's targeted tests, the full suite, the xcodebuild test, lint, the no-deletion guard and the Maestro runs. Each proves its row. |
| M8 | pass | Every automated AC ran and passed in its step. |
| M9 | pass | Source changes come with tests. |

## Prior Findings

None — first implementation review.

## Findings

### F1 — The new-week check-in cover has no exit when its load fails
- **Severity**: WARNING
- **Impact**: MEDIUM — a runner whose plan fails to load while the check-in is open is stuck behind a cover they cannot close, and the app cannot be used until a load succeeds.
- **Dimension**: Safety & Quality
- **Location**: RunReady/Features/Week/EditWeekViewModel.swift:164
- **Detail**: Today opens the check-in cover whenever `checkInDue` is true, on every load. The cover is a `fullScreenCover` with `interactiveDismissDisabled` (`RunReady/RunReadyApp.swift`). In check-in mode the only exit is the Skip button, which calls `skip()`. `skip()` returns at once in `.failed` (`EditWeekViewModel.swift:166-168`). Save is disabled in `.failed` (`canSave`, line 75), and the failed content has only "Try again" (`EditWeekView.swift:57-66`). Input: a stored plan with check-in pending, and `repository.load()` throwing when the cover loads (a transient store fault that persists). Actual: state `.failed`, Retry only, Skip does nothing, no tab reachable. Expected: the runner can leave and come back, as edit mode can with Cancel, which works in `.failed`. `EditWeekViewModelTests.swift:56` covers only the failed state itself, not an exit from it.
- **Fix**: Let the check-in mode leave without saving when the load failed: in `.failed`, make the secondary button call `cancel()` (dismiss; Today shows the check-in again on its next load, as the plan says an unanswered check-in does), and add a test for it in check-in mode.
- **Fix route**: code
- **Decision**: PENDING

### F2 — A SwiftLint rule is disabled on `RemainingWeekPlanner.replan`
- **Severity**: OBSERVATION
- **Impact**: LOW — one targeted suppression of `function_parameter_count`, with a comment that cites the plan's fixed contract.
- **Dimension**: Standards & Patterns
- **Location**: Packages/RunReadyKit/Sources/Domain/Plan/RemainingWeekPlanner.swift:6
- **Standard**: AGENTS.md — never weaken a check to make it pass (disable warnings); the repository has precedent at Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionSource.swift:5
- **Detail**: The six-parameter signature is fixed by the approved plan (P1 contract). The suppression is one line, scoped by `:next`, and lint passes in the local check. No change is needed; a human merger should know it exists.
- **Fix**: None required. A parameter struct would remove it, but it would change the plan's contract.
- **Decision**: PENDING

### F3 — AC-3 is asserted on a directly saved plan, not on one produced by an edit
- **Severity**: OBSERVATION
- **Impact**: LOW — the persisted-schedule round trip and the edit are each tested, but not joined in one test on a real store.
- **Dimension**: Success Criteria
- **Location**: Packages/RunReadyKit/Tests/DataTests/WeekPlanStoreTests.swift:57
- **Detail**: The test saves a hand-built edited, paused, pending or skipped plan through `LiveTrainingPlanRepository` and reloads it equal. The edit is tested through fakes (`WeekEditTests.swift:27`) and the continuous Demo session (`TodayWeekRefreshTests.swift:117`). A fault that only appears when an edited plan meets the real SwiftData store would pass both. The payload round trip covers every new field, so the risk is small.
- **Fix**: None required.
- **Decision**: PENDING

### F4 — A mid-week edit also changes the profile that later weeks start from
- **Severity**: OBSERVATION
- **Impact**: LOW — after "Save changes", next week's rollover plans from the edited run count and days.
- **Dimension**: Spec Conformance
- **Location**: Packages/RunReadyKit/Sources/Domain/Plan/EditWeekAvailability.swift:24
- **AC**: AC-8
- **Detail**: AC-8 says "The usual availability returns at the next week boundary" for a pause, and the code keeps the profile for a pause (`PauseWeek.swift:20`). For an edit the snapshot is silent. `EditWeekAvailability` stores the edited profile, so the edit becomes the usual availability, until the next check-in answer or skip. This is consistent with AC-5 and AC-6 (skip keeps last week's profile) but a merger should know that an edit is not "this week only".
- **Fix**: None required unless the product owner wants edits to be one-week only.
- **Decision**: PENDING
