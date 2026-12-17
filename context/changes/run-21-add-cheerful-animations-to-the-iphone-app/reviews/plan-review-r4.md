<!-- PLAN-REVIEW-REPORT -->
# Review of the plan for adding cheerful animations to the iPhone app

- **Plan**: context/changes/run-21-add-cheerful-animations-to-the-iphone-app/plan.md
- **Plan sha256**: sha256:43d9aaa609a8e6b09559019691ec301953ef55534789ee68eb254a6d954a8468
- **Plan revision**: 4
- **Review round**: r4
- **Requirements sha256**: sha256:3da180c2f694699b04cfdeaf06dfe44fcc12647bf194333128ca78b0a4bc9cfa
- **Base**: 57c23d1c73a95923fe05f8de1b788ce159b360ef
- **Previous review**: reviews/plan-review-r3.md
- **Attempt**: plan-review-plan-review-a4
- **Mode**: Deep
- **Date**: 2026-12-17
- **Verdict**: SOUND
- **Findings**: 0 critical 0 warnings 1 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Revision 4 differs from revision 3 only in the P2 and P3 flow descriptions (diff of plan-history/plan-r3.md); every AC-1 to AC-9 keeps a phase and a mapping row. |
| Lean Execution | PASS | The revision changed only what rejection 003 asked for. |
| Architectural Fitness | PASS | Timing stays in `DesignMotion.swift`, display values in ViewModels; no Domain, Data or Watch change. |
| Blind Spots | PASS | One small gap on the identifiers the flows use (F10, observation). |
| Plan Completeness | PASS | The P2 flow now opens the menu first, as the existing flows do. |

## Grounding

Grounding: 26/26 paths ✓, 13/13 symbols ✓, brief↔plan ✓

Paths: the existing `**File**` paths of P1 to P5 exist at base `57c23d1`; the twelve new files in M11 are intentional creations. Symbols: `today.demoBadge` is the `Menu` identifier and `today.demoFinishRun` the "Finish a run" `Button` inside it (`RunReady/Features/Today/TodayHeader.swift:56-66`); `A11yID.Today.demoFinishRun` at `RunReady/Composition/A11yID.swift:43`; `completed` at `A11yID.swift:41` is set on the finished-run headline (`RunReady/Features/Today/CompletedTodayContent.swift:25,36`); `A11yID.Today.rating(_:)` gives `today.rating.<score>` (`A11yID.swift:46-47`, `RatingCardView.swift:110`); the existing flows open the menu with `today.demoBadge` and tap "Finish a run" by text (`.maestro/flows/pilot-journey.yaml:34-40`, `.maestro/flows/rating-demo.yaml:11-14`).

Deep verification (done inline): riskiest claims were (1) F9 is fixed at every place the AC-5 taps are described, (2) the menu item can be tapped by its identifier, (3) the flow's assertion is reachable, (4) nothing else changed. Claim 1 holds: P2 Intent and Automated Verification and P3 Intent and Automated Verification now start with `today.demoBadge`; the plan-brief row agrees. Claim 2 is unproven: no existing flow taps `today.demoFinishRun` (`grep` over `.maestro` finds none), they all tap the text; F10. Claim 3 holds: `today.completed` is on the finished-run state. Claim 4 holds: the diff against plan-r3 touches only lines 7, 190, 207, 227 and 242.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria, so no `ui-qa` rows are needed |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings named in their step |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs P1 to P5 are stable against plan-history/plan-r3.md |
| M7 | pass | Ticket and document pins match the snapshot |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | pass | All six exclusions are carried |
| M11 | advisory | Twelve paths are new files, all intentional; no wrong path to existing code |
| M12 | pass | NFR-1 and NFR-2 are cited |

## UI QA States

No `ui-qa` rows: the snapshot has no `(UI)` criteria and the runner parsed no states.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F9 | r3 | resolved | P2 `today-tap-during-entrance.yaml` Intent and its Automated Verification bullet tap `today.demoBadge` then `today.demoFinishRun`; P3 `rating-tap-during-hop.yaml` does the same before the rating-row tap; both use `waitToSettleTimeoutMs: 0`. Human note: approvals/003-plan.json. |

## Findings

### F10 — The flows tap the menu item by identifier, which no existing flow does

- **Severity**: OBSERVATION
- **Impact**: LOW — a failed first run of the flow costs a small edit, and the implementer can find the fix from the existing flows
- **Dimension**: Blind Spots
- **Location**: P2 `.maestro/flows/today-tap-during-entrance.yaml`; P3 `.maestro/flows/rating-tap-during-hop.yaml`
- **AC**: AC-5
- **Detail**: Both flows tap `today.demoFinishRun` by identifier, and the P3 flow taps "a rating row" without naming it. Every existing flow taps the menu item by its text "Finish a run" (`.maestro/flows/pilot-journey.yaml:39-40`, `.maestro/flows/rating-demo.yaml:13-14`), and none uses the identifier, so it is not shown that a `Button` inside a SwiftUI `Menu` exposes its identifier to Maestro. The identifier is set (`TodayHeader.swift:60`), so it probably works. The rating rows are `today.rating.<score>` (`A11yID.swift:47`).
- **Fix**: When the identifier is not found on the first run, tap the item by text "Finish a run" as the existing flows do, and name `today.rating.4` for the row in the P3 flow. No plan change is needed to approve.
- **Decision**: PENDING
