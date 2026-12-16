<!-- PLAN-REVIEW-REPORT -->
# Review of the plan for applying the approved design to Welcome, Health access and Today

- **Plan**: context/changes/run-18-apply-the-approved-design-to-welcome-health-access-an/plan.md
- **Plan sha256**: sha256:75ec2e6866f387591476af7af1834c6555da8c17eca8f4bca7a486a74b943f38
- **Plan revision**: 1
- **Review round**: r1
- **Requirements sha256**: sha256:75701d45b061e13c358b9606cac8d9b34023c723fa4ca700b278c45e65694e52
- **Base**: 8bdd27e4ecd68def0415514b8a3c00dc9904c638
- **Previous review**: none
- **Attempt**: plan-review-plan-review-a1
- **Mode**: Deep
- **Date**: 2026-12-15
- **Verdict**: REVISE
- **Findings**: 0 critical 1 warnings 4 observations
- **Blocking**: F1

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | All eight ACs map to a phase and a check. AC-3 and AC-5 have tests that can fail (the Keep fixture with a Rest model answer must give the `rest` theme and High readiness text). F2 notes known copy differences from the frames that AC-1's manual wording does not list. |
| Lean Execution | PASS | The plan extends `RunReady/Design/` instead of duplicating it, adds no navigation, and keeps Domain and Data untouched. The two launch arguments and two fixtures are the minimum needed to reach S-13, S-21 to S-24. |
| Architectural Fitness | WARNING | F1: `TodayViewModel` has 217 of the 250 code lines SwiftLint allows a type body, and P2 adds far more than 33. Otherwise the plan follows Clean Architecture, DemoData for synthetic data, `A11yID` and the one-ViewModel-per-view rule. |
| Blind Spots | PASS | F3 and F4 are small Maestro and count issues. The tab bar tint risk is already named in the plan (gap 9). NFR-1 and NFR-2 are cited and tested. |
| Plan Completeness | PASS | Every changed signature has a caller inventory that I re-traced (see Grounding). Each phase compiles alone. Every named `-only-testing` suite exists or is created as an `@Suite`. F5 is a small underspecification. |

## Grounding

Grounding: 18/18 paths ✓, 14/14 symbols ✓, brief↔plan ✓

Paths checked at base `8bdd27e`: `RunReady/Features/Welcome/WelcomeView.swift`, `WelcomeViewModel.swift`, `RunReady/Features/HealthAccess/HealthAccessView.swift`, `HealthAccessViewModel.swift`, `RunReady/Features/Today/TodayView.swift`, `TodayViewModel.swift`, `QuietTodayContent.swift`, `TodayPreviewScenario.swift`, `RunReady/Design/DesignTokens.swift`, `RunReady/Composition/A11yID.swift`, `LaunchConfiguration.swift`, `DemoDependencies.swift`, `RunReady/RunReadyApp.swift`, `Packages/RunReadyKit/Sources/DemoData/DemoFixture.swift`, `DemoRecoveryInputsRepository.swift`, `DemoRecoveryHistory.swift`, `Packages/RunReadyKit/Tests/DemoDataTests/DemoFixtureTests.swift`, `RunReadyTests/DemoCompositionTests.swift`. The ten new-file paths flagged by M11 are intentional creations.

Symbols checked: `HealthAccessRepository` (Domain, `requestReadAccess() async throws(HealthDataError)`) and its `healthAccessRepository` key in Data, so the new `DemoHealthAccessRepository` needs only Domain and the `DemoData` target already depends on Domain; `DemoFixture` is `CaseIterable` and `Codable`, and its only exhaustive switches are in `DemoRecoveryInputsRepository.inputs(for:)` and `DemoRecoveryHistory.Scenario.init` (both named in the plan; the `allCases` test at `DemoTrainingPlanRepositoryTests.swift:34` needs no edit); `DomainError.healthUnavailable` maps to `.healthAccessGuidance` in `TodayViewModel.state(for:)`; `CompletenessCheck` reports `.baseline` for every signal when fewer than 14 baseline days exist (`PersonalBaseline.swift:18`), so a five-day history with a sample for today gives only `.baseline` inputs as D6 needs; `ReadinessThresholds.minimumBaselineDays` is public; `DecisionPolicy.resolve` keeps `assessment.category` and takes the model's suggestion (`DecisionPolicy.swift:21-31`), so the AC-3 test can fail; `DemoDataTests` target exists (`Package.swift:25`); `tokens.json` has `easy`, `rest` and `pill` (999); all callers of `TodayDisplay(`, `CompletenessDisplay(` and `FactorRow(` are in `TodayViewModel.swift` only (no test constructs them); `usesQuietStyle` is read only by `TodayView` and `TodayViewModelTests.swift:245`; `LaunchConfiguration(arguments:)` callers match the plan's inventory; the colour guard grep does not match `.designPrimary` or `.designSecondary` (case-sensitive) and does fail at base. Screens copy in `screens.json` for S-01, S-02, S-07, S-10, S-11, S-13, S-20 to S-24 agrees with the plan's strings (apart from F2).

