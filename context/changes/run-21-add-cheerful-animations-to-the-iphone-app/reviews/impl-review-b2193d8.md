<!-- IMPL-REVIEW-REPORT -->
# Implementation review: RUN-21 cheerful animations (re-review after R2)

- **Plan**: context/changes/run-21-add-cheerful-animations-to-the-iphone-app/plan.md
- **Plan sha256**: sha256:80f23bbb8c91109068c01c83ea440236335fcebb3e2bbaad3f0fd95cfc971c5a
- **Head**: b2193d86e18a4d9ae1c19775fb079f66a4c6d2ef
- **Base**: 57c23d1c73a95923fe05f8de1b788ce159b360ef
- **Code tree**: sha256:9c6521229a772a6c090af3c20f9348255baf00b86d79662e75dc45e9936eaf5b
- **Snapshot**: sha256:3da180c2f694699b04cfdeaf06dfe44fcc12647bf194333128ca78b0a4bc9cfa
- **PR**: #11
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4, 5
- **Previous review**: reviews/impl-review-12127a9.md
- **Attempt**: impl-review-impl-review-a3
- **Date**: 2026-12-17
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 2 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | The R2 repair touches only DesignLetterHop.swift, OnboardingView.swift and RatingMotionTests.swift. It targets AC-9 (no overlap on Decision to Run done) and AC-4 (no slide under Reduce Motion). Manual criteria still need a human sign-off, see F1. |
| Plan Adherence | PASS | R2 stays inside files of the earlier motion work. |
| Scope Discipline | PASS | M4 passes. No Watch, sound, library, copy or recommendation change. |
| Safety & Quality | PASS | The hop wait is a bounded animation completion; no sleeps or timers. The id change under Reduce Motion only recreates the primary button. |
| Architecture | PASS | Timing stays in DesignMotion (Scene.contentOut reused). No ViewModel or layer change. |
| Standards & Patterns | PASS | No raw spring or sleep literals; the row 1.4 grep passed in the R2 checks. Lint passed. |
| Success Criteria | PASS | M1 to M3 and M8 pass. Local check and CI passed at this head. |

## Evidence

- Diff: 44 files, 57c23d1..b2193d8; plan files 22/22 changed; R2 commit da4745b changes 3 code files (52 insertions, 15 deletions).
- CI at review: passed (evidence/ci-b2193d8.json).
- Head b2193d8, code tree 9c6521229a77. Local check passed at da4745b on the same code tree (evidence/local-check-da4745b.json).
- AC-9 (FB2.1): the arrival hop now starts only after the replaced content's fade-out spring ends (RunReady/Design/DesignLetterHop.swift:18, :66, :75), and glyph drawing begins at time >= start (:51). The wait uses Scene.contentOut, the same spring as the removal at RunReady/Features/Today/TodayView.swift:75. The 80 ms visual result cannot be read from code; it needs the recording.
- AC-4 (FB2.2): under Reduce Motion the primary button is keyed by panel and cross-fades through calmFade (RunReady/Features/Onboarding/OnboardingView.swift:197-198, :208) instead of sliding.
- Test: RunReadyTests/RatingMotionTests.swift:64 asserts the arrival hop waits and the rated hop does not. Timing itself is not unit-testable.
- Manual criteria AC-1, AC-2, AC-3, AC-4, AC-6, AC-7 and AC-9 still have no recorded manual evidence (evidence.manual and evidence.qa are empty).

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | verified da4745b, head b2193d8, same code tree |
| M2 | pass | local check passed on this tree |
| M3 | pass | P1 to P5 checkpointed |
| M4 | pass | all paths in scope |
| M5 | pass | every planned file changed |
| M6 | advisory | 22 unplanned supporting paths, none added by R2. See F2. |
| M7 | advisory | R2's agent-chosen commands (full xcodebuild test, lint, literal-spring grep, package test) each prove their row. |
| M8 | pass | automated ACs ran and passed |
| M9 | pass | source changes come with tests (RunReadyTests/RatingMotionTests.swift:64) |

## Prior Findings

| ID | Source review | Status | Evidence |
| --- | --- | --- | --- |
| F1 | reviews/impl-review-12127a9.md | persists | No manual evidence is recorded at this head. |
| F2 | reviews/impl-review-12127a9.md | persists | M6 still lists the unplanned supporting files. |

## Feedback Items

| ID | Status | Evidence |
| --- | --- | --- |
| FB1.1 | verified | RunReady/Features/Today/TodayViewModel.swift:124; test RunReadyTests/TodayViewModelLoadTests.swift:13 |
| FB1.2 | verified | RunReady/Features/Week/WeekView.swift:44 |
| FB1.3 | verified | RunReady/Design/DesignFeedback.swift:27 |
| FB1.4 | verified | RunReady/Features/Today/TodayView.swift:72 |
| FB1.5 | verified | RunReady/Design/DesignSlide.swift:29 |
| FB2.1 | verified | RunReady/Design/DesignLetterHop.swift:66 starts the hop after the old content's fade-out; RunReady/Features/Today/TodayView.swift:75 |
| FB2.2 | verified | RunReady/Features/Onboarding/OnboardingView.swift:197 |

## Findings

### F1 — Manual motion criteria have no recorded sign-off
- **Severity**: OBSERVATION
- **Impact**: LOW. The motion cannot be judged from code, so the merger must see it on a device, including the two R2 fixes.
- **Dimension**: Spec Conformance
- **Location**: N/A
- **AC**: AC-6 "Animations run without visible stutter on a physical iPhone *(verify: manual)*"; also AC-1, AC-2, AC-3, AC-4, AC-7, AC-9
- **Detail**: evidence.manual and evidence.qa are empty at this head. Feel, stutter, Reduce Motion look and no-overlap transitions are not shown by any test.
- **Carried from**: reviews/impl-review-12127a9.md F1
- **Fix**: Record the manual QA result on a device with Reduce Motion on and off before merge.
- **Decision**: PENDING

### F2 — Many supporting files changed beyond the plan's File list
- **Severity**: OBSERVATION
- **Impact**: LOW. The changes are small and in scope, but the plan does not name them.
- **Dimension**: Scope Discipline
- **Location**: RunReady/Design/DesignSlide.swift:1
- **Detail**: M6 lists the unplanned Design and view files. All fit the plan's Scope and the motion work; no exclusion is touched.
- **Carried from**: reviews/impl-review-12127a9.md F2
- **Fix**: None needed. The merger can skim the new Design files.
- **Decision**: PENDING
