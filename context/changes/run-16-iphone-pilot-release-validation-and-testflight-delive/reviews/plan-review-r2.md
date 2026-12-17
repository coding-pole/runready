<!-- PLAN-REVIEW-REPORT -->
# Plan review r2: iPhone pilot release validation and TestFlight delivery

- **Plan**: context/changes/run-16-iphone-pilot-release-validation-and-testflight-delive/plan.md
- **Plan sha256**: sha256:7cfa33cbd413cbca83b9ba81319fdbce60459f5076ce8c07bc458ee4ec9fde66
- **Plan revision**: 2
- **Review round**: r2
- **Requirements sha256**: sha256:d19def597577103a2b0fa524d19467bb923d188d313797a86c297c313ba50258
- **Base**: a49512c9fb357d033d43294738a2c43e504e043a
- **Previous review**: reviews/plan-review-r1.md
- **Attempt**: plan-review-plan-review-a2
- **Mode**: Deep
- **Date**: 2026-12-16
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 0 observations
- **Blocking**: F6

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | All 15 ACs mapped; the journey texts follow from the code (see Grounding). Nothing signs, uploads or installs on a device. |
| Lean Execution | PASS | Three phases, each tied to ACs; no Domain, Data or Watch change. |
| Architectural Fitness | PASS | One-line dependency removal at `project.yml:53`; signing follows the `Secrets.xcconfig` include pattern. |
| Blind Spots | WARNING | The live-path test asserts a `-route` launch reaches the launch gate; the code sends it to Demo (F6). |
| Plan Completeness | PASS | Steps are runnable from the text; the one wrong claim sits in the Blind Spots finding F6. |

## Grounding

Grounding: 8/8 paths ✓, 9/9 symbols ✓, brief↔plan ✓

Checked: `project.yml:53`; `RunReady/Composition/LaunchConfiguration.swift:15-30`; `RunReady/Navigation/AppRouter.swift:109-128` and `:60-66`; `RunReadyTests/DeepLinkTests.swift:41-56`; `RunReady/RunReadyApp.swift:40-95`; `RunReady/Composition/LiveDependencies.swift`; `Packages/RunReadyKit/Sources/Data/Dependencies/*Key.swift` (the ten keys named in D5); `Packages/RunReadyKit/Sources/Domain/Plan/PlanSketcher.swift:7-20` (Tue start: Tue, Wed, Sat); `Packages/RunReadyKit/Sources/Domain/Plan/RemainingWeekPlanner.swift` (Tue kept, Thu and Sat placed); `Packages/RunReadyKit/Sources/Domain/Plan/EditWeekAvailability.swift`; `Packages/RunReadyKit/Sources/DemoData/DemoClock.swift` (Tue 2026-12-01), `DemoSession.swift:73-86`, `DemoRecoveryInputsRepository.swift:50-58`; `RunReady/Features/Today/TodayViewModel+Display.swift:100-110,170-171,199-210` (texts "No run planned today", "Next up is your easy run on Thursday, 30 min.", "Go run.", "Go easy.", "Easy run, 30 min"); `RunReady/Features/Today/TodayViewModel.swift:63-66` (Edit week shows with a saved plan); `RunReady/Composition/A11yID.swift` (identifiers); `.maestro/flows/onboarding-demo.yaml` and `rating-demo.yaml` (weekday numbers: 3 Tue, 4 Wed, 7 Sat); `.cp/repository-profile.yaml:10-11` (lint and build commands); `xcrun simctl list` shows a watchOS 27.2 simulator. New files are expected absent (M11).

Deep verification, riskiest claims: (1) journey trace Tue start, plan Tue/Wed/Sat, Wed edit gives Tue/Thu/Sat, Today unscheduled with the Thursday text: holds, with or without the Tuesday run counted as completed. (2) New saved plans default to `checkIn: .answered` (`SavedTrainingPlan.swift:12`), so no check-in cover interrupts the flow. (3) `-route` without `-demoMode` stays at the launch gate: does not hold (F6). (4) Removing the Watch dependency leaves the Watch target and scheme alone: holds.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No (UI) criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings named in their step |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs stable against plan-history/plan-r1.md |
| M7 | pass | Pins match the snapshot |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | pass | Exclusions carried |
| M11 | advisory | All listed paths are new files the plan creates on purpose; none is a wrong path to existing code |
| M12 | pass | NFR-1 and NFR-2 cited |

## UI QA States

No ui-qa rows.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F1 | r1 | resolved | D5 and P2 now scope the guard to `LiveDependencies.swift`, `Data/**`, the launch gate and live cases of `RunReadyApp.swift`, strip `#Preview`, accept the `LaunchGateView.swift:1` import, add a Swift test and a self-test. The one wrong claim in the new test is raised as F6. |
| F2 | r1 | resolved | P3 checklist order is install, deny, grant and refresh, history, real run and card, VoiceOver, largest text, airplane mode, update to build 2; Step 0 uploads two builds; the next morning and runner sessions are separate; the AC-to-step table allows spans. Matches the Acceptance Mapping rows. |
| F3 | r1 | resolved | D6 names the onboarding answers, the Tuesday clock, the Wednesday edit and asserts "No run planned today" and the Thursday text; each follows from the code (Grounding). |
| F4 | r1 | resolved | P2 builds scan samples at run time in a temporary git repository from split strings. |
| F5 | r1 | resolved | P1 runs `RunReadyWatch` UI tests and reports `NOT-RUN` when no watch simulator can; a watchOS 27.2 simulator is installed. |

## Findings

### F6 — Live-path test expects `-route` to reach the launch gate, but it reaches Demo
- **Severity**: WARNING
- **Impact**: MEDIUM — P2's new test fails as written, or the implementer weakens it or changes tested behaviour
- **Dimension**: Blind Spots
- **Location**: Phase 2, P2, `RunReadyTests/ReleaseLivePathTests.swift` (D5 item 1)
- **AC**: AC-15
- **Detail**: D5 and the P2 contract say `-route` links without `-demoMode` start at `.launchGate`. `LaunchConfiguration.init` applies the link through `AppRouter.apply` (`LaunchConfiguration.swift:15`), and `apply` falls back to `.demo(.defaultFixture)` when no mode is chosen (`AppRouter.swift:110`), so `-route today` gives `.demo(.keep)` and `-route onboarding` gives `.onboarding(.demo(.keep))`. Existing tests assert exactly this (`DeepLinkTests.swift:27-31,41-56`), and the plan forbids weakening tests. Only `-fixture rest`, `-healthAccess granted` and no arguments reach `.launchGate`. Under the accepted Q-2 answer launch arguments stay in every build, and TestFlight users cannot pass them, so the live path is still clean; the claim is simply wrong. The prior report did not catch this and the approver's note for F1 repeated it.
- **Fix**: Change D5 item 1 and the P2 contract: no arguments, `-fixture rest` and `-healthAccess granted` without `-demoMode` start at `.launchGate`; `-route <link>` without `-demoMode` is documented as a development entry that reaches Demo (as `DeepLinkTests` asserts) and is not part of the launch-gate assertion; only launch arguments can reach it, and the static guard covers the live branches.
- **Decision**: PENDING