Deep verification (done inline, no worker launched): the riskiest claims were (1) each phase compiles alone and each named check runs tests (P1 touches no Today type; P2 changes `TodayDisplay`, `CompletenessDisplay`, `usesQuietStyle` and the `DemoFixture` enum, with every reader and switch listed; the five existing suites named in `-only-testing` are `@Suite` types, and the new ones are declared as suites); (2) the new fixture `notEnoughHistory` reaches S-24 through `CompletenessCheck`; (3) the Keep-fixture-with-Rest-answer test fails if the theme follows the category (`DecisionPolicy.swift:21-31`, `DemoRecoveryHistory` Keep inputs include an HRV factor); (4) SwiftLint headroom for `TodayViewModel` (F1, measured with the repository's own rules: 217 counted code lines at base against the 250 default). Blast radius: no other file reads the changed Welcome or Health access strings; the Maestro flows at base assert only ids and `Keep today's session`.

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No `(UI)` criteria; every AC is verified by test or manual evidence |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings are named in P3 |
| M5 | pass | Every File path is inside scope |
| M6 | skipped | First review round |
| M7 | pass | Ticket and document pins match the snapshot |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | advisory | The exclusion "Motion, except the button press." is carried with an added parenthesis ("(already in `DesignButtonStyle`)"); the meaning is unchanged. No finding. |
| M11 | advisory | Ten new-file paths (`DesignCard`, `DesignChip`, `DesignShape`, `DesignTheme+Suggestion`, `DemoHealthAccessRepository`, new tests and three Maestro files), all intentional creations under allowed scope. No wrong path to existing code. |
| M12 | pass | NFR-1 and NFR-2 are cited in Testing Strategy |

## UI QA States

The plan has no `ui-qa` rows; all UI criteria are manual with screenshot evidence, and the snapshot has no `(UI)` criteria.

## Prior Findings

None on the first round.

## Findings

### F1 — P2 will push `TodayViewModel` over the SwiftLint type body limit

- **Severity**: WARNING
- **Impact**: MEDIUM — check 2.9 (`swiftlint --strict`) would fail at the end of P2, and AGENTS.md forbids weakening a lint rule to pass it
- **Dimension**: Architectural Fitness
- **Location**: P2, `RunReady/Features/Today/TodayViewModel.swift`; Automated Verification 2.9 and 3.6
- **Detail**: `.swiftlint.yml` sets no `type_body_length`, so the default applies (warning above 250 code lines, and `--strict` makes warnings errors). `TodayViewModel` at base has 217 counted code lines in its type body (nested `State`, display structs and all static helpers count). The P2 contract adds to the same type: three fields on `TodayDisplay`, five on `CompletenessDisplay`, copy tables by suggestion (headline and cheer), the loading strings, the D6 two-way completeness presentation with the sleep and other-signal explanations, the chip builder, `theme`, `backdrop` and the new guidance text. That is well over the 33 lines of headroom. The plan names no file split, so the implementer would meet this only at check 2.9, after all the code is written.
- **Fix**: Name the split in P2: put the display structs and the copy and mapping helpers (`state(for today:)`, the headline and cheer tables, the completeness presentation, `theme` and `backdrop`) in `RunReady/Features/Today/TodayViewModel+Display.swift`, an extension in an existing allowed folder. The type body then stays under the limit, and the fields tests read are unchanged. Add the file to the P2 file list.
- **Decision**: PENDING

### F2 — Known copy differences from the frames are not listed in the AC-1 evidence

- **Severity**: OBSERVATION
- **Impact**: LOW — an approver comparing screenshots with frames will meet differences the plan documents only in the analysis
- **Dimension**: End-State Alignment
- **Location**: Current State Analysis gaps 4, 5, 6; Manual Verification AC-1
- **AC**: AC-1
- **Detail**: The ticket says to apply the copy the frames change, and AC-1 says each state matches its frame. The plan deliberately keeps the existing disclaimer wording (frame: "Experimental guidance, not medical advice."), the workout format ("Easy · 40 min" against "Easy run, 30 min"), the extra "Keep today's session" line, and the straight apostrophe in "Apple Health isn't available on this device." (S-23 uses U+2019). The reasons are sound (tests pin them and AC-7 allows copy edits only where the copy changed on purpose), but the AC-1 manual wording says screenshots match "in theme, shape, layout and copy" with only "dynamic data text" allowed to differ. As written, the manual check cannot be ticked for the disclaimer line in S-07 to S-09, S-11 and S-24.
- **Fix**: In the P3 AC-1 bullet, list the accepted differences (disclaimer wording, workout text format and the "Planned:" line, the suggestion line, apostrophe), so the approver ticks AC-1 knowing them. If the approver prefers the frame disclaimer, change `TodayViewModel.disclaimer` and the one test (`TodayLiveStatesTests.swift:92-98`) instead.
- **Decision**: PENDING

### F3 — A Maestro text assertion on the combined loading element may not match

- **Severity**: OBSERVATION
- **Impact**: LOW — a P3 flow fails on the first run and is fixed inside the allowed `.maestro/**`
- **Dimension**: Plan Completeness
- **Location**: P2 (loading shows headline and sub line as one element with `today.loading`), P3 `.maestro/flows/today-fixtures.yaml`
- **Detail**: P2 combines "One sec." and "Checking your recovery data." into one accessibility element, and P3 asserts `text: "One sec."`. Maestro matches `text` as a regular expression against the whole label, and a combined element's label holds both lines, so the assertion would not match. Asserting `today.loading` by id works.
- **Fix**: In P3, assert the loading state by id and use `text: "One sec.*"` (or leave the two texts as separate elements under one identified container).
- **Decision**: PENDING

### F4 — Small count and ordering slips in P3 and the AC-7 evidence

- **Severity**: OBSERVATION
- **Impact**: LOW — no failing check, only a possible mis-tick
- **Dimension**: Plan Completeness
- **Location**: P3 Manual Verification AC-1; Acceptance Mapping AC-7
- **AC**: AC-1
- **Detail**: AC-1 says "the 12 pairs of screenshots S-01, S-02, S-07 to S-13, S-21 to S-24", which are 13 states (2 + 7 + 4), plus S-14 as a preview and S-20 in the AX flows. AC-7 is mapped to P2, but the Maestro regression flows (the other half of AC-7) first run in P3, so P2 can finish with `today-demo.yaml` unrun against the new layout. The flows assert only ids and "Keep today's session", so the risk is small.
- **Fix**: Correct the count to 13 pairs. Optionally add `maestro test .maestro/flows` as a P2 check, with the build and install steps P3 already describes.
- **Decision**: PENDING

### F5 — The `notEnoughHistory` fixture leaves its shape to the implementer

- **Severity**: OBSERVATION
- **Impact**: LOW — a one-line decision, with a test that pins the result
- **Dimension**: Plan Completeness
- **Location**: P2 `DemoRecoveryHistory.swift`
- **Detail**: `DemoRecoveryHistory.inputs` builds the baseline from a static `baselineDays` (14) in `priorDays`, shared by all fixtures. The plan says the new fixture uses "for example 5" baseline days but does not say how the count reaches `inputs` (a `Scenario` property is the natural place). The `DemoFixtureTests` test the plan adds ("missing inputs are all `.baseline`") will catch a wrong result, so this does not endanger AC-5.
- **Fix**: Add a `baselineDays` property to `Scenario`, defaulting to 14 and set to 5 for `notEnoughHistory`, and note it in the P2 contract.
- **Decision**: PENDING
