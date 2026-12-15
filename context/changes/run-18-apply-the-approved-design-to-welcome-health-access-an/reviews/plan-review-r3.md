<!-- PLAN-REVIEW-REPORT -->
# Review of the plan for applying the approved design to Welcome, Health access and Today (revision 3)

- **Plan**: context/changes/run-18-apply-the-approved-design-to-welcome-health-access-an/plan.md
- **Plan sha256**: sha256:5ace7f67d34a07fc28de68c0d6c380ae705ba5524c7585b5410a20a4c5a8daaf
- **Plan revision**: 3
- **Review round**: r3
- **Requirements sha256**: sha256:75701d45b061e13c358b9606cac8d9b34023c723fa4ca700b278c45e65694e52
- **Base**: 8bdd27e4ecd68def0415514b8a3c00dc9904c638
- **Previous review**: reviews/plan-review-r2.md
- **Attempt**: plan-review-plan-review-a3
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: SOUND
- **Findings**: 0 critical 0 warnings 1 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | All eight ACs still map to a phase and a check. The r2 edit list is now complete, so P2 checks 2.4 to 2.6 and 3.2 can pass. |
| Lean Execution | PASS | Revision 3 changes only the F6 and F7 points, as the approver asked in `approvals/002-plan.json`. |
| Architectural Fitness | PASS | Unchanged from r2: the `TodayViewModel` split keeps the type body under the SwiftLint default. |
| Blind Spots | PASS | The AC-1 evidence now allows a different chip count from S-11 and S-24. |
| Plan Completeness | PASS | Every old-format workout string is listed by file and line. F8 is a stale count in the gap list and does not change what the implementer does. |

## Grounding

Grounding: 21/21 paths ✓, 17/17 symbols ✓, brief↔plan ✓

Paths and symbols are those of r2, re-read at base `8bdd27e` in the worktree, which is clean and at the expected head. The two r2 points were checked directly. A search of `RunReady`, `RunReadyTests`, `Packages`, `RunReadyWatch` and `.maestro` for `·`, `\u{00B7}` and `\u{B7}` finds exactly eight lines: `TodayViewModel.swift:218`, `OnboardingViewModel.swift:242`, `OnboardingViewModelTests.swift:108` and `TodayViewModelTests.swift:67, 83, 85, 156, 276`. The plan's P2 "Edited expectations" lists all five `TodayViewModelTests` lines, including `:276` with the escaped form, and its completeness proof names the same eight lines, so the claim "only the two Onboarding hits remain after P2" holds. The AC-1 bullet in P3 Manual Verification now says "The number of missing-data chips may also differ (S-11 and S-24 show one chip; the app shows one per missing input)", which matches the `notEnoughHistory` fixture giving three baseline chips (`CompletenessCheck.swift:14-27`).

Deep verification (done inline, no worker launched; the riskiest claims): (1) the five-line edit list is complete, shown by the search above; (2) `OnboardingViewModelTests.swift:108` is untouched because Onboarding has its own formatter; (3) the Keep-fixture-with-Rest-answer test still fails if the theme follows the category (`DecisionPolicy.swift:21-31`, unchanged since r2). Blast radius: `workoutText` is read only by `TodayViewModelTests`.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria; every AC is verified by test or manual evidence |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings are named in P3 |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs P1, P2 and P3 are stable against plan-r1 |
| M7 | pass | Ticket and document pins match the snapshot |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | advisory | "Motion, except the button press." is carried with an added parenthesis; the meaning is unchanged. No finding. |
| M11 | advisory | The listed paths are new files the plan creates on purpose. No wrong path to existing code. |
| M12 | pass | NFR-1 and NFR-2 are cited in Testing Strategy |

## UI QA States

The plan has no `ui-qa` rows; all UI criteria are manual with screenshot evidence, and the snapshot has no `(UI)` criteria.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F1 | r1 | resolved | P2 splits display types and copy into `TodayViewModel+Display.swift` with `internal` helpers and check 2.9, as `approvals/001-plan.json` asked. |
| F2 | r1 | resolved | The frame copy is applied and the suggestion line is named as the one accepted difference in the AC-1 evidence (plan.md gap 4 and P3 AC-1 bullet). |
| F3 | r1 | resolved | P3 `today-fixtures.yaml` asserts `today.loading` and the text `One sec.*`. |
| F4 | r1 | resolved | The AC-1 count is 13 pairs, and P2 has check 2.10 for `maestro test .maestro/flows`. |
| F5 | r1 | resolved | P2 adds `Scenario.baselineDays` (14 by default, 5 for `notEnoughHistory`). |
| F6 | r2 | resolved | P2 "Edited expectations" now lists `TodayViewModelTests.swift:276` (`"Easy \u{00B7} 30 min"` becomes `"Easy run, 30 min"`), says "five workout-format expectations", and its completeness proof searches for both `·` and `\u{00B7}`. Verified against the code at base. |
| F7 | r2 | resolved | The P3 AC-1 bullet adds "The number of missing-data chips may also differ", as `approvals/002-plan.json` asked. |

## Findings

### F8 — Gap 4 still says "four test strings" while P2 lists five

- **Severity**: OBSERVATION
- **Impact**: LOW — a stale number in the narrative. P2, which the implementer follows, is correct and has the full list.
- **Dimension**: Plan Completeness
- **Location**: Current State gap 4 (plan.md line 53); P2 "Edited expectations"
- **AC**: AC-7
- **Detail**: Gap 4 says "The four test strings that pin the old format are updated (listed in P2)". P2 now lists five (`:67`, `:83`, `:85`, `:156`, `:276`). The F6 fix changed P2 and left this sentence behind. No check or step depends on the number.
- **Fix**: Change "four" to "five" in gap 4 when the plan is next touched. It need not hold up approval.
- **Decision**: PENDING
