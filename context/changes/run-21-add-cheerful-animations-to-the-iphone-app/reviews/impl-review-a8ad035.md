<!-- IMPL-REVIEW-REPORT -->
# Implementation review: RUN-21 cheerful animations

- **Plan**: context/changes/run-21-add-cheerful-animations-to-the-iphone-app/plan.md
- **Plan sha256**: sha256:80f23bbb8c91109068c01c83ea440236335fcebb3e2bbaad3f0fd95cfc971c5a
- **Head**: a8ad03588f5eee8d9fa1fb87ca31f87ae204ab0a
- **Base**: 57c23d1c73a95923fe05f8de1b788ce159b360ef
- **Code tree**: sha256:7d6c45fbc7b7e2fd06a4b3cc13b9d6262df81909d14c0b7efcc24afd1686f1fd
- **Snapshot**: sha256:3da180c2f694699b04cfdeaf06dfe44fcc12647bf194333128ca78b0a4bc9cfa
- **PR**: #11
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4, 5
- **Previous review**: none
- **Attempt**: impl-review-impl-review-a1
- **Date**: 2026-12-17
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 2 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-5 and AC-8 (the two test-verified criteria) are built and covered by TodayEntranceTests, RatingMotionTests and two new Maestro flows. The manual criteria are implemented in code (AC-2, AC-3, AC-4, AC-7, AC-9); their sign-off is the human's, see F1. |
| Plan Adherence | PASS | All five phases are checkpointed and every planned file changed (M3, M5). Extra files are small supporting Design and view-model changes (M6). |
| Scope Discipline | PASS | M4 passes. No Watch, sound, library, copy or recommendation change. Motion uses native SwiftUI springs only. |
| Safety & Quality | PASS | No Date(), print or sleep in app logic. Haptics go through sensoryFeedback only. Failed saves clear the chosen row. |
| Architecture | PASS | All timing lives in DesignMotion. ViewModels keep display state. The router is untouched. |
| Standards & Patterns | PASS | No lint, naming or layer breach found. Lint passed in the step checks. |
| Success Criteria | PASS | M1 to M3 and M8 pass. The local check, CI and per-step targeted checks passed. |

## Evidence

- Diff: 43 files, 57c23d1..a8ad035; plan files 22/22 changed
- CI at review: passed
- Head a8ad035, code tree 7d6c45fbc7b7. Local check passed at f8fba72 on the same code tree (evidence/local-check-f8fba72.json). CI at a8ad035 passed (evidence/ci-a8ad035.json).
- AC-5: RunReady/Features/Today/TodayEntrance.swift:1 and RunReady/Design/DesignEntrance.swift:15 keep the first frame readable and animate drawing only. RunReady/Design/DesignMotion.swift:289 sets the first-frame limits that RunReadyTests/TodayEntranceTests.swift asserts. .maestro/flows/today-tap-during-entrance.yaml taps with waitToSettleTimeoutMs 0.
- AC-8: the Maestro diff only adds files, so no timeout was raised and no check removed. P5 ran the full xcodebuild test run.
- AC-4: DesignMotion.resolve (RunReady/Design/DesignMotion.swift:329) gives a fade from 0.6 with no offset or scale. Entrance, button, shape, slide, week and letter-hop code read designMotionReduced.
- Manual criteria AC-1, AC-2, AC-3, AC-4, AC-6, AC-7 and AC-9 have no recorded manual evidence yet (evidence.manual and evidence.qa are empty).

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | verified f8fba72, head a8ad035, same code tree |
| M2 | pass | local check passed on this tree |
| M3 | pass | P1 to P5 checkpointed |
| M4 | pass | all paths in scope |
| M5 | pass | every planned file changed |
| M6 | advisory | 21 unplanned paths, all small Design tokens, shape, slide and view edits that the motion needs. Judged acceptable, see F2. |
| M7 | advisory | Agent-chosen commands are xcodegen, xcodebuild with -only-testing for the new test classes, the full test run, lint and a grep that bans literal springs outside DesignMotion. Each proves its row. |
| M8 | pass | automated ACs ran and passed |
| M9 | pass | source changes come with tests |

## Prior Findings

None. This is the first review of this change.

## Findings

### F1 — Manual motion criteria have no recorded sign-off
- **Severity**: OBSERVATION
- **Impact**: LOW. The motion cannot be judged from code, so the merger must see it on a device.
- **Dimension**: Spec Conformance
- **Location**: N/A
- **AC**: AC-6 "Animations run without visible stutter on a physical iPhone *(verify: manual)*"; also AC-1, AC-2, AC-3, AC-4, AC-7, AC-9
- **Detail**: evidence.manual and evidence.qa are empty at this head. The code builds each criterion, but the feel, stutter, Reduce Motion look and the no-blank-frame transitions are not shown by any test.
- **Fix**: Record the manual QA result on a device with Reduce Motion on and off before merge.
- **Decision**: PENDING

### F2 — Many supporting files changed beyond the plan's File list
- **Severity**: OBSERVATION
- **Impact**: LOW. The changes are small and in scope, but they are not named in the plan.
- **Dimension**: Scope Discipline
- **Location**: RunReady/Design/DesignSlide.swift:1
- **Detail**: M6 lists 21 paths, including DesignEntrance, DesignHeadlineFlow, DesignLetterHop, DesignSlide, TodayEntrance, TodayEntranceID and RunReadyApp.swift (the setup phase overlap). All fit the plan's Scope globs and the motion work. No exclusion is touched.
- **Fix**: None needed. The merger can skim the new Design files.
- **Decision**: PENDING
