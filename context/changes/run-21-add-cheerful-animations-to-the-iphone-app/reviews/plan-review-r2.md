<!-- PLAN-REVIEW-REPORT -->
# Review of the plan for adding cheerful animations to the iPhone app

- **Plan**: context/changes/run-21-add-cheerful-animations-to-the-iphone-app/plan.md
- **Plan sha256**: sha256:f88cab0bb4ba4dce393041c3440e54d5f1b0991d4f14b3e995e0b463dbbfefd7
- **Plan revision**: 2
- **Review round**: r2
- **Requirements sha256**: sha256:3da180c2f694699b04cfdeaf06dfe44fcc12647bf194333128ca78b0a4bc9cfa
- **Base**: 57c23d1c73a95923fe05f8de1b788ce159b360ef
- **Previous review**: reviews/plan-review-r1.md
- **Attempt**: plan-review-plan-review-a2
- **Mode**: Deep
- **Date**: 2026-12-17
- **Verdict**: REVISE
- **Findings**: 0 critical 2 warnings 2 observations
- **Blocking**: F5, F6

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | WARNING | F6: the AC-2 recording flow omits Welcome and setup. F5: a reload still makes the card, theme and Edit week link jump (AC-9). |
| Lean Execution | PASS | Five phases map to the areas of the ticket; docs and the capture flow serve the manual ACs. |
| Architectural Fitness | PASS | Timing in one design file, display values in ViewModels, no Domain, Data or Watch change, as AGENTS.md asks. |
| Blind Spots | WARNING | F5: `displayState` covers only the state, not the values read beside it. F8: the input guard can trip on moved existing lines. |
| Plan Completeness | PASS | F7 and F8: stale wording and an under-specified tap flow. The timing guard now runs (checked below). |

## Grounding

Grounding: 22/22 paths ✓, 9/9 symbols ✓, brief↔plan ✓

Paths checked at base `57c23d1` in the worktree: the existing `**File**` paths of P1 to P5 (the Today files including `TodayViewModel+Display.swift`, `TodayViewModel+Completed.swift`, `TodayHeader.swift`, `RatingCardViewModel.swift`; `RunReady/Design/DesignShape.swift`, `DesignButtonStyle.swift`, `DesignChoiceStyle.swift`, `ProgressSegments.swift`; the Welcome, HealthAccess, Onboarding and Week files; `RunReady/RunReadyApp.swift`; `.maestro/capture/`). The twelve new files in M11 are intentional creations. The prototype exists outside the repository at `/Users/polszacki/Developer/CodingPole/runready-design-handoff/mockups/motion-batch-1.html`.

Symbols checked: the timing guard run against the clean base returns "no match" (exit 0), so it passes at base; the can-fail line exits 0 on a line that adds a spring; the `.maestro/flows` removal guard exits 0 on a clean tree; `TodayViewModel.load()` sets `state = .loading` and `rating = nil` at `RunReady/Features/Today/TodayViewModel.swift:113-114`; `theme` and `backdrop` read the raw `state` (`TodayViewModel+Display.swift:57-79`); `showsEditWeek` is false while loading (`TodayViewModel.swift:63-66`); `designBackdrop` and `themedScreen` are applied in `RecommendationTodayContent.swift:23-25`; `@Suite struct TodayViewModelTests {}` at `RunReadyTests/TodayViewModelTests.swift:30`; Maestro flows launch Demo Mode with `launchApp` arguments (`.maestro/flows/today-demo.yaml`).

Deep verification (done inline): riskiest claims were (1) the diff-based guard passes at base and can fail, (2) `displayState` and `entranceID` make a reload invisible, (3) the capture flow gives the manual evidence for AC-2 and AC-9, (4) the existing `.disabled(` and `allowsHitTesting(false)` lines do not trip the new guards. Claim 1 holds. Claim 2 holds for `state` only: F5. Claim 3 fails for Welcome and setup: F6. Claim 4 holds at base, but an edited existing line becomes an added line: F8. Blast radius: moving `designBackdrop`, `themedScreen` and `designTheme` into `TodayView` also affects `QuietTodayContent`, which the plan names. Brief and plan agree on phases, skills, scope and decisions.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria, so no `ui-qa` rows are needed |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings named in P5 |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs P1 to P5 are stable against plan-history/plan-r1.md |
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
| F1 | r1 | resolved | The guard now reads only added lines (`git diff` against the base plus untracked files, excluding `DesignMotion.swift`, `*PreviewSupport.swift`, `*PreviewScenario.swift`) in P1 to P5, and P1 step 1.6 proves it can fail. Run against the clean base it exits 0. |
| F2 | r1 | resolved | Approach 7 and P2 make `entranceID` keep its identity through a reload and add `displayState`; `TodayEntranceTests` covers X, loading, X. The remaining gap in the values read beside `state` is new: F5. Human note: approvals/001-plan.json required this. |
| F3 | r1 | resolved | P2 and P3 add `today-tap-during-entrance.yaml` and `rating-tap-during-hop.yaml` with `waitToSettleTimeoutMs: 0`, plus the input-blocking guard (steps 2.8, 2.9, 3.6, 3.7). Detail gaps are F8. |
| F4 | r1 | resolved | P1 copies the prototype and starts the motion README (step 1.7) and the README cites the owner's message. A stale sentence remains: F7. |

