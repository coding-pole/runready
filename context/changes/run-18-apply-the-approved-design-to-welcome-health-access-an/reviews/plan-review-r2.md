<!-- PLAN-REVIEW-REPORT -->
# Review of the plan for applying the approved design to Welcome, Health access and Today (revision 2)

- **Plan**: context/changes/run-18-apply-the-approved-design-to-welcome-health-access-an/plan.md
- **Plan sha256**: sha256:3bfbe2aa798978c8d6101f64a1cea10daad27865baf8d66dd3859101491f9b38
- **Plan revision**: 2
- **Review round**: r2
- **Requirements sha256**: sha256:75701d45b061e13c358b9606cac8d9b34023c723fa4ca700b278c45e65694e52
- **Base**: 8bdd27e4ecd68def0415514b8a3c00dc9904c638
- **Previous review**: reviews/plan-review-r1.md
- **Attempt**: plan-review-plan-review-a2
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 1 observations
- **Blocking**: F6

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | All eight ACs still map to a phase and a check. F6 (Plan Completeness) is a missing test-edit line, not a missing AC. |
| Lean Execution | PASS | The split file and the copy changes are the minimum the approver asked for. No scope was added. |
| Architectural Fitness | PASS | The `TodayViewModel` split (217 counted code lines at base, 250 allowed) keeps stored state and load logic in the main file and moves display types and helpers into an extension in an allowed folder, with `internal` helpers so the main file can call them. |
| Blind Spots | PASS | F7 is a small note on the AC-1 evidence. Loading, completeness, Health guidance and the new fixtures are covered by tests and Maestro flows that can fail. |
| Plan Completeness | WARNING | Every edited string is listed by file and line except `TodayViewModelTests.swift:276` (F6). All other listed lines match the base commit. |

## Grounding

Grounding: 21/21 paths ✓, 17/17 symbols ✓, brief↔plan ✓

Paths checked at base `8bdd27e` in the worktree: `RunReady/Features/Today/TodayViewModel.swift` (263 lines), `TodayView.swift`, `QuietTodayContent.swift`, `TodayPreviewScenario.swift`, `RunReady/Features/Welcome/WelcomeViewModel.swift`, `RunReady/Features/HealthAccess/HealthAccessViewModel.swift`, `HealthAccessView.swift`, `RunReady/Composition/A11yID.swift`, `LaunchConfiguration.swift`, `DemoDependencies.swift`, `RunReady/RunReadyApp.swift`, `Packages/RunReadyKit/Sources/DemoData/DemoFixture.swift`, `DemoRecoveryInputsRepository.swift`, `DemoRecoveryHistory.swift`, `Packages/RunReadyKit/Tests/DemoDataTests/DemoFixtureTests.swift`, `DemoTrainingPlanRepositoryTests.swift`, `RunReadyTests/TodayViewModelTests.swift`, `TodayLiveStatesTests.swift`, `DemoCompositionTests.swift`, `WelcomeFlowTests.swift`, `.maestro/flows/today-demo.yaml`. The new-file paths flagged by M11 are intentional creations under allowed scope.

Symbols checked: the edited test lines at base (`TodayViewModelTests.swift:67, :83, :85, :98, :99, :156` all hold the old text the plan names; `TodayLiveStatesTests.swift:96, :98` hold the two disclaimer assertions); the type body of `TodayViewModel` is 216 to 217 counted code lines (`.swiftlint.yml` has no `type_body_length`, so the default of 250 applies); `ReadinessSignal.displayName` gives "HRV", "sleep" and "resting heart rate", so `"Missing: HRV history"` and `"Missing: sleep"` come out as the frames show (`ReadinessSignal.swift:11-18`); `CompletenessCheck` reports `.baseline` for each signal with fewer than 14 baseline days and `.today` only for a missing sample (`CompletenessCheck.swift:14-27`, `PersonalBaseline.swift:18`), so `notEnoughHistory` with 5 baseline days gives only `.baseline` inputs and `missingSleep` gives only `.today(.sleep)`; `DemoRecoveryHistory.Scenario.init` and `DemoRecoveryInputsRepository.inputs(for:)` are the only exhaustive switches over `DemoFixture` and both are in the plan, and `DemoFixtureWorkoutSource` and the `allCases` test at `DemoTrainingPlanRepositoryTests.swift:34` use `DemoRecoveryHistory.inputs` and need no edit; the exhaustive state `switch` at `DemoCompositionTests.swift:42-46` needs `.healthAccessGuidance` in its first arm once `.healthGuidance` is a fixture argument, as the plan says; `LaunchConfiguration` falls back to `.launchGate` without `-demoMode` (`LaunchConfiguration.swift:17`), so the Maestro Health access flow reaches Welcome on a clean launch; `A11yID.Today` already has `loading`, `error`, `retry`, `healthGuidance`, `completeness` (`A11yID.swift:20-30`); no existing test or Maestro flow pins the old Welcome strings, the old Health access explanation or the old `.readFailed` message (grep of `RunReadyTests` and `.maestro`); the new Health guidance message keeps no "denied", "readiness" or "30 min", so `TodayLiveStatesTests.swift:44-98` still hold; the live disclaimer no longer has "synthetic" and the Demo one keeps it (`TodayLiveStatesTests.swift:96-98`); screens copy for S-01, S-02, S-07, S-10, S-11, S-13, S-20 to S-24 in `screens.json` agrees with the plan's strings.

