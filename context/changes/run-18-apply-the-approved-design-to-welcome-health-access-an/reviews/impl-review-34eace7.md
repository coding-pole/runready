<!-- IMPL-REVIEW-REPORT -->
# Implementation review: RUN-18 apply the approved design to Welcome, Health access and Today

- **Plan**: context/changes/run-18-apply-the-approved-design-to-welcome-health-access-an/plan.md
- **Plan sha256**: sha256:d40bc02773de7b9e3f82c5f12acf16939b6e7c2b0f42b766c0c0f99bb04e0c4c
- **Head**: 34eace7f183cd0e591a7f7bc07a61936c026a9db
- **Base**: 8bdd27e4ecd68def0415514b8a3c00dc9904c638
- **Code tree**: sha256:679dc74ecb24f79ec9e6d7693f0e19f968eb45eb88ebbd71e06acd9ebc32e11b
- **Snapshot**: sha256:75701d45b061e13c358b9606cac8d9b34023c723fa4ca700b278c45e65694e52
- **PR**: #7
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3
- **Previous review**: none
- **Attempt**: impl-review-impl-review-a1
- **Date**: 2026-12-16
- **Verdict**: NEEDS ATTENTION
- **Findings**: 0 critical 1 warnings 1 observations
- **Blocking**: F1

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-3 and AC-5 are asserted in RunReadyTests/TodayViewModelTests.swift; manual ACs have no recorded evidence yet |
| Plan Adherence | PASS | M4 and M5 pass; unplanned paths are supporting files |
| Scope Discipline | PASS | No path outside the plan scope |
| Safety & Quality | PASS | No print, try!, Date() or colour literals outside the token file |
| Architecture | PASS | Layer rules kept; scene handling in the ViewModel |
| Standards & Patterns | PASS | Naming, A11yID and token use follow the repository rules |
| Success Criteria | WARNING | AC-7 expects existing tests to pass unchanged except for copy; one base test was deleted (F1) |

## Evidence

- Diff: 41 files, 8bdd27e..34eace7; plan files 22/22 changed
- Local check: passed at a3c66a7, same code tree as the head (evidence/local-check-a3c66a7.json).
- CI at review: passed (evidence/ci-34eace7.json).
- Targeted checks: P1, P2, P3 rows passed in their last round.
- Diff 8bdd27e..34eace7 compared test by test for removed or weakened tests. Removed: `dateLineUsesNamedWeekdayAndMonthOnTheDemoClock` and `dependencyOverrideReachesTheViewModel` (both in RunReadyTests/TodayViewModelTests.swift). Changed with a plan-backed reason: copy assertions (planned workout text, completeness message and `missingItems` replaced by `chips`), `refresh()` replaced by `scenePhaseChanged`, DemoComposition switch gains `.healthAccessGuidance`. All other base tests are intact.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | verified a3c66a7, head 34eace7 |
| M2 | pass | local check bound to this code tree |
| M3 | pass | P1, P2, P3 checkpointed |
| M4 | pass | all paths in scope |
| M5 | pass | every planned file changed |
| M6 | advisory | 19 unplanned paths, all supporting tests, Demo data, composition or Maestro capture flows; none outside scope |
| M7 | advisory | agent-chosen rows are the profile commands, targeted xcodebuild filters and a colour grep; they prove their rows |
| M8 | pass | |
| M9 | pass | |

## Prior Findings

None. First review.

## Findings

### F1 — Date line regression test deleted though `dateText` is unchanged

- **Severity**: WARNING
- **Impact**: MEDIUM: a guard for a fixed bug is gone, so it can regress unseen.
- **Dimension**: Success Criteria
- **Location**: RunReadyTests/TodayViewModelTests.swift (removed from base lines 31-40); RunReady/Features/Today/TodayViewModel.swift:50
- **AC**: AC-7 "the existing tests and Maestro flows pass, with test text updated only where the copy changed on purpose"
- **Detail**: At the base, `dateLineUsesNamedWeekdayAndMonthOnTheDemoClock` asserted that the Demo clock's date line contains "Tuesday" and "December" and not "M12". The change deletes it. `dateText` and `localizedCalendar` still exist and the plan says they are unchanged (plan.md:264), so the empty-root-locale bug it guarded ("M12 1, Tue", see the comment at TodayViewModel.swift:59-60) can come back unseen. A grep for `dateText`, `Tuesday` or `M12` finds no replacement test, and no handoff or plan line approves the removal. AC-7 allows test text to change only where copy changed on purpose; this is not that.
- **Fix**: Restore the test as it was at the base (it still compiles against `dateText`).
- **Fix route**: code
- **Decision**: PENDING

### F2 — Dependency override guard replaced by a demo-mode variant

- **Severity**: OBSERVATION
- **Impact**: LOW: the guard is still largely exercised.
- **Dimension**: Success Criteria
- **Location**: RunReadyTests/TodayViewModelTests.swift:32-43
- **Detail**: `dependencyOverrideReachesTheViewModel` (F1 guard, live mode with a failing decider) was removed. The new `countingViewModel()` builds the view model with `isDemo: true` and `DemoRecommendationDecider`, and the reload-count test asserts the injected repository's `callCount`, so an override reaching the view model is still exercised. Live-mode override is still covered by TodayLiveStatesTests.swift (`liveViewModel`). The explicit ready-display assertion is gone, a small loss.
- **Fix**: Optionally keep the old test beside the new helper.
- **Decision**: PENDING
