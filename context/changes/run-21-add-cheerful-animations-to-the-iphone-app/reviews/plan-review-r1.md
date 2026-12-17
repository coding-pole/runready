<!-- PLAN-REVIEW-REPORT -->
# Review of the plan for adding cheerful animations to the iPhone app

- **Plan**: context/changes/run-21-add-cheerful-animations-to-the-iphone-app/plan.md
- **Plan sha256**: sha256:c879d83a92c51bdc3add5e40f40373dad03fd6096762b39790d1fcc7009a4a07
- **Plan revision**: 1
- **Review round**: r1
- **Requirements sha256**: sha256:3da180c2f694699b04cfdeaf06dfe44fcc12647bf194333128ca78b0a4bc9cfa
- **Base**: 57c23d1c73a95923fe05f8de1b788ce159b360ef
- **Previous review**: none
- **Attempt**: plan-review-plan-review-a1
- **Mode**: Deep
- **Date**: 2026-12-17
- **Verdict**: REVISE
- **Findings**: 1 critical 2 warnings 1 observations
- **Blocking**: F1, F2, F3

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | WARNING | F3: the only automated evidence for AC-5 asserts constants, not that the action is tappable. F2: entrance identity as designed replays on every reload (AC-9). |
| Lean Execution | PASS | Five phases map to the six areas of the ticket; docs and the capture flow serve the manual ACs. |
| Architectural Fitness | PASS | Timing in one design file, ViewModel display values, DesignMotion in `RunReady/Design/`, no Domain, Data or Watch change, matching AGENTS.md. |
| Blind Spots | WARNING | F1: the timing guard fails on code that exists at base. F2: `load()` sets `.loading` first. |
| Plan Completeness | FAIL | F1: the guard command in every phase cannot pass as written. |

## Grounding

Grounding: 24/24 paths ✓, 10/10 symbols ✓, brief↔plan ✓

Paths checked at base `57c23d1` in the worktree: every existing `**File**` path of P1 to P5 (`RunReady/Design/DesignButtonStyle.swift`, `DesignChoiceStyle.swift`, `DesignShape.swift`, `ProgressSegments.swift`; the Today, Welcome, HealthAccess, Onboarding and Week files; `RunReady/RunReadyApp.swift`; `.maestro/capture/today-states.yaml`). The new files named in M11 are intentional creations.

Symbols checked: all nine suites named in `-only-testing` (`TodayViewModelTests` through `WeekCompletionTests`) are declared `@Suite struct X {}` under `RunReadyTests/`; `TodayViewModel.load()` sets `state = .loading` at `RunReady/Features/Today/TodayViewModel.swift:113`; `usesQuietStyle` at `TodayViewModel.swift:75`; `TodayView` switches the content at `RunReady/Features/Today/TodayView.swift:25-30`; `RecommendationTodayContent` owns `designBackdrop` and `themedScreen` (lines ~23-25); the profile `build` command matches the plan's xcodebuild line; the prototype file exists at `/Users/polszacki/Developer/CodingPole/runready-design-handoff/mockups/motion-batch-1.html`; no `.animation` or `withAnimation` exists in `RunReady/`; Maestro flows have no timeouts (only capture flows use `extendedWaitUntil`).

Deep verification (done inline): riskiest claims were (1) the guard grep passes at base, (2) a reload yields a stable entrance identity, (3) Maestro `assertVisible` survives a perpetual ring. Claim 1 is false: `RunReady/Features/Week/EditWeekPreviewSupport.swift:47` and `RunReady/Features/Onboarding/OnboardingPreviewSupport.swift:44,48` call `Task.sleep`, so every phase guard fails. Claim 2 is false as designed (F2). Claim 3 holds: the flows only assert identifiers. Blast radius: moving `designBackdrop` and `themedScreen` out of `RecommendationTodayContent` also affects `QuietTodayContent`, covered by the plan. Brief and plan agree on phases, skills, scope and decisions.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `ui-qa` rows needed; no `(UI)` criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings named in P5 |
| M5 | pass | Every File path is inside scope |
| M6 | skipped | First review round |
| M7 | pass | Ticket and document pins match the snapshot |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | pass | All six exclusions are carried |
| M11 | advisory | Nine paths are new files or the new `context/design/motion/` folder, all intentional; no wrong path to existing code |
| M12 | pass | NFR-1 and NFR-2 are cited |

