<!-- PLAN-REVIEW-REPORT -->
# Review of the plan for applying the approved design to Welcome, Health access and Today (revision 4)

- **Plan**: context/changes/run-18-apply-the-approved-design-to-welcome-health-access-an/plan.md
- **Plan sha256**: sha256:d40bc02773de7b9e3f82c5f12acf16939b6e7c2b0f42b766c0c0f99bb04e0c4c
- **Plan revision**: 4
- **Review round**: r4
- **Requirements sha256**: sha256:75701d45b061e13c358b9606cac8d9b34023c723fa4ca700b278c45e65694e52
- **Base**: 8bdd27e4ecd68def0415514b8a3c00dc9904c638
- **Previous review**: reviews/plan-review-r3.md
- **Attempt**: plan-review-plan-review-a5
- **Mode**: Deep
- **Date**: 2026-12-16
- **Verdict**: SOUND
- **Findings**: 0 critical 0 warnings 1 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | All eight ACs still map to a phase and a check. Revision 4 changes only P3 (four defect fixes, capture waits) and Progress rows; P1 and P2 text is unchanged from r3. |
| Lean Execution | PASS | The four fixes are defects found by the captures that AC-1 and AC-6 cannot pass without. No new screen, token or copy. |
| Architectural Fitness | PASS | The reload rule moves into the view model (`scenePhaseChanged(to:)`), keeping views free of logic as AGENTS.md requires. |
| Blind Spots | PASS | The double-load cause is stated as read from the code and must be confirmed at run time. Layout fixes are verified by the manual AC-1 and AC-6 captures. |
| Plan Completeness | PASS | Each new P3 item names its files, intent and a check or manual row (3.12, 3.13, 3.7, 3.10). All new files sit inside `allowed` paths. |

## Grounding

Grounding: 9/9 paths ✓, 7/7 symbols ✓, brief↔plan ✓

Checked in the worktree (clean, at the expected head 069547d, which holds the P1 and P2 checkpoints). Paths: `TodayView.swift`, `TodayViewModel.swift`, `TodayViewModel+Display.swift`, `RecommendationTodayContent.swift`, `TodayHeader.swift`, `DesignChip.swift`, `DesignChipFlow.swift`, `.maestro/flows/today-demo.yaml` and `RunReadyTests/TodayViewModelTests.swift` exist. Symbols: `.task { await viewModel.load() }` at `TodayView.swift:23`, the `onChange(of: scenePhase)` refresh guarded by `loadedDay != nil` at `TodayView.swift:24-28`, `loadedDay` at `TodayViewModel.swift:27` set in `load()` at `:76`, `refresh()` at `:93`, `TodayHeader`'s `HStack` with `Spacer()` and `DemoBadge`, `DesignChipFlow.arrange` measuring with `.unspecified` (the cause of the over-wide chip), and `usesQuietStyle`. The plan's double-load reading matches the code.

Deep verification (done inline, no worker launched; riskiest claims): (1) the double load needs both the `.task` load and the `.active` refresh, which `TodayView.swift:23-28` shows; the plan asks the implementer to confirm at run time. (2) `DesignChipFlow.arrange` calls `sizeThatFits(.unspecified)` (line 41), so a chip can exceed the row width, as the plan says. (3) `TodayHeader` has no size-class branch, so the date can break mid-word beside the badge. Blast radius: `DesignChip` and `DesignChipFlow` are shared by Today and the completeness views, and the plan's P3 captures cover those states.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings are named in P3 |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs stable against plan-r3 |
| M7 | pass | Pins match the snapshot |
| M8 | pass | Every step has a runnable check and Progress |
| M9 | pass | plan-brief.md exists |
| M10 | advisory | "Motion, except the button press." is carried with an added parenthesis; the meaning is unchanged. No finding. |
| M11 | advisory | The listed paths not at base are new files the plan creates on purpose. No wrong path to existing code. |
| M12 | pass | NFR-1 and NFR-2 are cited in Testing Strategy |

## UI QA States

The plan has no `ui-qa` rows; all UI criteria are manual with screenshot evidence, and the snapshot has no `(UI)` criteria.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F8 | r3 | persists | plan.md line 53 (gap 4) still says "four test strings" while P2 lists five. Revision 4 did not touch it. |

## Findings

### F8 — Gap 4 still says "four test strings" while P2 lists five

- **Severity**: OBSERVATION
- **Impact**: LOW — a stale number in the narrative. P2, which the implementer follows, is correct and P2 is already implemented at checkpoint 069547d.
- **Dimension**: Plan Completeness
- **Location**: Current State gap 4 (plan.md line 53); P2 "Edited expectations"
- **AC**: AC-7
- **Detail**: Gap 4 says "The four test strings that pin the old format are updated (listed in P2)". P2 lists five. No check or step depends on the number, and the human approval of r3 (`approvals/003-plan.json`) accepted it as wording only.
- **Fix**: Change "four" to "five" the next time the plan is touched. It need not hold up approval.
- **Carried from**: r3 F8
- **Decision**: PENDING
