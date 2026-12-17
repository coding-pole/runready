<!-- IMPL-REVIEW-REPORT -->
# Implementation review: iPhone pilot release validation and TestFlight delivery

- **Plan**: context/changes/run-16-iphone-pilot-release-validation-and-testflight-delive/plan.md
- **Plan sha256**: sha256:c2293659f5e4c911f4d00b97e41dbcdac2d84a2817db1e93da95c7bccc4aedbc
- **Head**: c5f17ccc66e27e96ab74c53ed5c70ba53079b639
- **Base**: a49512c9fb357d033d43294738a2c43e504e043a
- **Code tree**: sha256:5b59a0762840e06f2f53e6a1115712ccc3a10e556b01d041c8162d4bc44247a2
- **Snapshot**: sha256:d19def597577103a2b0fa524d19467bb923d188d313797a86c297c313ba50258
- **PR**: #10
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3
- **Previous review**: none
- **Attempt**: impl-review-impl-review-a1
- **Date**: 2026-12-17
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 1 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | Automated ACs 2, 3, 4, 9, 15 each have a script or test that targets them. Manual ACs (1, 5-8, 10-14) have checklist steps that match the plan's Acceptance Mapping. |
| Plan Adherence | PASS | 12 of 12 planned files changed. Four unlisted files are small, plan-consistent support files (M6). |
| Scope Discipline | PASS | No app source changed. Only config, assets, scripts, one test file, a flow and the checklist. |
| Safety & Quality | PASS | No required-reason API use found, so the empty manifest is sound. The scan prints rule names only, never matched text. Signing team lives in a git-ignored file. |
| Architecture | PASS | Removing the Watch dependency at project.yml:54-57 leaves the Watch target intact. The Domain and Data layers are untouched. |
| Standards & Patterns | PASS | Test uses Swift Testing and `DependencyKey` contexts. No `print`, `try!` or `Date()` was added to Swift code. |
| Success Criteria | PASS | Targeted rows and the local check passed. See Evidence. |

## Evidence

Diff: 16 files, a49512c..c5f17cc; plan files 12/12 changed

- Local check evidence/local-check-56ca03c.json passed. The code tree equals the PR head's tree (M2).
- CI at review: evidence/ci-c5f17cc.json passed (no checks configured in the MVP).
- Targeted checks P1 to P3 all passed. P2 records a break check: tampering with RunReady/Composition/LiveDependencies.swift turned ReleaseLivePathTests red.
- AC-2: scripts/release/verify-release-config.sh:19-24 asserts no Watch folder, no watchkitapp bundle and no watchkitapp text in the archived app. The Watch smoke test runs at :70-76. project.yml no longer lists the Watch target as an app dependency.
- AC-15: RunReadyTests/ReleaseLivePathTests.swift:55-70 asserts that all 10 live dependencies come from Data. A companion test shows the predicate can fail. scripts/release/check-live-path.sh adds a static guard with a self-test.
- AC-9: scripts/release/scan-tracked-files.sh:30-38 holds the rules and :55-83 the self-test, which plants one sample per rule.
- AC-3: .maestro/flows/pilot-journey.yaml runs setup, Today, rating, next day, week edit and the missingSleep branch with assertNotVisible on today.category.
- Not re-run by this review: the scripts, the simulator flows and the archive. I relied on the runner's evidence.
- No manual AC is recorded as done. None can be: they need a physical iPhone, Apple signing, TestFlight or human runners.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Verified candidate 56ca03c, head c5f17cc. |
| M2 | pass | Local check binds to this code tree. |
| M3 | pass | P1 c868777, P2 e019601, P3 56ca03c. |
| M4 | pass | Every changed path is in scope. |
| M5 | pass | All planned files changed. |
| M6 | advisory | .gitignore, Config/Signing.example.xcconfig, AppIcon.appiconset/Contents.json and record-walkthrough.sh are not listed as phase Files. Each is called for by the plan text (signing xcconfig, icon slot, AC-12 recorder), so I judged them acceptable. |
| M7 | advisory | All agent-chosen commands are the scripts or profile commands the plan names. Each actually exercises its row. The delete-guard rows are a sound extra. |
| M8 | pass | Automated ACs ran and passed in their steps. |
| M9 | pass | New behavior (live path) comes with ReleaseLivePathTests. |

## Prior Findings

| ID | Source review | Status | Evidence |
| --- | --- | --- | --- |
| none | none | resolved | first review |

## Findings

### F1 — Upload will be rejected until the owner adds the icon image
- **Severity**: OBSERVATION
- **Impact**: LOW — the merger should know that the archive builds but App Store Connect rejects it until the 1024 px icon exists. The plan accepts this (Q-1).
- **Dimension**: Success Criteria
- **Location**: scripts/release/verify-release-config.sh:62
- **Detail**: The icon check prints PENDING-HUMAN and does not fail the script, as planned. Checklist step 0.1 puts the icon first. AC-1 cannot start before it is done.
- **Fix**: None needed in this PR. The owner supplies the image.
- **Decision**: PENDING
