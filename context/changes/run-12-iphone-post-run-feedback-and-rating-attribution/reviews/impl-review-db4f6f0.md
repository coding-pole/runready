<!-- IMPL-REVIEW-REPORT -->
- **Plan**: context/changes/run-12-iphone-post-run-feedback-and-rating-attribution/plan.md
- **Plan sha256**: sha256:d5206f813d53d0995772532a4f3fad191fda93b0d467c932cbe0dd9bab2be908
- **Head**: db4f6f0f0b3bd71bc7a7a4fbaec033f93bd3066a
- **Base**: 9d103949ede53f5f39cc15ef4ca36d2c7798ba73
- **Code tree**: sha256:2ad0a5334011bda3d21c8b34198267a582465e3f5d03d623b10906a3288f2e35
- **Snapshot**: sha256:b0402269f6fa2eb8eb9c838b5523072f0eea799cc7a37d23458ed5d8433863f4
- **PR**: #8
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4
- **Previous review**: reviews/impl-review-ba83e27.md
- **Attempt**: impl-review-impl-review-a3
- **Date**: 2026-12-16
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 2 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | The only code change since the previous review is the observer restart in LiveWorkoutChangeMonitor.swift; AC-1 to AC-12 sit in code and tests that did not change (code tree differs from the previous head only by that file). |
| Plan Adherence | PASS | The R2 repair touches one source file, as FB2.1 asks; M5 passes. |
| Scope Discipline | PASS | M4 passes; no exclusion was built. |
| Safety & Quality | PASS | The restart runs inside the Mutex; the old query is stopped before the new one is executed. |
| Architecture | PASS | The monitor stays in Data behind the Domain WorkoutChangeMonitor protocol. |
| Standards & Patterns | PASS | No print, Date(), force unwrap or try! added; the one `nonisolated(unsafe)` carries its reason. |
| Success Criteria | PASS | M1 to M5, M8 and M9 pass; the local check at 0207ccb has the same code tree as the head; CI passed. |

## Evidence

- Diff: 84 files, 9d10394..db4f6f0. Local check passed at 0207ccb, same code tree as head db4f6f0. CI at review: passed (no checks configured).
- Change since the previous review (ba83e27..db4f6f0, outside context/changes): one file, Packages/RunReadyKit/Sources/Data/Health/LiveWorkoutChangeMonitor.swift, 6 lines changed. `start` now stops the previous observer query (line 22) and executes a fresh one, and stores it in the slot, all inside one `withLock` section (lines 21-37), so two concurrent starts cannot leave two live queries. A query that ended in error before Health access is therefore replaced after the grant, and `enableBackgroundDelivery` is requested again (line 40).
- The old query's completion handler is not called by `stop`; that is fine, because HealthKit only needs a completion for a delivery it has made, and each delivery is completed once (lines 26-34).
- No automated test covers the restart: HKObserverQuery and HKHealthStore need real HealthKit. The grant path calling the Domain protocol twice stays covered by TodayRemovedAndGrantTests.startingTheMonitorAfterTheGrantStartsTheDomainMonitor. The behavior on a device is not shown; see the carried scope of earlier F2.
- AC-1 to AC-12 and the R1 repairs are unchanged at this head; their evidence is in reviews/impl-review-bc3f77c.md and reviews/impl-review-ba83e27.md. No test was deleted or loosened (delete-guard rows passed).
- No UI AC is marked (UI) and QA records are empty.

## Mechanical Checks

| Check | Status | Notes |
| --- | --- | --- |
| M1 | pass | Verified 0207ccb has the same code tree as head db4f6f0. |
| M2 | pass | evidence/local-check-0207ccb.json passed. |
| M3 | pass | P1 to P4 checkpoints bind to the approved plan. |
| M4 | pass | All changed paths are inside the approved scope. |
| M5 | pass | All planned file paths changed. |
| M6 | advisory | Many changed paths are not planned File entries; carried as F1. |
| M7 | advisory | The agent-chosen commands are the profile's test, lint and build commands and the delete guard; each proves its row. |
| M8 | pass | Every automated AC has passing targeted evidence in its step. |
| M9 | pass | The R2 source change has no test because it needs real HealthKit; the handoff says so. Earlier behavior changes have tests. |

## Prior Findings

| ID | Source review | Status | Evidence |
| --- | --- | --- | --- |
| F1 | reviews/impl-review-ba83e27.md | persists | M6 still lists the unplanned supporting files. Still an observation. |
| F2 | reviews/impl-review-ba83e27.md | resolved | Packages/RunReadyKit/Sources/Data/Health/LiveWorkoutChangeMonitor.swift:22 replaces the previous query on every start, so a query that failed before access is not kept. |
| F3 | reviews/impl-review-ba83e27.md | persists | RunReady/Design/DemoBadge.swift:19 is unchanged; the hit area is still not verified. |

## Feedback Items

| ID | Status | Evidence |
| --- | --- | --- |
| FB1.1 | verified | Packages/RunReadyKit/Sources/Data/Health/LiveWorkoutChangeMonitor.swift:14 |
| FB1.2 | verified | Packages/RunReadyKit/Sources/Domain/Rating/IngestCompletedRuns.swift:71 |
| FB1.3 | verified | RunReady/Features/Today/TodayViewModel+Completed.swift:31 |
| FB1.4 | verified | RunReady/RunReadyApp.swift:44 |
| FB1.5 | verified | RunReady/Features/Today/RatingCardView.swift:33 |
| FB1.6 | verified | RunReady/Design/DemoBadge.swift:14 |
| FB2.1 | verified | Packages/RunReadyKit/Sources/Data/Health/LiveWorkoutChangeMonitor.swift:22 |

## Findings

### F1 — Many changed files are not named in the plan
- **Severity**: OBSERVATION
- **Impact**: LOW — the merger should know the diff is wider than the plan's file list, with no behavior change outside the criteria.
- **Dimension**: Plan Adherence
- **Location**: N/A
- **Detail**: M6 lists the changed paths absent from the plan. Each supports a planned capability (ledger, ingestion, rating, completed state, Demo session, tests, the repairs). M4 confirms all are in scope.
- **Fix**: None needed. The step handoffs explain the additions.
- **Carried from**: reviews/impl-review-ba83e27.md F1
- **Decision**: PENDING

### F3 — The Demo badge hit area is not verified
- **Severity**: OBSERVATION
- **Impact**: LOW — the badge may still be tappable only inside its 26 pt layout frame.
- **Dimension**: Standards & Patterns
- **Standard**: baseline smell — Mysterious Name (layout trick whose effect is not evident)
- **Location**: RunReady/Design/DemoBadge.swift:19
- **Detail**: The hit area grows with `.padding(.vertical, DesignSpace.m)` plus `.contentShape`, and the padding is then taken back with a negative padding. No test or Maestro step shows that SwiftUI delivers taps outside the final layout frame, so FB1.6's 44 pt target rests on the code alone.
- **Fix**: Check the target on a simulator, and use a `.frame(minHeight: 44)` approach only if the check fails.
- **Carried from**: reviews/impl-review-ba83e27.md F3
- **Decision**: PENDING