## Findings

### F5 — A reload keeps the displayed state but not the values read beside it

- **Severity**: WARNING
- **Impact**: MEDIUM — the screen still jumps on every foreground or plan reload, which AC-9 forbids, and the new unit test cannot see it
- **Dimension**: Blind Spots
- **Location**: P2 `TodayViewModel` / `TodayViewModel+Display.swift` (`displayState`), P3 `CompletedTodayContent`
- **AC**: AC-9
- **Detail**: P2 makes the views read `displayState`, but the other values the views read are computed from the raw `state` or reset by `load()`. `load()` sets `rating = nil` at `TodayViewModel.swift:114`, and `compactRating` (`RecommendationTodayContent.swift:~84`), `QuietTodayContent.swift:68` and `CompletedTodayContent.swift:12` read `viewModel.rating`, so the rating card vanishes and returns on every reload. `theme` (`TodayViewModel+Display.swift:57-61`) and `backdrop` (`:67-79`) return neutral and `.dottedRing` for raw `.loading`, which would swap the persistent theme and shape host to the ring and back, although the plan says the shape host never tears down. `showsEditWeek` (`TodayViewModel.swift:63-66`) is false while loading, so the Edit week link in `TodayHeader.swift:31` blinks. `usesQuietStyle` switches on raw `state`. The plan's test asserts identity and displayed content only.
- **Fix**: In P2, say that `theme`, `backdrop`, `usesQuietStyle`, `showsEditWeek` and the rating card used by the views are derived from the held display (or the held state) while a reload runs, and extend `TodayEntranceTests` to assert them across ready, reload, same decision. Say what happens when the reload ends with a different state (the new state replaces it, a failure shows `.failed`) and that a reload on a new `LocalDay` does not hold yesterday's decision.
- **Decision**: PENDING

### F6 — The recording flow named for AC-2 and AC-9 leaves out Welcome and setup

- **Severity**: WARNING
- **Impact**: MEDIUM — the manual checks AC-2 and AC-9 say the recording shows all six areas, but two of them cannot be on it
- **Dimension**: End-State Alignment
- **Location**: P5 `.maestro/capture/motion-states.yaml`; Acceptance Mapping AC-2, AC-9; Manual Verification 5.10 and 5.15
- **AC**: AC-2
- **Detail**: The capture flow goes "through Go run, Go easy, Rest up, a finished run rated Good, Week and Edit week". Manual step AC-2 says the recording shows "Today, rating, Welcome, setup, Week and Edit week", and AC-9 asks for Welcome to setup and between setup steps. Welcome and onboarding start from a clean launch without Demo Mode or the fixture arguments (`.maestro/flows/onboarding-demo.yaml` taps `welcome.tryDemo`, then the goal, week and preview steps). A reviewer watching the recording would find two areas missing and the AC-9 transitions for setup unchecked.
- **Fix**: Add Welcome, Try Demo, the goal, week and preview steps (the identifiers in `onboarding-demo.yaml`) to `motion-states.yaml`, in a first launch with `clearState: true`, or add a second capture flow and extend the recording command to cover it.
- **Decision**: PENDING

### F7 — P1 still says the prototype is copied in P5

- **Severity**: OBSERVATION
- **Impact**: LOW — a contradiction that an implementer would settle from the later text; no approval needed
- **Dimension**: Plan Completeness
- **Location**: P1 `DesignMotion.swift` Intent
- **Detail**: The Intent says the `MOTION` numbers come from the prototype "copied into `context/design/motion/` in P5". The next File block and Technical Assumptions say P1, and step 1.7 checks it in P1. The numbers are then taken from the external file before the copy if the implementer follows the first sentence.
- **Fix**: Change "in P5" to "in P1, before any value is used".
- **Decision**: PENDING

### F8 — The AC-5 flow names no control, and the input guard can trip on moved lines

- **Severity**: OBSERVATION
- **Impact**: LOW — it can cost the implementer a repair round but does not change the design
- **Dimension**: Plan Completeness
- **Location**: P2 `today-tap-during-entrance.yaml`, P2 and P3 input-blocking guard
- **AC**: AC-5
- **Detail**: P2 says the flow taps "a Today control and the Week tab" without an identifier, and tapping the Week tab does not show that Today's own action takes a tap; AC-5 is about Today's action and buttons. The guard also reads added lines, so an existing `.disabled(viewModel.isSaving)` (`RatingCardView.swift:108`) that P3 re-indents or moves into the travelling container counts as added and fails step 3.6, and the same can happen to existing `.disabled(` lines in Today files.
- **Fix**: Name the control (for example the rationale or Edit week link by its identifier in `A11yID`) in the flow, and note that an existing `.disabled(` line moved unchanged is checked by hand and is not a failure, or exclude `RatingCardView.swift:108`'s pattern by anchoring the guard to `.disabled(` lines with new content.
- **Decision**: PENDING