## UI QA States

No `ui-qa` rows: the snapshot has no `(UI)` criteria and the runner parsed no states.

## Prior Findings

None on the first round.

## Findings

### F1 — The timing guard fails on code that already exists

- **Severity**: CRITICAL
- **Impact**: HIGH — checks 1.4, 2.5, 3.3, 4.4 and 5.5 can never pass, so each phase stalls or the implementer weakens the guard, which AGENTS.md forbids
- **Dimension**: Plan Completeness
- **Location**: P1 to P5 Automated Verification (the `sh -c '! grep -rnE ...'` guard)
- **Detail**: The P1 and P5 guard scans all of `RunReady` and the P2 to P4 guard scans `RunReady/Features` and `RunReadyApp.swift`. The pattern includes `Task\.sleep`. At base, `RunReady/Features/Week/EditWeekPreviewSupport.swift:47` and `RunReady/Features/Onboarding/OnboardingPreviewSupport.swift:44` and `:48` contain `try? await Task.sleep(for: .seconds(3600))` (preview-only suspension). Both files sit in allowed scope. The guard therefore matches and returns non-zero in every phase before any change is made.
- **Fix**: Narrow the guard to what the plan means: exclude `*PreviewSupport.swift` (add `--exclude=*PreviewSupport.swift`), or drop `Task\.sleep` from the pattern and state that preview suspensions are exempt. Say which in Technical Assumptions.
- **Check**: M8
- **Decision**: PENDING

### F2 — Entrance identity is `nil` during every reload, so the entrance replays

- **Severity**: WARNING
- **Impact**: MEDIUM — the replay contradicts AC-9 (an animation that restarts) and the approach decision 7
- **Dimension**: Blind Spots
- **Location**: P2 `TodayViewModel.entranceID` and `onChange`; Technical Assumptions (a reload still shows `.loading`)
- **AC**: AC-9
- **Detail**: `load()` sets `state = .loading` before it resolves (`TodayViewModel.swift:113`), and the plan defines `entranceID` as `nil` for loading and tests exactly that. The view plays the entrance "only when it changes (`onChange`)". On a reload (plan change, foreground) the value goes X, `nil`, X, which is two changes, so the entrance replays although the plan says "equal across a reload that returns the same decision". The plan's unit test would pass (it compares two decisions) while the view still replays. The fallback in Technical Assumptions (show the ring only when no decision is on screen) is optional and left to P2 to try.
- **Fix**: Make it part of P2: keep the last non-nil identity and have the view compare against it (or hold the previous decision during a reload), and test the sequence X, loading, X in `TodayEntranceTests` as "no entrance". Remove the optional wording.
- **Decision**: PENDING

### F3 — The AC-5 evidence does not show the action is usable at once

- **Severity**: WARNING
- **Impact**: MEDIUM — AC-5 is `verify: test`, but the test only checks constants, so the AC can fail with every check green
- **Dimension**: End-State Alignment
- **Location**: Acceptance Mapping AC-5, P2 `TodayEntranceTests`
- **AC**: AC-5
- **Detail**: The test asserts opacity at least 0.6 and card travel at most 13 pt. Nothing proves the buttons are hit-testable and not disabled during the entrance (for example an `.allowsHitTesting(false)` or a disabled state left on by the transition), and no Maestro step taps during an entrance.
- **Fix**: Add a Maestro tap on the primary action immediately after the entrance starts to an existing-style flow check in P2 (a new flow under `.maestro/flows`, no change to existing ones), or state in the mapping that AC-5 is covered by the constants plus the existing `today-demo` flow, which taps without waiting, and have the implementer confirm that flow taps right after launch.
- **Decision**: PENDING

### F4 — AC-1 evidence is written by the same phase that is verified

- **Severity**: OBSERVATION
- **Impact**: LOW — a point for the approver, not a blocker
- **Dimension**: Plan Completeness
- **Location**: Acceptance Mapping AC-1, P5 Manual Verification
- **AC**: AC-1
- **Detail**: AC-1 is satisfied by a README that P5 itself writes, saying the owner chose the A variants. The prototype lives outside the repository, and P1 uses its numbers before it is copied in P5. The real approval is the owner's message on 2026-12-17, which is not a recorded approval.
- **Fix**: Copy the prototype in P1 so the numbers are checkable early, and keep the owner's confirmation as the manual step.
- **Decision**: PENDING
