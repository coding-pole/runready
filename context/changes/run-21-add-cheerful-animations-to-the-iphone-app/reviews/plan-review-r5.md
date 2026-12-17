<!-- PLAN-REVIEW-REPORT -->
# Review of the plan for adding cheerful animations to the iPhone app

- **Plan**: context/changes/run-21-add-cheerful-animations-to-the-iphone-app/plan.md
- **Plan sha256**: sha256:d27372fab3eeaec79918d242228ad80c5eabe4fd9c75f0bc9c847ae43fd6d9c9
- **Plan revision**: 5
- **Review round**: r5
- **Requirements sha256**: sha256:3da180c2f694699b04cfdeaf06dfe44fcc12647bf194333128ca78b0a4bc9cfa
- **Base**: 57c23d1c73a95923fe05f8de1b788ce159b360ef
- **Previous review**: reviews/plan-review-r4.md
- **Attempt**: plan-review-plan-review-a6
- **Mode**: Deep
- **Date**: 2026-12-17
- **Verdict**: REVISE
- **Findings**: 1 critical 0 warnings 1 observations
- **Blocking**: F11

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | Revision 5 differs from revision 4 only in line 7 (revision), line 311 (the recording command of P5) and the Progress rows; every AC-1 to AC-9 keeps its phase and mapping row. |
| Lean Execution | PASS | The revision changes one command and nothing else. |
| Architectural Fitness | PASS | No layer or boundary change; timing stays in `DesignMotion.swift`. |
| Blind Spots | FAIL | The new recording command hangs when it is run (F11). |
| Plan Completeness | PASS | The steps are runnable; the reset Progress rows of P1 to P4 are a small note (F12). |

## Grounding

Grounding: 26/26 paths ✓, 13/13 symbols ✓, brief↔plan ✓

Paths: the existing `**File**` paths of P1 to P5 exist at base `57c23d1`; the twelve new files in M11 are intentional creations. Symbols: `today.demoBadge` and `today.demoFinishRun` (`RunReady/Features/Today/TodayHeader.swift:60,66`, `RunReady/Composition/A11yID.swift:18,43`); `xcrun simctl io` offers `recordVideo` and stops on SIGINT (its usage text); the capture folder `.maestro/capture` exists in the worktree.

Deep verification (done inline): the riskiest claim is that revision 5's `set -m` makes `kill -INT $pid` stop the recorder. I ran the exact shell shape with `sleep 30` standing in for `simctl`, under `/bin/sh` (GNU bash 3.2.57, as on this Mac): `sh -c 'set -m; mkdir -p x && sleep 30 & pid=$!; sleep 1; kill -INT $pid; wait $pid; echo waited $?'` did not finish in 15 s and left `sleep 30` running. With `exec` before the recorder, or with `;` in place of `&&`, it finished in 1 s with `waited 130`. The other claims hold: the diff against `plan-history/plan-r4.md` touches only lines 7, 311 and the Progress rows, and every other step is unchanged.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria, so no `ui-qa` rows are needed |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings named in their step |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs P1 to P5 are stable against plan-history/plan-r4.md |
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
| F10 | r4 | accepted | approvals/004-plan.json approves F10: if Maestro cannot see the menu item by identifier, tap its text "Finish a run"; the P3 rating row is `today.rating.<score>`. The plan text is unchanged and the note covers it. |

## Findings

### F11 — The recording command of check 5.8 still hangs after `set -m`

- **Severity**: CRITICAL
- **Impact**: HIGH — step 5.8 is the only runnable check that produces the recording AC-2 and AC-9 depend on, and as written it never ends
- **Dimension**: Blind Spots
- **Location**: P5 Automated Verification, the recording bullet (plan.md:311), Progress row 5.8
- **AC**: AC-2
- **Detail**: In `sh -c 'set -m; mkdir -p ... && xcrun simctl io booted recordVideo ... & pid=$!; ...; kill -INT $pid; wait $pid; ...'` the `&` applies to the whole `mkdir && xcrun` list. `$!` is then the pid of the subshell that runs the list, not of `simctl`. `kill -INT $pid` reaches that subshell, which waits for its child and does not pass the signal on, so `simctl` keeps recording and `wait $pid` never returns. `set -m` fixes only the ignored-SIGINT problem of revision 4, not this one. I reproduced it with `sleep` in place of `simctl` (see Grounding): no exit within 15 s, the child still running.
- **Fix**: Make `$!` the pid of `simctl` itself, for example `sh -c 'set -m; mkdir -p .build/qa/run-21; xcrun simctl io booted recordVideo --force .build/qa/run-21/motion-demo.mp4 & pid=$!; sleep 2; maestro test .maestro/capture/motion-states.yaml; status=$?; kill -INT $pid; wait $pid; test $status -eq 0 && test -s .build/qa/run-21/motion-demo.mp4'` (`;` after `mkdir`, so only `simctl` is backgrounded). Keep `set -m`.
- **Decision**: PENDING

### F12 — Progress rows of P1 to P4 are reset although those phases are committed

- **Severity**: OBSERVATION
- **Impact**: LOW — the handoff says the runner requires the reset and the checkpoints carry forward, but the plan text no longer shows it
- **Dimension**: Plan Completeness
- **Location**: Progress, phases 1 to 4 (plan.md:342-387)
- **Detail**: Revision 4 had these rows checked with their commits (`bb82eff`, `90536d8`, `b61744a`, `fd8b390`); revision 5 shows them pending. The worktree head is `fd8b390` with the four checkpoints in its log. Whether the runner re-runs P1 to P4 or skips them is not stated in the plan. The code is unchanged, so a re-run is only wasted time.
- **Fix**: No plan change needed; the approver may confirm that the runner continues at P5.
- **Decision**: PENDING
