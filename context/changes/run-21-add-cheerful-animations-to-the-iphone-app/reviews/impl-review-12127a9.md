<!-- IMPL-REVIEW-REPORT -->
# Implementation review: RUN-21 cheerful animations (re-review)

- **Plan**: context/changes/run-21-add-cheerful-animations-to-the-iphone-app/plan.md
- **Plan sha256**: sha256:80f23bbb8c91109068c01c83ea440236335fcebb3e2bbaad3f0fd95cfc971c5a
- **Head**: 12127a979f7f7e4ef05e4b62d937c6102bb28c89
- **Base**: 57c23d1c73a95923fe05f8de1b788ce159b360ef
- **Code tree**: sha256:6e7968f98a9681cad049de7d1be72de1b4182b5a006ebf13e5ce3760dd50bfad
- **Snapshot**: sha256:3da180c2f694699b04cfdeaf06dfe44fcc12647bf194333128ca78b0a4bc9cfa
- **PR**: #11
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4, 5
- **Previous review**: reviews/impl-review-a8ad035.md
- **Attempt**: impl-review-impl-review-a2
- **Date**: 2026-12-17
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 2 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-5 and AC-8 stay covered by TodayEntranceTests, RatingMotionTests and the two Maestro flows. The R1 repair tightens AC-4 (no layout motion under Reduce Motion). Manual criteria still need a human sign-off, see F1. |
| Plan Adherence | PASS | The R1 repair touches only files of the earlier motion work (M6). |
| Scope Discipline | PASS | M4 passes. No Watch, sound, library, copy or recommendation change. |
| Safety & Quality | PASS | Leaving content is no longer tappable or visible to VoiceOver. A retry shows loading at once. The success haptic fires only for a non-nil score. |
| Architecture | PASS | Timing stays in DesignMotion. The ViewModel only sets display state. |
| Standards & Patterns | PASS | No lint, naming or layer breach found. Lint passed in the repair checks. |
| Success Criteria | PASS | M1 to M3 and M8 pass. Local check and CI passed. |

## Evidence

- Diff: 44 files, 57c23d1..12127a9; plan files 22/22 changed; repair commit f40469e (R1 fix-feedback) changes 9 files, 65 insertions and 13 deletions.
- CI at review: passed
- Head 12127a9, code tree 6e7968f98a9681cad049de7d1be72de1b4182b5a006ebf13e5ce3760dd50bfad. Local check passed at f40469e on the same code tree (evidence/local-check-f40469e.json). CI at 12127a9 passed (evidence/ci-12127a9.json).
- AC-4: RunReady/Features/Week/WeekView.swift:44, RunReady/Features/Week/EditWeekView.swift:45, RunReady/Features/HealthAccess/HealthAccessView.swift:58 and RunReady/Features/Today/RatingCardView.swift:30 use no animation under Reduce Motion; the transitions fade only.
- AC-5: RunReady/Features/Today/TodayView.swift:72 removal now turns hit testing off, so leaving content cannot be tapped.
- Manual criteria AC-1, AC-2, AC-3, AC-4, AC-6, AC-7 and AC-9 still have no recorded manual evidence (evidence.manual and evidence.qa are empty).

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | verified f40469e, head 12127a9, same code tree |
| M2 | pass | local check passed on this tree |
| M3 | pass | P1 to P5 checkpointed |
| M4 | pass | all paths in scope |
| M5 | pass | every planned file changed |
| M6 | advisory | 22 unplanned paths, all small supporting motion edits. The R1 repair added none beyond them. See F2. |
| M7 | advisory | Agent-chosen commands are xcodegen, xcodebuild with -only-testing, the full test run, lint and a literal-spring grep. Each proves its row. |
| M8 | pass | automated ACs ran and passed |
| M9 | pass | source changes come with tests (RunReadyTests/TodayViewModelLoadTests.swift:13 for the retry) |

## Prior Findings

| ID | Source review | Status | Evidence |
| --- | --- | --- | --- |
| F1 | reviews/impl-review-a8ad035.md | persists | No manual evidence is recorded at this head. |
| F2 | reviews/impl-review-a8ad035.md | persists | M6 still lists the unplanned supporting files. |

## Feedback Items

| ID | Status | Evidence |
| --- | --- | --- |
| FB1.1 | verified | RunReady/Features/Today/TodayViewModel.swift:124 sets loading from failed or health guidance; test at RunReadyTests/TodayViewModelLoadTests.swift:13 |
| FB1.2 | verified | RunReady/Features/Week/WeekView.swift:44 |
| FB1.3 | verified | RunReady/Design/DesignFeedback.swift:27 |
| FB1.4 | verified | RunReady/Features/Today/TodayView.swift:72 |
| FB1.5 | verified | RunReady/Design/DesignSlide.swift:29 |

## Findings

### F1 — Manual motion criteria have no recorded sign-off
- **Severity**: OBSERVATION
- **Impact**: LOW. The motion cannot be judged from code, so the merger must see it on a device.
- **Dimension**: Spec Conformance
- **Location**: N/A
- **AC**: AC-6 "Animations run without visible stutter on a physical iPhone *(verify: manual)*"; also AC-1, AC-2, AC-3, AC-4, AC-7, AC-9
- **Detail**: evidence.manual and evidence.qa are empty at this head. The code builds each criterion, but feel, stutter, Reduce Motion look and no-blank-frame transitions are not shown by any test.
- **Carried from**: reviews/impl-review-a8ad035.md F1
- **Fix**: Record the manual QA result on a device with Reduce Motion on and off before merge.
- **Decision**: PENDING

### F2 — Many supporting files changed beyond the plan's File list
- **Severity**: OBSERVATION
- **Impact**: LOW. The changes are small and in scope, but the plan does not name them.
- **Dimension**: Scope Discipline
- **Location**: RunReady/Design/DesignSlide.swift:1
- **Detail**: M6 lists the unplanned Design and view files. All fit the plan's Scope and the motion work; no exclusion is touched.
- **Carried from**: reviews/impl-review-a8ad035.md F2
- **Fix**: None needed. The merger can skim the new Design files.
- **Decision**: PENDING
