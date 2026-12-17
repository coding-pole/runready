<!-- IMPL-REVIEW-REPORT -->
# Implementation review: iPhone pilot release validation and TestFlight delivery

- **Plan**: context/changes/run-16-iphone-pilot-release-validation-and-testflight-delive/plan.md
- **Plan sha256**: sha256:c2293659f5e4c911f4d00b97e41dbcdac2d84a2817db1e93da95c7bccc4aedbc
- **Head**: b5200474634ff8333861da4be710190edd1bbd2d
- **Base**: a49512c9fb357d033d43294738a2c43e504e043a
- **Code tree**: sha256:692ccb9e60e4b0bbc1ccada4a38c82f7d256dc1225de21bdbf48d9be7a123ca8
- **Snapshot**: sha256:d19def597577103a2b0fa524d19467bb923d188d313797a86c297c313ba50258
- **PR**: #10
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3
- **Previous review**: reviews/impl-review-c5f17cc.md
- **Attempt**: impl-review-impl-review-a2
- **Date**: 2026-12-17
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 1 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | Automated ACs keep their scripts or tests. Manual ACs map to checklist steps whose texts match the app source (see Evidence). |
| Plan Adherence | PASS | All planned files changed. The R1 and R2 repairs touched only the checklist and the release script. |
| Scope Discipline | PASS | No app source changed since the first review. |
| Safety & Quality | PASS | The script now checks binary plists and the icon by what the build uses. |
| Architecture | PASS | Unchanged from the first review. |
| Standards & Patterns | PASS | No Swift changes in the repairs. |
| Success Criteria | PASS | Local check passed at the verified commit and binds to this code tree. |

## Evidence

Diff: 16 files, a49512c..b520047; plan files 12/12 changed

CI at review: not collected (no checks configured in the MVP)

Local check evidence/local-check-7599a7a.json passed and its tree equals the head tree (M2).

- N2 trace: the open-app path runs `IngestCompletedRuns` on every Today load (RunReady/Features/Today/TodayViewModel.swift:118). With the second run still returned by Health the read is non-empty, so `reconcileRemoved` marks the deleted run removed (Packages/RunReadyKit/Sources/Domain/Rating/IngestCompletedRuns.swift:46-47, 77-80). The ledger drops removed runs from ratings (Packages/RunReadyKit/Sources/Data/Persistence/LiveWorkoutLedgerRepository.swift:123), so the "Yesterday felt good" chip goes. Foreground return reloads (TodayViewModel.swift:134-136). The step is sound.
- Step 13: the second run ends today, after the detection start was set in step 4 or 5, so it is ratable (IngestCompletedRuns.swift:53). The day window is yesterday to today, matching the deadline stated at checklist line 13. Launch runs `load()`, so the card shows on first open after the update (TodayViewModel+Completed.swift:25-36). The card is the full one under "Run done.".
- Step 4: with access denied all four reads are empty, so `AssembleRecoveryInputs` throws `healthUnavailable` (Packages/RunReadyKit/Sources/Domain/Health/AssembleRecoveryInputs.swift:33-35), shown as "Check Health access" with the quoted message (RunReady/Features/Today/TodayViewModel+Display.swift:84-87). A today-only plan has a run scheduled today, so the check reads Health. Step 5 "Try again" is `retryLabel` (TodayViewModel.swift:32).
- Quoted texts checked against source: "Go run.", "Go easy.", "Rest up." (Display.swift:170-172); the three action lines (:186-188); "Run done.", "You said it felt good.", "Felt good" and "Yesterday felt good" (TodayViewModel+Completed.swift:48, 55, 57, 76); "How did it feel?" (RatingCardViewModel.swift:53); "Later" and the five choices (RatingCardViewModel.swift:21, 34); "Your call.", "Not enough data for a recommendation.", "Still learning your normal." (Display.swift:146, 156); "Finish a run", "Next day" (TodayHeader.swift:59-61); "Use my Health data", "Read your Health data", "See my plan", "Save my plan".
- `sh scripts/release/verify-release-config.sh`, run once at the head: every line PASS except "PENDING-HUMAN AppIcon image missing", and the Watch smoke test passed. Exit was clean.
- Not re-run: the other scripts, Maestro, the archive and the Xcode tests. I relied on the runner's evidence.
- No manual AC is recorded as done. All need a physical iPhone, signing, TestFlight or human runners.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Verified candidate 7599a7a, head b520047. |
| M2 | pass | Local check binds to this code tree. |
| M3 | pass | P1 c868777, P2 e019601, P3 56ca03c. |
| M4 | pass | Every changed path is in scope. |
| M5 | pass | All planned files changed. |
| M6 | advisory | Same four support files as the first review, each called for by the plan text. Accepted. |
| M7 | advisory | Agent-chosen commands are the plan's scripts and profile commands, and each exercises its row. |
| M8 | pass | Automated ACs ran and passed. |
| M9 | pass | New behavior has tests. |

## Prior Findings

| ID | Source review | Status | Evidence |
| --- | --- | --- | --- |
| F1 | reviews/impl-review-c5f17cc.md | persists | scripts/release/verify-release-config.sh:72 still prints PENDING-HUMAN until the owner adds the icon. |

## Feedback Items

| ID | Status | Evidence |
| --- | --- | --- |
| FB1.1 | verified | context/release/pilot-checklist.md:10-13, 67 describe Welcome, Continue, the prompt, setup, today and tomorrow, and the Watch history need. Texts match source. |
| FB1.2 | verified | context/release/pilot-checklist.md:67-68 expect "Check Health access" and "Try again", matching Display.swift:84 and TodayViewModel.swift:32. |
| FB1.3 | verified | Demo steps and runner sessions come first (checklist :29-59), the deletion is last (:84), the run 2 deadline is at :13, build 2 goes up at step 13 (:76), and the rating card checks come after the run (:73). |
| FB1.4 | verified | scripts/release/verify-release-config.sh:33 converts plists with plutil and searches the XML. |
| FB1.5 | verified | scripts/release/verify-release-config.sh:69-76 passes only when the built Info.plist names AppIcon, keeps PENDING-HUMAN with no image, and fails otherwise. Checklist :21 says no transparency. |
| FB2.1 | verified | Checklist :47-49 say to include Tuesday and show the last walkthrough screen. One walkthrough section remains (:39-43). N1 (:83) mentions the second run's card. |

## Findings

### F1 — Upload will be rejected until the owner adds the icon image
- **Severity**: OBSERVATION
- **Impact**: LOW — the archive builds but App Store Connect rejects it until the 1024 px icon exists. The plan accepts this (Q-1).
- **Dimension**: Success Criteria
- **Location**: scripts/release/verify-release-config.sh:72
- **Carried from**: reviews/impl-review-c5f17cc.md F1
- **Detail**: The check prints PENDING-HUMAN and does not fail the script, as planned. Checklist step 0.1 puts the icon first.
- **Fix**: None needed in this PR. The owner supplies the image.
- **Decision**: PENDING
