<!-- PLAN-REVIEW-REPORT -->
# Plan review r8: onboarding creates a saved weekly plan

- **Plan**: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md
- **Plan sha256**: sha256:cb9837591c9f47b59881541e2a7b366b0f32b732351ca21962e2b3e108a03a3f
- **Plan revision**: 8
- **Review round**: r8
- **Requirements sha256**: sha256:5cb9078cce74f3eccf72900a352426eef5ec5f583dd197a9be614ad43a304a3b
- **Base**: 01b5de7f017ab0e7f0cc7b0c70e6898e004f28ee
- **Previous review**: reviews/plan-review-r7.md
- **Attempt**: plan-review-plan-review-a8
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 2 observations
- **Blocking**: F22

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | AC-1 through AC-9 have implementation and test mappings; the shortfall follows the frozen technical notes. |
| Lean Execution | PASS | The minimal read-only Week screen serves AC-6; snapshot exclusions are retained. |
| Architectural Fitness | PASS | Domain protocols, actor-backed stores and separate Demo composition follow the intended boundaries. |
| Blind Spots | PASS | Load errors have typed paths and tests; the stale-week risk remains accepted as F7. |
| Plan Completeness | WARNING | The new iPhone states lack the required design references and token instructions (F22). |

## Grounding

Grounding: 10/10 paths ✓, 8/8 symbols ✓, brief↔plan ✓

At the base, checked `RunReady/Composition/DemoDependencies.swift:15`, `RunReady/Composition/LiveDependencies.swift:5`, `RunReady/Composition/LaunchConfiguration.swift:7`, `RunReady/Features/Today/TodayView.swift:148`, `RunReady/Features/Today/TodayViewModel.swift:100`, `RunReady/RunReadyApp.swift:14`, `RunReadyTests/TodayLiveStatesTests.swift:118`, `RunReadyTests/TodayViewModelTests.swift:31`, `RunReadyTests/DemoCompositionTests.swift:12`, and `project.yml:29`. Verified the source protocol, its dependency key, the recovery repository key, Demo and live factories, test-session flag, router phase and XcodeGen source lists. P5–P8 regenerate before builds; P3 and P8 define and test thrown load errors. Caller search covered the changed source and factory patterns; new files in M11 are intentional. The riskiest checks were project inclusion, propagation of persistence failures, and explicit Today dependency setup. The reviewer performed deep verification directly; the available subagent runtime disallows further delegation.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner plan validation. |
| M2 | pass | No UI-marked criteria. |
| M3 | pass | Automated mappings run in their steps. |
| M4 | pass | No manual mappings. |
| M5 | pass | File paths inside scope. |
| M6 | pass | Stable IDs against plan-r1. |
| M7 | pass | Snapshot pins match. |
| M8 | pass | Each step has a runnable check. |
| M9 | pass | Brief exists. |
| M10 | pass | Exclusions are retained. |
| M11 | advisory | Missing base paths are planned new files. |
| M12 | pass | NFR-1 and NFR-2 cited. |

## UI QA States

No ui-qa rows.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F20 | r7 | resolved | P5–P8 automated verification runs `xcodegen generate` first. |
| F21 | r7 | resolved | P3 specifies typed throws and mapping; P8 tests a failure as failed rather than no plan. |
| F16 | r4 | accepted | approvals/007-plan.json retains acceptance. |
| F7 | r1 | accepted | approvals/007-plan.json retains acceptance. |

## Findings

### F22 — The new iPhone screens lack their design contract
- **Severity**: WARNING
- **Impact**: MEDIUM: implementation can pass its tests while producing screens without the specified visual guidance, requiring rework.
- **Dimension**: Plan Completeness
- **Location**: Phase 7 (P7), Phase 8 (P8)
- **AC**: AC-2
- **Detail**: The user-supplied repository instructions require the design README, frame IDs and token values when planning iPhone views. `context/design/screens/SCREENS.md` identifies S-03–S-06, S-14–S-15 and S-25, S-28–S-30 for this change; S-18 is relevant guidance for the minimal Week screen. The plan cites no frame IDs or token source and gives no design-gap account for the new launch failure state. The frames are draft visual guidance, and their content must not expand the frozen scope; `context/design/README.md` says not to add draft frames to ticket design_refs. This finding asks for plan guidance, not ticket design_refs or RUN-11 features.
- **Fix**: Inspect the relevant light and dark frames and tokens, cite applicable S-nn IDs in the plan, specify token-based implementation and report unframed or conflicting states while preserving frozen scope.
- **Decision**: PENDING

### F16 — Progress row 9.3 still describes a gating relaunch check
- **Severity**: OBSERVATION
- **Impact**: LOW: wording only.
- **Dimension**: Plan Completeness
- **Location**: Progress, row 9.3
- **Carried from**: r4 F16
- **Detail**: Row 9.3 describes relaunch as gating; the approver accepted the wording and the phase text governs.
- **Fix**: Keep as is.
- **Decision**: ACCEPTED
- **Decided by**: approvals/007-plan.json

### F7 — A saved week ends and the runner is stuck until RUN-11
- **Severity**: OBSERVATION
- **Impact**: LOW: acknowledged risk owned by RUN-11.
- **Dimension**: Blind Spots
- **Location**: Technical Assumptions, Phase 7 (P7)
- **Carried from**: r1 F7
- **Detail**: After the saved week ends Today has no next session and no re-entry to onboarding. The approver chose to retain this behavior.
- **Fix**: Keep as is.
- **Decision**: ACCEPTED
- **Decided by**: approvals/007-plan.json