Deep verification (done inline, no worker launched; the plan's riskiest claims): (1) the split removes the SwiftLint risk of r1 F1 and the extension compiles, because the main file only needs `Self.state(for:)`, `Self.unscheduledDisplay` and the display types, all made `internal`, and the extension needs only `state`, `isDemo` and `clock`-free values (`private(set) var state` is readable from an extension in another file); (2) every old-format workout string in the tests is covered by the plan's edit list (not true: `TodayViewModelTests.swift:276` is missing, see F6); (3) the Keep-fixture-with-Rest-answer test fails if the theme follows the category (unchanged from r1, `DecisionPolicy.swift:21-31`); (4) the loading Maestro assertion by id plus `One sec.*` matches a combined element. Blast radius: `workoutText` is used only inside `TodayViewModel`, and its output is read by `TodayViewModelTests` and by nothing in Onboarding (`OnboardingViewModelTests.swift:108` has its own formatter, as the plan says).

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria; every AC is verified by test or manual evidence |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings are named in P3 |
| M5 | pass | Every File path is inside scope |
| M6 | pass | Step IDs P1, P2 and P3 are stable against plan-r1 |
| M7 | pass | Ticket and document pins match the snapshot |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | advisory | "Motion, except the button press." is carried with an added parenthesis in What We're NOT Doing; the meaning is unchanged. No finding. |
| M11 | advisory | The listed paths are new files the plan creates on purpose (design components, the Demo Health access repository, new tests, three Maestro files). No wrong path to existing code. |
| M12 | pass | NFR-1 and NFR-2 are cited in Testing Strategy |

## UI QA States

The plan has no `ui-qa` rows; all UI criteria are manual with screenshot evidence, and the snapshot has no `(UI)` criteria.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F1 | r1 | resolved | P2 names `RunReady/Features/Today/TodayViewModel+Display.swift`, lists what moves, requires `internal` helpers and unchanged nested type names, and proves it with check 2.9 (plan.md P2 "TodayViewModel.swift, TodayViewModel+Display.swift"). The approver note `approvals/001-plan.json` asked for exactly this. |
| F2 | r1 | resolved | The frame copy is now applied (workout, disclaimers, S-23 apostrophe) and the one accepted difference, the suggestion line, is named in the AC-1 evidence (plan.md gaps 4 to 6, P3 AC-1 bullet), as the approver decided in `approvals/001-plan.json`. The edited test strings are listed by file and line, with one omission (F6). |
| F3 | r1 | resolved | P3 `today-fixtures.yaml` asserts `today.loading` and text `One sec.*`. |
| F4 | r1 | resolved | The AC-1 count is 13 pairs, and P2 has check 2.10 for `maestro test .maestro/flows`. |
| F5 | r1 | resolved | P2 adds `Scenario.baselineDays` (default 14, 5 for `notEnoughHistory`) and says `inputs(for:on:calendar:)` builds `priorDays` from it. |

## Findings

### F6 — One old-format workout test string is missing from the edit list, so P2 checks fail as written

- **Severity**: WARNING
- **Impact**: MEDIUM — the approver should fix the list before implementation, because the plan says no other test asserts the old format and AC-7 allows text edits only where listed.
- **Dimension**: Plan Completeness
- **Location**: P2 "Edited expectations" and gap 4 (P2, P2 Automated Verification 2.4 to 2.6)
- **AC**: AC-7
- **Detail**: The plan says four test strings pin the old workout format (`:67`, `:83`/`:85`, `:156`) and that "no other test or Maestro file asserts these strings". At the base commit there is a fifth: `RunReadyTests/TodayViewModelTests.swift:276` asserts `display.plannedWorkout == "Easy \u{00B7} 30 min"` (the saved-session-on-disk test). It writes the middle dot as a `\u{00B7}` escape, so a search for the character "·" does not find it. After P2 changes `workoutText` to `"Easy run, 30 min"`, that test fails, and so do checks 2.4, 2.5, 2.6 and 3.2 until someone edits it. The implementer would have to edit a line the plan says is not affected, and the AC-7 statement "test text updated only where the copy changed on purpose" is then not backed by the plan's list.
- **Fix**: Add `TodayViewModelTests.swift:276` to the edited expectations (`"Easy \u{00B7} 30 min"` becomes `"Easy run, 30 min"`), change "four test strings" in gap 4 to five, and say that the search must also cover the `\u{00B7}` escape. No other change is needed.
- **Decision**: PENDING

### F7 — The AC-1 evidence does not say the incomplete-history chips and factor list may differ from the frames

- **Severity**: OBSERVATION
- **Impact**: LOW — a wording point for the manual check, no effect on approval.
- **Dimension**: Blind Spots
- **Location**: P3 Manual Verification, AC-1 bullet
- **AC**: AC-1
- **Detail**: S-24 shows one chip ("Missing: HRV history"). The `notEnoughHistory` fixture (5 baseline days for all three signals) gives three `.baseline` inputs, so the card shows three chips ("Missing: HRV history", "Missing: resting heart rate history", "Missing: sleep history"). The bullet lists dynamic data text as allowed to differ (rationale sentence, factor names, workout minutes) but not the number of chips, so an approver comparing S-24 may read three chips as a mismatch. The Keep fixture also plans 40 minutes where the frame shows 30, which the bullet already allows.
- **Fix**: Add "the number of missing-data chips" to the list of data that may differ in the AC-1 bullet, or set the fixture to miss only HRV history. The first is simpler.
- **Decision**: PENDING
