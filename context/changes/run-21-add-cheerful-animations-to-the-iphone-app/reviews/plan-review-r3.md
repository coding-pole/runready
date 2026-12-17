<!-- PLAN-REVIEW-REPORT -->
# Review of the plan for adding cheerful animations to the iPhone app

- **Plan**: context/changes/run-21-add-cheerful-animations-to-the-iphone-app/plan.md
- **Plan sha256**: sha256:788f79f35215ab7d2ba0df135769faaa72eacd14de10bd0b7624e485a4ca3b9e
- **Plan revision**: 3
- **Review round**: r3
- **Requirements sha256**: sha256:3da180c2f694699b04cfdeaf06dfe44fcc12647bf194333128ca78b0a4bc9cfa
- **Base**: 57c23d1c73a95923fe05f8de1b788ce159b360ef
- **Previous review**: reviews/plan-review-r2.md
- **Attempt**: plan-review-plan-review-a3
- **Mode**: Deep
- **Date**: 2026-12-17
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 0 observations
- **Blocking**: F9

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | F5 and F6 are fixed: one displayed snapshot covers theme, backdrop, rating, Edit week and quiet style; the capture flow starts at Welcome and ends on Today. |
| Lean Execution | PASS | Revision 3 changed only what the two rejections asked for. |
| Architectural Fitness | PASS | Timing stays in one design file and display values in ViewModels; no Domain, Data or Watch change. |
| Blind Spots | PASS | The held rating is replaced only when a reload ends, and a different final state replaces the held content. |
| Plan Completeness | WARNING | F9: the AC-5 flow taps an identifier that does not exist on screen until a menu is opened, so the step's check fails as written. |

## Grounding

Grounding: 26/26 paths ✓, 11/11 symbols ✓, brief↔plan ✓

Paths checked at base `57c23d1` in the worktree: the existing `**File**` paths of P1 to P5 (Today files, `RatingCardView.swift`, Design files, Welcome, Onboarding, Week, `RunReadyApp.swift`, `.maestro/flows/onboarding-demo.yaml`, `.maestro/capture/`). The twelve new files in M11 are intentional creations.

Symbols checked: `A11yID.Today.demoFinishRun = "today.demoFinishRun"` at `RunReady/Composition/A11yID.swift:43`; `today.completed` at `A11yID.swift:41`; `.disabled(viewModel.isSaving)` at `RunReady/Features/Today/RatingCardView.swift:108`; `private(set) var rating` and `rating = nil` in `load()` at `TodayViewModel.swift:26,114`; `showsEditWeek` at `TodayViewModel.swift:63-66` and `usesQuietStyle` at `TodayViewModel.swift:75-80`, both read the raw state or `weekPlan`; the welcome, `welcome.tryDemo` and onboarding identifiers of `.maestro/flows/onboarding-demo.yaml`. The ID `today.demoFinishRun` is a `Button` inside a `Menu` whose label is `today.demoBadge` (`RunReady/Features/Today/TodayHeader.swift:56-66`); existing flows open the menu first (`.maestro/flows/pilot-journey.yaml:37-40`, `.maestro/flows/rating-demo.yaml:11-12`).

Deep verification (done inline): riskiest claims were (1) the new displayed-snapshot list covers every value the views read beside `state`, (2) the capture flow can reach Welcome, (3) the new guards still pass at base and can fail, (4) the AC-5 flow can run as written. Claim 1 holds: the plan lists the five values and the held rating, and the raw `state`, `rating` and existing tests stay unchanged. Claim 2 holds: `clearState: true` and `welcome.tryDemo` exist. Claim 3 holds: the `-w` diff against the clean base adds nothing, and the two proving steps 2.10 and 3.8 are in Progress. Claim 4 fails: F9. Blast radius unchanged from r2.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria, so no `ui-qa` rows are needed |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings named in P5 |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs P1 to P5 are stable against plan-history/plan-r2.md |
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
| F5 | r2 | resolved | P2 `TodayViewModel` Intent: theme, backdrop, the rating card, `showsEditWeek` and `usesQuietStyle` follow `displayState`, the rating is replaced only when the reload finishes; `TodayEntranceTests` is extended and step 2.x covers it. Human note: approvals/002-plan.json. |
| F6 | r2 | resolved | P5 `.maestro/capture/motion-states.yaml` starts with `clearState: true` and covers Welcome, `welcome.tryDemo`, goal, week, preview and the plan reveal, ending on Today. |
| F7 | r2 | resolved | P1 `DesignMotion.swift` Intent now says the prototype is copied "in P1, before any value from it is used". |
| F8 | r2 | resolved | The guard uses `git diff -w`, allows the existing `.disabled(viewModel.isSaving)` line and has proving steps 2.10 and 3.8. The flow now names a control; that control is not reachable as written: new F9. |

## Findings

### F9 — The AC-5 flow taps a menu item that is not on screen at launch

- **Severity**: WARNING
- **Impact**: MEDIUM — the AC-5 automated check in P2 fails on its first run, and the implementer has to guess a different control
- **Dimension**: Plan Completeness
- **Location**: P2 `.maestro/flows/today-tap-during-entrance.yaml` and its Automated Verification bullet; P3 `.maestro/flows/rating-tap-during-hop.yaml`
- **AC**: AC-5
- **Detail**: The plan says to launch and then `tapOn` `today.demoFinishRun` with no wait before it. That identifier belongs to the "Finish a run" `Button` inside a `Menu` (`RunReady/Features/Today/TodayHeader.swift:56-66`). The menu items exist only after the menu is open, so a tap on that ID at launch finds nothing. Existing flows tap `today.demoBadge` first, then the item by text (`.maestro/flows/pilot-journey.yaml:37-40`). The first tap that is a Today control during the entrance is therefore `today.demoBadge`, and the menu item is a second tap. The contract also asserts `today.completed` with no wait, while `pilot-journey.yaml:41-43` uses `extendedWaitUntil` for the state after the run finishes. The P3 flow (tap a rating row during the hop) has the same dependency on reaching the rating card through that menu and does not say how.
- **Fix**: In P2, name `today.demoBadge` as the control tapped at once (it is visible during the entrance, with `waitToSettleTimeoutMs: 0` and no wait before it), then `tapOn` the "Finish a run" item by text as the existing flows do, and assert `today.completed` with `extendedWaitUntil`; in P3 say the flow reaches the rating card the way `.maestro/flows/rating-demo.yaml:11-12` does and taps the rating row with `waitToSettleTimeoutMs: 0`.
- **Decision**: PENDING
