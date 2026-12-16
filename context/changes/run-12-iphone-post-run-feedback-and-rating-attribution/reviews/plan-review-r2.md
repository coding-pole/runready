<!-- PLAN-REVIEW-REPORT -->
# Plan review r2: iPhone post-run feedback and rating attribution

- **Plan**: context/changes/run-12-iphone-post-run-feedback-and-rating-attribution/plan.md
- **Plan sha256**: sha256:d5206f813d53d0995772532a4f3fad191fda93b0d467c932cbe0dd9bab2be908
- **Plan revision**: 2
- **Review round**: r2
- **Requirements sha256**: sha256:b0402269f6fa2eb8eb9c838b5523072f0eea799cc7a37d23458ed5d8433863f4
- **Base**: 9d103949ede53f5f39cc15ef4ca36d2c7798ba73
- **Previous review**: reviews/plan-review-r1.md
- **Attempt**: plan-review-plan-review-a2
- **Mode**: Deep
- **Date**: 2026-12-16
- **Verdict**: SOUND
- **Findings**: 0 critical 0 warnings 1 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | All 12 ACs map to a phase and a check that can fail. The card shows in every loaded state, overlap is deduplicated across ingestions, AC-12 uses two ledger instances on one URL. |
| Lean Execution | PASS | Each phase serves an AC or a frame; the Demo menu has no frame and is reported. |
| Architectural Fitness | PASS | Actor, dependency key and use case patterns match the code; Domain stays Foundation only; `LiveDependencies` imports no DemoData (checked by 3.6). |
| Blind Spots | PASS | NFR-2 absorption is specified and tested; schema growth without a VersionedSchema is argued and tested (RUN-10 store opens). One small underspecification in F11. |
| Plan Completeness | PASS | Each phase lists every file and exhaustive switch it needs to build (verified below). |

## Grounding

Grounding: 16/16 paths ✓, 14/14 symbols ✓, brief↔plan ✓

- Phase compile check, each phase alone. P1 is additive; the only changed enum is `DomainError`, whose one exhaustive switch is `RunReady/Features/Today/TodayViewModel+Display.swift:78` with a grouped arm at line 94, and P1 edits it. `ReadinessFactor` gains a defaulted field (`ReadinessFactor.swift:12`), so all callers compile. P2 adds `DemoFixture` cases: the two switches are `DemoRecoveryInputsRepository.swift:16` and `DemoRecoveryHistory.swift:53`, both listed; `DemoCompositionTests.swift:42` matches `(fixture, state)` with `_` in the fixture slot and lists every state, so it compiles in P2. `LiveRecoveryInputsRepository(` has three call sites (`RecoveryInputsRepositoryKey.swift:9`, `TodayLiveStatesTests.swift:55,105`), all listed. P3 adds `State.completed`: the state switches are `TodayViewModel.swift:45`, `TodayViewModel+Display.swift:64`, `RecommendationTodayContent.swift:28`, `QuietTodayContent.swift:27` and `DemoCompositionTests.swift:42`, all five listed in P3. No other `switch` over Today state exists in `RunReady` or `RunReadyTests`.
- Test targets: `DataTests` depends on Data, Domain and Dependencies, and `DemoDataTests` on DemoData and Domain (`Package.swift:23-27`), enough for the P2 tests as written; fakes for AC-12 are defined inside DataTests.
- Round 1 anchors re-verified: `PlanStore.swift:18-20` (`Schema([TrainingPlanRecord.self])`), `WeekViewModel.swift:81-83` (week start), `DemoClock.swift:5` (2026-12-01, a Tuesday, so Monday and Saturday seeds fit), `SavedPlanWorkoutSource.nextWorkout`, `RecoveryHistoryAssembler.swift` overlap rule (private `overlapsMoreThanHalf`), `project.yml:38-41`.
- Deep verification: the riskiest claims were the P1 and P3 compile claims, the shared overlap rule extraction, and the Demo seeded week. All were checked in the worktree by the reviewer directly.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No (UI) criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | No manual mappings |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs stable against plan-history/plan-r1.md |
| M7 | pass | Pins match the snapshot |
| M8 | pass | Every step has a runnable check |
| M9 | pass | plan-brief.md exists |
| M10 | pass | Snapshot exclusions are in What We're NOT Doing |
| M11 | advisory | All 14 listed paths are new files the plan creates on purpose. No wrong path to existing code. |
| M12 | pass | NFR-1 and NFR-2 are cited |

## UI QA States

No ui-qa rows.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F1 | r1 | resolved | P3 lists all five `.completed` switches and minimal `EmptyView` arms; P1 and P2 list their own switches (Implementation Approach D8, P3 first File block). |
| F2 | r1 | resolved | Desired End State and D4: card on every non-loading state, completed state only for a scheduled day, run before first ingestion shows completed with no card (P3 Contract). |
| F3 | r1 | resolved | D2 and P1: shared `RunOverlap` against ledger entries and the batch, tests for same batch, later ingestion and after rating (AC-1 row). |
| F4 | r1 | resolved | Technical Assumptions define "this week"; P2 seeds a three-session week for four new fixtures; P4 compares S-17 and S-37 including the two lines. |
| F5 | r1 | resolved | D1 accepts ingestion before the recommendation; D3 and P3 absorb every ledger, ingestion and pending-read failure, tested (NFR-2). |
| F6 | r1 | resolved | AC-12 row and P2 tests: two instances on one URL, overlapping through a slow fake read, plus the sequential case, asserted on `pending()`. |
| F7 | r1 | resolved | AC-8, AC-9 and AC-10 run through `AttachRecentRatings` and the evaluator, with a source that ignores `since`; AC-8 is mapped to `DemoDataTests`. |
| F8 | r1 | resolved | `LedgerStateRecord` has `@Attribute(.unique) id = "ledger"` and fresh fetches (P2). |
| F9 | r1 | resolved | Technical Assumptions state the stored local completion day and the accepted drift. |
| F10 | r1 | resolved | The switch is cited at `TodayViewModel+Display.swift:78`, which matches the code. |

## Findings

### F11 — Demo ledger seeding does not name the detection start

- **Severity**: OBSERVATION
- **Impact**: LOW — the implementer can choose it, so approval is not held up.
- **Dimension**: Plan Completeness
- **Location**: Phase 2, P2 (Demo session contract)
- **Detail**: `runDone` is described as a run that ended today "after detection start", and `rateYesterday` and `ratingCounted` as runs found in the ledger. In Demo the first ingestion sets the detection start to the clock, so these runs only become ratable if the seeded `DemoWorkoutLedgerRepository` already holds a detection start earlier than the seeded runs. The plan does not say so.
- **Fix**: Say in the P2 contract that the seeded Demo ledger carries a detection start before the earliest seeded run, and keep `DemoSessionTests` asserting the pending card for `runDone` and `rateYesterday`.
- **Decision**: PENDING
