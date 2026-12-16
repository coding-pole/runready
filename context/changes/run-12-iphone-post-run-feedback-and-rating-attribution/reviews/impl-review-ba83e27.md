<!-- IMPL-REVIEW-REPORT -->
- **Plan**: context/changes/run-12-iphone-post-run-feedback-and-rating-attribution/plan.md
- **Plan sha256**: sha256:d5206f813d53d0995772532a4f3fad191fda93b0d467c932cbe0dd9bab2be908
- **Head**: ba83e272fce07d458b2b3bb81d70aed03611661c
- **Base**: 9d103949ede53f5f39cc15ef4ca36d2c7798ba73
- **Code tree**: sha256:7b9ead0639ed8af7df501b1d2b84036c101377837806f74238c6b37b5cae2cf5
- **Snapshot**: sha256:b0402269f6fa2eb8eb9c838b5523072f0eea799cc7a37d23458ed5d8433863f4
- **PR**: #8
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4
- **Previous review**: reviews/impl-review-bc3f77c.md
- **Attempt**: impl-review-impl-review-a2
- **Date**: 2026-12-16
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 3 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-1 to AC-12 are unchanged by R1 and still asserted; the R1 changes (removed-workout rule, completed state with yesterday's run) keep removed runs out of pending, completed, count and rating factor. |
| Plan Adherence | PASS | The R1 repair touches only what the six feedback items name; M5 passes. |
| Scope Discipline | PASS | M4 passes; no exclusion (Watch rating, notifications, pre-window ratings) was built. |
| Safety & Quality | PASS | Failed and empty reads mark nothing; a removal is a flag, never a row or rating deletion; the observer is guarded by a Mutex. Residual risks are F2 and F3 (observations). |
| Architecture | PASS | Domain stays Foundation-only; the removal rule is in Domain (IngestCompletedRuns), the flag in the Data actor; the monitor sits behind the Domain WorkoutChangeMonitor protocol. |
| Standards & Patterns | PASS | Typed throws, AppClock and LocalDay used; no print, Date() or force unwrap in the new code; the choice height 56 is a documented token gap. |
| Success Criteria | PASS | M1 to M5, M8 and M9 pass; the local check at eb6992d has the same code tree as the head; CI passed. |

## Evidence

- Diff: 84 files, 9d10394..ba83e27. Local check passed at eb6992d, same code tree as head ba83e27. CI at review: passed (no checks configured).
- Removed-workout rule, traced in Packages/RunReadyKit/Sources/Domain/Rating/IngestCompletedRuns.swift:36-60 and :71-97. A failed read throws .ingestionFailed before reconciliation (line 39-45), so nothing is marked (test aFailedReadNeverMarksAnything). An empty read skips reconcileRemoved (line 53, test anEmptyReadNeverMarksAnything). Only entries with end inside [windowStart, now] are candidates (line 80); the Health query uses overlap semantics (HealthKitStore.swift:44, options []), so any entry ending in the window that is still in Health is returned (test anEntryOlderThanTheReadWindowIsNeverMarked). An entry that overlaps a present recording by more than half is not marked (line 82-84, test anEntryThatOnlyOverlapsAPresentRecordingIsNotMarked). A removed entry does not win the overlap check, because ingestion passes `counting`/`active` to newWorkouts (line 55, 100; test aRemainingRecordingOfARemovedRunIsIngested). A reappearing entry is unmarked unless a live entry already stands for the same run (line 86-90, test aRunThatReappearsInHealthIsUnmarked). Rows and ratings stay: setRemoved only flips a flag (LiveWorkoutLedgerRepository.swift:101-117; DataTests RemovedLedgerEntryTests reopens the store and finds the row and rating).
- Removed runs are excluded from pending (LiveWorkoutLedgerRepository.swift:62), completed runs and week count (:84), and ratings (:122), so there is no card, completed state, count or rating factor. TodayRemovedAndGrantTests.aRunDeletedInHealthLeavesTheCompletedStateAndGivesNoCard covers the Today side.
- Second start of the Health observer: LiveWorkoutChangeMonitor.swift:19-35 creates the HKObserverQuery only while the Mutex-guarded slot is nil and stores it inside the same lock section, so two starts, also concurrent ones, register one query; the second only calls enableBackgroundDelivery again. The store is a `let` held by the monitor (FB1.1). The dependency's liveValue is a static instance (WorkoutChangeMonitorKey.swift:6), so every call shares the monitor. TodayRemovedAndGrantTests.startingTheMonitorAfterTheGrantStartsTheDomainMonitor asserts the grant path calls the Domain protocol twice; the one-query guarantee itself has no test because it needs HealthKit. See F2.
- Completed state with yesterday's pending run: TodayViewModel+Completed.swift:24-35 gives the full card only when the run is today's and the state is completed, otherwise a compact card with isToday false; the completed summary comes from today's run only (FindCompletedRun.swift:13-17). Test aPendingYesterdayRunShowsTheCompletedSummaryWithTheCompactCardUnderIt and aPendingRunCompletedTodayStillGetsTheFullCard.
- FB1.5: RatingCardView.swift:33 passes DesignSize.choice (56, DesignTokens.swift:108, noted as a token gap matching context/design/screens build .choice). FB1.6: DemoBadge.swift:14-22 extends the hit area and the unused identifier is gone (no A11yID.Today.demoMenu left in RunReady or .maestro); see F3.
- AC-1 to AC-12: unchanged tests from the previous review still apply (see impl-review-bc3f77c.md Evidence); R1 only added tests and did not delete or loosen any (rows 1.3 and 2.6 style delete guards passed; the diff to existing tests only adds cases).
- No UI AC is marked (UI) and QA records are empty.

## Mechanical Checks

| Check | Status | Notes |
| --- | --- | --- |
| M1 | pass | Verified eb6992d has the same code tree as head ba83e27. |
| M2 | pass | evidence/local-check-eb6992d.json passed. |
| M3 | pass | P1 to P4 checkpoints bind to the approved plan. |
| M4 | pass | All changed paths are inside the approved scope. |
| M5 | pass | All planned file paths changed. |
| M6 | advisory | Many changed paths are not planned File entries; carried as F1. |
| M7 | advisory | The agent-chosen commands are the profile's test, lint and build commands and the delete guard; each proves its row. |
| M8 | pass | Every automated AC has passing targeted evidence in its step. |
| M9 | pass | Behavior changes come with tests. |

## Prior Findings

| ID | Source review | Status | Evidence |
| --- | --- | --- | --- |
| F1 | reviews/impl-review-bc3f77c.md | persists | M6 still lists the unplanned supporting files; R1 added more (RemovedWorkoutsTests.swift, RemovedLedgerEntryTests.swift, TodayRemovedAndGrantTests.swift). Still an observation. |

## Feedback Items

| ID | Status | Evidence |
| --- | --- | --- |
| FB1.1 | verified | Packages/RunReadyKit/Sources/Data/Health/LiveWorkoutChangeMonitor.swift:14 |
| FB1.2 | verified | Packages/RunReadyKit/Sources/Domain/Rating/IngestCompletedRuns.swift:71 |
| FB1.3 | verified | RunReady/Features/Today/TodayViewModel+Completed.swift:31 |
| FB1.4 | verified | RunReady/RunReadyApp.swift:44 |
| FB1.5 | verified | RunReady/Features/Today/RatingCardView.swift:33 |
| FB1.6 | verified | RunReady/Design/DemoBadge.swift:14 |

## Findings

### F1 — Many changed files are not named in the plan
- **Severity**: OBSERVATION
- **Impact**: LOW — the merger should know the diff is wider than the plan's file list, with no behavior change outside the criteria.
- **Dimension**: Plan Adherence
- **Location**: N/A
- **Detail**: M6 lists the changed paths absent from the plan. Each supports a planned capability (ledger, ingestion, rating, completed state, Demo session, tests, the R1 repair). M4 confirms all are in scope.
- **Fix**: None needed. The step handoffs explain the additions.
- **Carried from**: reviews/impl-review-bc3f77c.md F1
- **Decision**: PENDING

### F2 — A second Health observer start cannot be shown to work, and a failed first query is never retried
- **Severity**: OBSERVATION
- **Impact**: LOW — the same-session background path may stay silent after the grant; launch and foreground ingestion still find the run (AC-7).
- **Dimension**: Safety & Quality
- **Location**: Packages/RunReadyKit/Sources/Data/Health/LiveWorkoutChangeMonitor.swift:19
- **Detail**: `start` keeps the first HKObserverQuery for life and registers none after it. If that query was executed before Health access and HealthKit ends it with an error (the handler only calls `complete()`), the start after the grant sees a non-nil slot and registers nothing, so only `enableBackgroundDelivery` is repeated. I could not trace what HealthKit does for an undetermined authorization, so this is not a proven failure. A relaunch registers a fresh query. The second call's `onChange` closure is also dropped; both callers build it from the same dependencies, so nothing differs today. The one-query guarantee has no automated test.
- **Fix**: Optional: clear the slot when the handler gets an error so the next start registers again, and note the manual check on a device.
- **Decision**: PENDING

### F3 — The Demo badge hit area is not verified
- **Severity**: OBSERVATION
- **Impact**: LOW — the badge may still be tappable only inside its 26 pt layout frame.
- **Dimension**: Standards & Patterns
- **Standard**: baseline smell — Mysterious Name (layout trick whose effect is not evident)
- **Location**: RunReady/Design/DemoBadge.swift:19
- **Detail**: The hit area grows with `.padding(.vertical, DesignSpace.m)` plus `.contentShape`, and the padding is then taken back with a negative padding. Whether SwiftUI delivers taps outside the final layout frame is not shown by any test or Maestro step, so FB1.6's 44 pt target rests on the code alone.
- **Fix**: Check the target on a simulator or use `.frame(minHeight: 44)` with a matching `.padding(.vertical, -…)` only if the check fails.
- **Decision**: PENDING
