<!-- IMPL-REVIEW-REPORT -->
# Implementation review: RUN-18 apply the approved design to Welcome, Health access and Today

- **Plan**: context/changes/run-18-apply-the-approved-design-to-welcome-health-access-an/plan.md
- **Plan sha256**: sha256:d40bc02773de7b9e3f82c5f12acf16939b6e7c2b0f42b766c0c0f99bb04e0c4c
- **Head**: f8281afdfe44476f10fd8543cea3d26510809680
- **Base**: 8bdd27e4ecd68def0415514b8a3c00dc9904c638
- **Code tree**: sha256:c52dbc7a8f634109c8216136743608298341aa35c5506e3355b44a25039000b9
- **Snapshot**: sha256:75701d45b061e13c358b9606cac8d9b34023c723fa4ca700b278c45e65694e52
- **PR**: #7
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3
- **Previous review**: reviews/impl-review-34eace7.md
- **Attempt**: impl-review-impl-review-a2
- **Date**: 2026-12-16
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 1 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-3 and AC-5 are asserted in RunReadyTests/TodayViewModelTests.swift:238-290 (theme, headline, completeness, no category); AC-7 holds, see Evidence; manual ACs still need QA evidence |
| Plan Adherence | PASS | M4 and M5 pass; the R1 repair touched only the files its findings and extra items name |
| Scope Discipline | PASS | No path outside the plan scope (M4) |
| Safety & Quality | PASS | The load generation guard at RunReady/Features/Today/TodayViewModel.swift:80-100 drops results of overtaken loads on both the success and error paths |
| Architecture | PASS | Layer rules kept; scene handling and loading stay in the ViewModel |
| Standards & Patterns | PASS | Tokens, A11yID and naming follow the repository rules; new tests live in their own suite file |
| Success Criteria | PASS | No base test removed or weakened; both tests deleted in the first review are restored |

## Evidence

- Diff: 42 files, 8bdd27e..f8281af; plan files 22/22 changed; R1 repair 34eace7..f8281af touches 8 files, all named in the R1 handoff.
- Local check: passed at ee12f62, same code tree as the head (evidence/local-check-ee12f62.json). CI at review: passed for f8281af (evidence/ci-f8281af.json, no required checks).
- Base tests (AC-7): every `func` name in RunReadyTests, Packages/RunReadyKit/Tests and RunReadyWatchUITests at 8bdd27e still exists at the head (name diff is empty). `dateLineUsesNamedWeekdayAndMonthOnTheDemoClock` and `dependencyOverrideReachesTheViewModel` are back at RunReadyTests/TodayViewModelTests.swift:46-70 with their original bodies. A line-level diff of removed lines in tests and .maestro shows only: the `.refresh()` call replaced by `scenePhaseChanged(to:)` (the API was replaced on purpose), the planned-workout copy ("Easy · 40 min" to "Easy run, 40 min") and completeness copy assertions, each replaced by an assertion on the new text or `chips`, and the Demo load switch made stricter per fixture. No Maestro line was removed. Nothing was loosened: two assertions were added in TodayLiveStatesTests (exact disclaimer text) and the fixture list grew by `.notEnoughHistory` and `.healthGuidance`.
- Load generation guard (R1): `load()` increments `loadGeneration`, captures it, computes the new state into a local, and assigns only if the generation is still current, in both the `do` and the `catch` (TodayViewModel.swift:80-100). I found no path that writes `state` after the check without it. A stale load leaves `state` untouched, so the newer load's `.loading` or result stays. The test RunReadyTests/TodayViewModelLoadTests.swift:14-37 gates two loads, finishes the newer first and the older last, and expects the newer result; it is deterministic because the second load starts only after the first has reached the repository. The deliberate break (guard removed) turned it red (evidence/targeted/R1-a1.json breakChecks, exit 65).
- Targeted checks: P1, P2 and P3 rows passed in their last round; the P3 attempt a1 row 3.1 failure was repaired in attempt a2. The manual ACs (AC-1, AC-2, AC-4, AC-6, AC-8) rely on capture evidence the plan assigns to QA; no manual result is recorded yet.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | verified ee12f62, head f8281af, same code tree |
| M2 | pass | local check bound to this code tree |
| M3 | pass | P1, P2, P3 checkpointed |
| M4 | pass | all paths in scope |
| M5 | pass | every planned file changed |
| M6 | advisory | 20 unplanned paths, all supporting tests, Demo data, composition, the Display extension or Maestro capture flows; none outside scope |
| M7 | advisory | agent-chosen rows are profile commands, targeted xcodebuild filters, a colour grep and the A11yID removal guard; each proves its row |
| M8 | pass | automated ACs ran and passed in their step |
| M9 | pass | behavior changes come with tests |

## Prior Findings

| ID | Source review | Status | Evidence |
| --- | --- | --- | --- |
| F1 | reviews/impl-review-34eace7.md | resolved | RunReadyTests/TodayViewModelTests.swift:46-54 restores the date line test unchanged |
| F2 | reviews/impl-review-34eace7.md | resolved | RunReadyTests/TodayViewModelTests.swift:56-70 restores the dependency override test unchanged |

## Findings

### F3 — No green run of the app test target recorded after the R1 repair

- **Severity**: OBSERVATION
- **Impact**: LOW: the tests look correct and CI is green, but the evidence for the app target is thin.
- **Dimension**: Success Criteria
- **Location**: evidence/targeted/R1-a1.json
- **Detail**: The only round recorded for R1 is the profile `full_check` (`swift test` on the package), which does not build RunReadyTests. The app-target evidence is the break check, which is red by design. The restored tests, the new TodayViewModelLoadTests, the DemoComposition per-fixture switch and the accessibility label test therefore have no recorded green xcodebuild run at this head. CI reports no required checks. The last recorded green run of the full app target was P3 attempt a2, before the repair. I read each test against the code and found no failure, so this is an evidence gap, not a defect.
- **Fix**: Before merge, run the RunReady scheme tests once and note the result.
- **Decision**: PENDING
