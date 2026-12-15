# Plan brief: read live Apple Health data for Today (RUN-9)

> Full plan: plan.md

## What & Why
With Health access granted, Today computes the recommendation from the runner's own HRV, resting HR, sleep and runs. Missing, empty or failed reads show completeness, guidance or retry, never poor recovery (NFR-2). Health data stays on device (NFR-1).

## Starting Point
The live `RecoveryInputsRepository` always throws, so only Demo Mode shows a recommendation. `LoadTodayRecommendation`, `CompletenessCheck` and `PersonalBaseline` already exist.

## Desired End State
Live Today with an access screen, read-failure retry, empty-data guidance and foreground and day-rollover refresh. Demo Mode untouched.

## Key Decisions Made
| Decision | Choice | Source |
| --- | --- | --- |
| Where assembly lives | Pure Domain assembler and use case; HealthKit only in Data | Code |
| Reuse of rules | Existing `CompletenessCheck` and `PersonalBaseline` unchanged | Code |
| Read denial | Empty read means unavailable; guidance never says denied | Code |
| Duplicate workouts | Overlap by more than half of the shorter run counts once; ID is a secondary guard (F1) | Review |
| Planned workout | Optional source; DEBUG test session, non-DEBUG shows "no training plan yet" (F2) | Review |
| Entitlement | Defined through `project.yml` only; generate and build checked in P3 (F3) | Review |
| Read types | Adapter-independent constant; `#if canImport(HealthKit)` keeps macOS tests compiling (F4) | Review |
| Ties and unavailable | `DailySeries` rule kept; `unavailable` shows guidance, not failed (F5) | Review |
| Questions | No ledger questions were needed | Ledger |

## Scope
Domain Health and Today folders, Data Health and Dependencies, DemoData, tests, the iOS app's Features, Navigation and Composition, and `project.yml`. Not the Watch app, readiness rules or `Config/`.

## Phases at a Glance
1. P1 tdd: history assembler (AC-7, AC-9, AC-10)
2. P2 tdd: Domain protocols and input assembly (AC-2, AC-5, AC-6)
3. P3 implement: HealthKit adapter, dependency keys, entitlement (AC-8)
4. P4 implement: access screen, Today states, live composition (AC-1, AC-3, AC-4, AC-11, AC-12 manual)

## Open Risks & Assumptions
- Non-DEBUG builds show "no training plan yet" until the plan ticket lands; AC-12 runs on a Debug build.
- Real-device sleep and workout sampling may differ from fixtures; AC-12 covers that.
- Complexity: MEDIUM, one new boundary and several UI states across two layers.

## Success Criteria (Summary)
Domain and Data tests, iOS ViewModel tests and lint pass; AC-12 is confirmed on a signed iPhone.
