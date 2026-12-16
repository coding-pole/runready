<!-- IMPL-REVIEW-REPORT -->
- **Plan**: context/changes/run-12-iphone-post-run-feedback-and-rating-attribution/plan.md
- **Plan sha256**: sha256:d5206f813d53d0995772532a4f3fad191fda93b0d467c932cbe0dd9bab2be908
- **Head**: bc3f77c56f00c2e842b65e56ad5fa2fac6da2fe1
- **Base**: 9d103949ede53f5f39cc15ef4ca36d2c7798ba73
- **Code tree**: sha256:ab243a648f0f579ed8f00219e5e9330a98bcdc0d7c688521b28dc314fe3a611e
- **Snapshot**: sha256:b0402269f6fa2eb8eb9c838b5523072f0eea799cc7a37d23458ed5d8433863f4
- **PR**: #8
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4
- **Previous review**: none
- **Attempt**: impl-review-impl-review-a1
- **Date**: 2026-12-16
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 1 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-1 to AC-12 each have a test that asserts the criterion and would fail on the base commit, where none of the ledger, ingestion or attribution types exist. |
| Plan Adherence | PASS | Every planned file changed (M5); the unplanned paths are supporting Domain helpers, Demo fakes, tests and wiring. |
| Scope Discipline | PASS | All changed paths are inside scope (M4); the Watch rating and notification exclusions are not built. |
| Safety & Quality | PASS | Ledger reads and ingestion failures are absorbed without poor-recovery output (NFR-2); writes run in a transaction with rollback; no network path or secret is added. |
| Architecture | PASS | Domain stays Foundation-only; SwiftData records stay in Data and are mapped inside the actor; Demo types sit in DemoData. |
| Standards & Patterns | PASS | Typed throws, AppClock and LocalDay are used; no Date() or print in the new Domain or Data code. |
| Success Criteria | PASS | M1 to M5, M8 and M9 pass; the local check, CI and targeted evidence at this code tree all passed. |

## Evidence

- Diff: 78 files, 9d10394..bc3f77c. Local check passed at 3ad7139 with the same code tree as the PR head. CI at review: passed (no checks configured).
- AC-1: IngestCompletedRunsTests.sameNewRunIngestedTwiceLeavesOnePendingEntryWithItsHealthID asserts one pending ID after two ingestions.
- AC-2: IngestCompletedRunsTests.historicalRunsAreBackfilledAsNotRatableAndStillCountInLoad asserts isRatable false, no pending entry and training load 45.
- AC-3: TodayRatingTests.eachChoiceIsSavedWithTheWorkoutIDAndItsCompletionDay runs all five scores and compares the saved rating with the workout ID and day. RecordWellbeingRatingTests covers it at Domain level.
- AC-4: TodayRatingTests.laterHidesTheCardAndTheNextLoadShowsThePendingRunAgain asserts a new, undismissed card for the same workout after a reload.
- AC-5: WorkoutLedgerRepositoryTests.aRatedWorkoutIsNotPendingAfterReopeningTheStoreFile reopens the store file and asserts nothing is pending.
- AC-6: TodayRatingTests.aFailedSaveKeepsTheRunPendingAndASecondChoiceSaves asserts the error text, the run still pending, then a successful second save. DemoSessionTests covers the Demo failing fixture.
- AC-7: TodayIngestionTests.theLaunchLoadIngestsANewRunAndShowsItsCard and aBackgroundThenActiveReloadIngestsANewRunAndShowsItsCard ingest without any observer event.
- AC-8: RatingAttributionTests.aRatingOfTwoYesterdayMovesTheRulesToReduceAndNoRatingGivesKeep and DemoSessionTests.aRatingOfTwoYesterdayMovesTheRulesToReduceWhileKeepStaysKeep assert Reduce with the rating and Keep without it.
- AC-9: RatingAttributionTests.theLowerOfTwoRatingsOnYesterdayIsTheOneTheFactorCarries and TodayIngestionTests.theWellbeingChipNamesTheRatingTheDecisionCounted, with a decider that keeps Keep.
- AC-10: RatingAttributionTests.aRatingFromTwoDaysAgoGivesNoWellbeingFactor asserts no wellbeing factor and a Keep suggestion.
- AC-11: TodayIngestionTests.aScheduledDayWithACompletedRunNeverCallsTheRecommendationInputs asserts the completed state and zero recommendation reads. CompletedSessionTests covers FindCompletedRun.
- AC-12: WorkoutLedgerRepositoryTests.overlappingBackgroundAndForegroundIngestionLeaveOnePendingEntry and aBackgroundIngestionFollowedByAForegroundOneLeavesOnePendingEntry use separate ledger instances on one store file and assert one pending entry.
- Tests at base 9d10394: no test or flow file was deleted (rows 1.3, 2.6 and 3.7 passed; git name-status shows only A and M). The only edits to existing tests add the new `.completed` case to a switch (RunReadyTests/DemoCompositionTests.swift:49) and pass the new `ratings:` argument (RunReadyTests/TodayLiveStatesTests.swift:59, TodayLiveFakes.swift:46). No assertion was removed or loosened.
- Break checks: P2 (LiveWorkoutLedgerRepository) and P3 (RatingCardViewModel) went red when the code was broken. P1 is a tdd step with its own red and green runs.
- No UI AC is marked (UI) and QA records are empty, so no QA state applies.

## Mechanical Checks

| Check | Status | Notes |
| --- | --- | --- |
| M1 | pass | Verified 3ad7139 has the same code tree as head bc3f77c. |
| M2 | pass | evidence/local-check-3ad7139.json passed. |
| M3 | pass | P1 to P4 checkpoints bind to the approved plan. |
| M4 | pass | All changed paths are inside the approved scope. |
| M5 | pass | All planned file paths changed. |
| M6 | advisory | About 50 changed paths are not planned File entries; see F1. |
| M7 | advisory | The agent-chosen commands are the profile's test, lint and build commands and the delete guard, and each proves its row. |
| M8 | pass | Every automated AC has passing targeted evidence in its step. |
| M9 | pass | Behavior changes come with tests. |

## Prior Findings

None — first implementation review.

## Findings

### F1 — Many changed files are not named in the plan
- **Severity**: OBSERVATION
- **Impact**: LOW — the merger should know the diff is wider than the plan's file list, with no behavior change outside the criteria.
- **Dimension**: Plan Adherence
- **Location**: N/A
- **Detail**: M6 lists about 50 paths absent from the plan, such as Domain/Rating/FindPendingRating.swift, Domain/Rating/RecordWellbeingRating.swift, Data/Persistence/LiveWorkoutLedgerRepository.swift, DemoData/DemoWorkoutLedgerRepository.swift, RunReady/Features/Today/TodayViewModel+Completed.swift and the new test files. Each one supports a planned capability (the ledger, ingestion, rating, completed state, Demo session or tests). I found no behavior that no AC or phase asked for, and M4 confirms all of them are in scope.
- **Fix**: None needed. The step handoffs already explain the additions.
- **Decision**: PENDING
