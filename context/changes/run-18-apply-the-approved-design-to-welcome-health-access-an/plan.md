---
requirements_sha256: "sha256:75701d45b061e13c358b9606cac8d9b34023c723fa4ca700b278c45e65694e52"
base_sha: "8bdd27e4ecd68def0415514b8a3c00dc9904c638"
research_sha256: null
ticket: "linear:RUN-18"
docs: {"context/product/nfr.md": "sha256:815078d64f9dfef5ea07954f95a5d98be736136c859fbbf0b0627316422cba95", "context/product/prd.md": "sha256:84587991284c4d7989a1a04dc8b609085a354b3efa6959aa198b1ed7b35af97c", "context/product/releases/mvp.md": "sha256:813e32b403525b8e22165cae7e6bff30bf5b8dc964ecc48e88a6fad227fb4072"}
plan_revision: 4
---

# Plan for applying the approved design to Welcome, Health access and Today

## Overview

Welcome, Health access and Today become the approved design (frames S-01, S-02, S-07 to S-14, S-20 to S-24, light and dark) on top of the one shared design set that RUN-10 already put in `RunReady/Design/`. Nothing is rebuilt: the set is extended where a frame needs something it lacks, and three screens are restyled with it.

Delivery in three phases:

- **P1** restyles Welcome (S-01) and Health access (S-02, S-21, S-22, S-23) and adds a synthetic Health access outcome so the failure states can be reached.
- **P2** completes the Today states (S-07 to S-13, S-20, S-24): the `easy` and `rest` themes, the chip, the background shapes, the theme that follows the suggestion, the data-completeness presentation and two new Demo fixtures that reach S-13 and S-24.
- **P3** keeps the Maestro regression flows honest, adds the capture flows that produce the screenshots for the manual acceptance criteria, and fixes four defects that those captures found (double load at launch, cut explanation text, chip wider than the card and a header date that breaks mid-word at accessibility sizes).

Ticket text versus code at the base commit. The ticket says the shared Swift tokens and components do not exist yet. They do (RUN-10, merged in `8bdd27e`). This plan reuses and extends that one set and creates no second one.

| Already done at the base commit | Where | Remains for this ticket |
| --- | --- | --- |
| Tokens for `go` and `neutral` (light and dark), spacing, radius, size | `RunReady/Design/DesignTokens.swift:10`, `:69` | Themes `easy` and `rest`, radius `pill` (`tokens.json` has them) |
| Type roles, scaled | `RunReady/Design/DesignType.swift` | none |
| Primary and secondary raised button, with a disabled look | `RunReady/Design/DesignButtonStyle.swift` | none |
| Choice style, notice, demo badge, progress segments | `RunReady/Design/DesignChoiceStyle.swift`, `DesignNotice.swift`, `DemoBadge.swift`, `ProgressSegments.swift` | none |
| Today neutral states: unscheduled (S-15, S-25), no plan (S-14), failed (S-12) | `RunReady/Features/Today/QuietTodayContent.swift` | Re-check S-14 and S-12 only. Add the Health access guidance state (S-13) to the same layout |
| Launch gate in neutral style (S-10, S-12 roles) | `RunReady/Features/Launch/LaunchGateView.swift` | none (RUN-10 territory) |
| Onboarding, Week and the Today and Week tabs | `RunReady/Features/Onboarding/**`, `Week/**`, `RunReady/RunReadyApp.swift:52` | none (excluded) |
| Card (panel), chip, background shapes, theme from the suggestion | not present | Build them (P1 card, P2 the rest) |
| Welcome, Health access, Today ready, loading, incomplete data, Health guidance | still system styling (`.borderedProminent`, `.secondary`, `.red`, `.orange`) | Restyle them |

The no-plan state (S-14) keeps the text it has. Its "Plan my week" button is RUN-10/RUN-11 territory and no navigation is added here (see What We're NOT Doing).

## Current State Analysis

- `WelcomeView` (`RunReady/Features/Welcome/WelcomeView.swift:1`) and `HealthAccessView` (`RunReady/Features/HealthAccess/HealthAccessView.swift:1`) use system fonts and system button styles. The Health access failure message is red text (`HealthAccessView.swift:31`).
- `TodayView` (`RunReady/Features/Today/TodayView.swift:12`) sends unscheduled, no-plan and failed to `QuietTodayContent` (`usesQuietStyle`, `TodayViewModel.swift:74`) and renders loading, incomplete data, ready and Health guidance as a plain scrolling list (`recommendationScreen`, `TodayView.swift:34`) with system colours (`.orange.opacity`, `.secondary`).
- `DesignTheme` has only `go` and `neutral` (`DesignTokens.swift:10-14`). `tokens.json` has four themes (`go`, `easy`, `rest`, `neutral`) and a `pill` radius.
- The Today theme must follow `Suggestion`, never `ReadinessCategory`. The two can differ: `DecisionPolicy.resolve` keeps `assessment.category` and takes `decision.suggestion` from the model (`Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionPolicy.swift:21-31`).
- Today states reachable at run time with `-demoMode -fixture <name>` today: `keep`, `reduce`, `rest`, `missingSleep`, `loading`, `retry` (`DemoFixture.swift`). The Health guidance (S-13) and not-enough-history (S-24) states have no fixture. Health access (S-21 to S-23) can only be seen with the real Health prompt.
- Existing identifiers are in `RunReady/Composition/A11yID.swift`. Maestro uses them (`.maestro/flows/*.yaml`) and asserts one piece of copy, `Keep today's session` (`.maestro/flows/today-demo.yaml:16`).
- Existing tests that pin Welcome, Health access and Today copy or shape: `RunReadyTests/TodayViewModelTests.swift` (`Not enough data for today's readiness yet.` at `:98`, `missingItems` at `:99`, `usesQuietStyle` at `:245`), `RunReadyTests/TodayLiveStatesTests.swift:44-98`, `RunReadyTests/HealthAccessViewModelTests.swift`, `RunReadyTests/DemoCompositionTests.swift:36-48` (exhaustive `switch` over `TodayViewModel.State`), `RunReadyTests/WelcomeFlowTests.swift:36-44`.

Frame and token gaps (reported, none blocks the plan):

1. S-13 shows a "Try again" button that Today's Health guidance state does not have. It reuses `TodayViewModel.retry()` (a reload). It is not navigation.
2. S-14 shows "Plan my week". Not built here (RUN-10/RUN-11).
3. The `tokens.json` radius `pill` (999) is missing in Swift. It is added in P2 (`DesignRadius.pill`).
4. The frames show the workout as "Easy run, 30 min". The app showed "Easy · 30 min". Decided: the frame format is applied (P2): the kind's run text, a comma and the minutes ("Easy run, 40 min", "Tempo run, 30 min", "Intervals session, 45 min"). The four test strings that pin the old format are updated (listed in P2).
5. The frames show the disclaimer as "Experimental guidance, not medical advice." Decided: the live wording becomes exactly that, and the Demo wording becomes "Experimental guidance from synthetic data, not medical advice." (it keeps the word "synthetic" that `TodayLiveStatesTests.swift:92-98` expects). No existing assertion needs a new string; exact-string assertions are added at those lines (P2).
6. Frames S-07 to S-09 show no "Keep today's session" line. The app keeps it (and its `today.suggestion` identifier) as the card's second line, because AC-4 needs the suggestion as text and the Maestro flow asserts it. This is the single accepted copy difference from the frames, and the AC-1 evidence names it.
7. S-14 cannot be reached at run time without navigation (Demo fixtures always have a plan, a live user without a plan goes to Welcome). Its screenshot comes from the Xcode preview "No training plan" (see the manual check in P3).
8. The frames use Nunito and a stand-in tab bar. The app keeps the system rounded font and the native tab bar (design README).
9. The tab bar tint stays `DesignTheme.neutral.colors.text` (`RunReadyApp.swift:59`). It sits on the system bar material over the purple, orange and teal screens. P3 checks that it stays legible. A fix would be a follow-up, not part of this scope.

## Desired End State

- Welcome (S-01), Health access (S-02, S-21, S-22, S-23) and Today (S-07 to S-13, S-20, S-24, plus S-12 and S-14 as already restyled) match their frames in light and dark.
- Every colour in those views is read from `DesignTheme` (`ThemeColors`). No view contains a colour literal or a system colour.
- The Today theme is chosen from the suggestion: Keep is `go`, Reduce is `easy`, Rest is `rest`. Loading, incomplete data, failed, Health guidance, no plan and unscheduled are `neutral`.
- Incomplete data and not enough history show the data-completeness text and no readiness category.
- Category and suggestion are text. At the largest accessibility size the recommendation and rationale scroll fully into view.
- The existing accessibility identifiers are unchanged (new ones are only added), the Demo badge and the disclaimer still show, and the tests and Maestro flows pass.
- Today loads once at launch (`-fixture retry` shows S-12), the explanation text of S-11 and S-24 wraps in full, a chip never exceeds its row, and the Today header date does not break mid-word beside the Demo badge at accessibility sizes.

## What We're NOT Doing

- Onboarding, Week, rating and completed-run screens (RUN-10, RUN-11, RUN-12).
- Any change to recommendation logic or to the `RationaleTemplate` text. No file under `Packages/RunReadyKit/Sources/Domain/**` or `Data/**` changes.
- The Watch app.
- A Week tab or any new navigation. The "Plan my week" button of S-14 is not added. The Health guidance retry only reloads Today.
- The app icon.
- Motion, except the button press (already in `DesignButtonStyle`).
- A second set of tokens or components. Everything extends `RunReady/Design/`.
- Snapshot tests (AGENTS.md). Visual fidelity is checked by the manual evidence in P3.

## Implementation Approach

Each phase compiles and passes its own checks.

1. P1 is a restyle of two screens that only need the existing `go` theme. It adds the card (`panel`) component, and a synthetic Health access repository and a launch argument that make S-21, S-22 and S-23 reachable. Nothing in P1 touches Today.
2. P2 adds everything Today needs, in this order inside the phase: tokens (`easy`, `rest`, `pill`), components (chip with a wrapping layout, shapes with the backdrop), the theme mapping, the view model, the views, then the Demo fixtures. The view model keeps the state enum and every existing field that tests read. It adds fields only where a frame needs text.
3. P3 adds Maestro files and fixes four defects found by its captures, inside the allowed scope: a small view model rule and its unit tests, and layout changes in `TodayView.swift`, `RecommendationTodayContent.swift`, `TodayHeader.swift`, `DesignChip.swift` and `DesignChipFlow.swift`. It adds no new screen, token or copy.

Decisions taken from the code (source `Code`, no ledger question was needed):

- **D1 Shapes.** The four shapes are SwiftUI `Shape`s transcribed from the SVG paths in `context/design/screens/build.py:5-8` (viewBox 390 by 844, anchored top centre, `shape` colour of the theme). They are decorative and hidden from VoiceOver.
- **D2 Theme mapping.** `DesignTheme.init(suggestion:)` lives in `RunReady/Design/DesignTheme+Suggestion.swift`. It takes a `Suggestion`, never a category. The view model sets `theme` from the ready display's suggestion, and `neutral` for every other state.
- **D3 Which Today states use which layout.** `QuietTodayContent` (date line, big title, message, optional button) now serves unscheduled, no plan, failed and Health guidance. A new `RecommendationTodayContent` serves loading, incomplete data and ready (date line, display headline, shape, card, disclaimer). `usesQuietStyle` keeps its name and gains `.healthAccessGuidance`.
- **D4 No pinned bars.** Content and the main button scroll together in a `ScrollView` with a minimum height of the screen, so at the largest accessibility size nothing is hidden behind a pinned button. The native tab bar already insets scroll content.
- **D5 Demo fixtures, not a debug menu.** The two missing Today states get Demo fixtures (`healthGuidance`, `notEnoughHistory`) selected with the existing `-fixture` launch argument. Health access outcomes get one launch argument, `-healthAccess <pending|unavailable|failed>`, backed by a synthetic `DemoHealthAccessRepository`. Both are compiled in all configurations like `-demoMode` is today, use synthetic data only and send nothing off the device (NFR-1).
- **D6 Incomplete data copy.** S-11 and S-24 are one `incompleteData` state with two presentations. If any missing input is a `.today` input it is S-11 ("Not enough data for a recommendation."). If every missing input is a `.baseline` input it is S-24 ("Still learning your normal."). A mix uses the S-11 presentation and names both gaps. The text never says or implies poor recovery (NFR-2): "It's a gap, not a bad sign."
- **D7 Apostrophes.** Copy that the frames change is written with the typographic apostrophe of `screens.json` (U+2019). Copy that does not change keeps the straight apostrophe it has. Maestro text assertions use `.` for the apostrophe because Maestro text is a regular expression.
- **D8 Reusable pieces.** `DesignCard`, `DesignChip`, `DesignChipFlow` and `DesignShape` are style components like the existing `DemoBadge` and `DesignNotice` (no logic, no view model). The private subviews of Today take display structs from `TodayViewModel`, as `ReadyContent` does at the base commit.

Colours in views: only `theme.colors.<role>`. The guard check in every UI phase is a grep that must find nothing:
`sh -c '! grep -rnE "Color\(|UIColor\(|#[0-9A-Fa-f]{6}|\.(red|orange|blue|green|gray|white|black|primary|secondary)([^A-Za-z]|$)" RunReady/Features/Welcome RunReady/Features/HealthAccess RunReady/Features/Today'`
It fails at the base commit (it finds `WelcomeView.swift:27`, `HealthAccessView.swift:31`, `TodayView.swift:41,59`) and passes when the restyle is complete.

Design sources used in every UI phase (AGENTS.md "UI design"): `context/design/README.md`, `context/design/design-system/tokens.json`, `context/design/screens/SCREENS.md` and `screens.json`, and the frames `context/design/screens/png/S-nn-light.png` and `S-nn-dark.png`. Frames cited per state:

| State | Frame | Theme | Shape |
| --- | --- | --- | --- |
| Welcome | S-01 | go | none |
| Health access ready, requesting, request failed, unavailable | S-02, S-21, S-22, S-23 | go | none |
| Today Keep | S-07, S-20 (largest text) | go | arrow |
| Today Reduce | S-08 | easy | wave |
| Today Rest | S-09 | rest | circle |
| Today loading | S-10 | neutral | dotted ring |
| Today incomplete data | S-11 | neutral | dotted ring |
| Today not enough history | S-24 | neutral | dotted ring |
| Today failed | S-12 (already built by RUN-10, re-checked) | neutral | none |
| Today Health access guidance | S-13 | neutral | none |
| Today no plan | S-14 (already built by RUN-10, re-checked, no button) | neutral | none |

## Technical Assumptions

- The ledger has no open question for this plan (`ledger.openForPlanning` is empty). No `Q-n` was asked: every point was settled by the code or by a frame.
- Existing copy that a frame does not change is not changed. The deliberate copy changes are the only test text edits, each listed by file and line in P2 (workout format, completeness text, disclaimer) and P1 (Welcome and Health access). The Onboarding workout text (`RunReadyTests/OnboardingViewModelTests.swift:108`) has its own formatter and is not touched.
- `ReadinessThresholds.minimumBaselineDays` is public (`ReadinessThresholds.swift:7`, value 14). The "14 days" text of S-24 uses it.
- The `retry` Demo fixture throws on the first load and returns Keep afterwards (`DemoRecoveryInputsRepository.swift`), so `-fixture retry` shows S-12 first. This is the only way to reach S-12 at run time.
- Double load at launch (found by the S-12 capture, which was blank). `TodayView.swift:23` runs `load()` in `.task`, and `TodayView.swift:24-28` calls `refresh()` when `scenePhase` becomes `.active` while `loadedDay` is set (`TodayViewModel.swift:76` sets it at the start of `load()`). The `retry` fixture throws on the first load only, so the second load shows Keep instead of S-12. The likely trigger is the launch transition inactive to active. This is read from the code, not observed: the implementer must confirm it at run time (for example by logging the phases or counting loads) before fixing it, and report what was seen. The fixture is not changed to hide it.
- AC-6 acceptance: a single long word (for example "recommendation") that is wider than the card may break across lines at the largest size. Three "Missing:" chips in S-24 are accepted because the fixture lacks three baselines. The suggestion line and the Demo badge in the dark captures are accepted.
- The simulator `iPhone 18 Pro` (OS 27.2) is installed and booted (checked with `xcrun simctl list devices available`). The profile's build command writes the app to `.build/DerivedData/Build/Products/Debug-iphonesimulator/RunReady.app`. Screenshots go to `.build/qa/run-18/`, which `.gitignore` ignores.
- `xcodebuild -only-testing:RunReadyTests/<Name>` runs zero tests, and still exits 0, unless `<Name>` is a `@Suite`. Suites checked at the base commit: `TodayViewModelTests` (`TodayViewModelTests.swift:29`), `TodayLiveStatesTests` (`:34`), `HealthAccessViewModelTests` (`:15`), `WelcomeFlowTests` (`:6`), `DemoCompositionTests` (`:11`). `AppSmokeTests.swift` holds a free `@Test` and has no suite, so it is never named in `-only-testing`. Every new test file of this plan declares `@Suite struct <Name> {}` (the repository pattern: `@Suite struct X {}` plus `extension X { @Test … }`). Each UI phase also runs the full app test command, which cannot match zero tests.

## Rollout and Rollback

Not applicable beyond the repository: this is a local prototype with no CI and no release channel (AGENTS.md). Rollback is reverting the checkpoint commits of the phase. The two new launch arguments and the two new Demo fixtures are inert unless passed.

## Scope

```yaml
allowed:
  - "RunReady/Design/**"
  - "RunReady/Features/Welcome/**"
  - "RunReady/Features/HealthAccess/**"
  - "RunReady/Features/Today/**"
  - "RunReady/Composition/A11yID.swift"
  - "RunReady/Composition/LaunchConfiguration.swift"
  - "RunReady/Composition/DemoDependencies.swift"
  - "RunReady/RunReadyApp.swift"
  - "Packages/RunReadyKit/Sources/DemoData/**"
  - "Packages/RunReadyKit/Tests/DemoDataTests/**"
  - "RunReadyTests/**"
  - ".maestro/**"
requires_approval: []
prohibited:
  - "Packages/RunReadyKit/Sources/Domain/**"
  - "Packages/RunReadyKit/Sources/Data/**"
  - "Packages/RunReadyKit/Package.swift"
  - "RunReadyWatch/**"
  - "RunReadyWatchUITests/**"
  - "RunReady/Features/Week/**"
  - "RunReady/Features/Onboarding/**"
  - "RunReady/Features/Launch/**"
  - "RunReady/Navigation/**"
  - "project.yml"
  - "context/design/**"
```

New app files need no `project.yml` change: the target takes `sources: [RunReady]` and `[RunReadyTests]`. Run `xcodegen generate` first in every phase that adds app or test files so the git-ignored project picks them up.

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P3 | manual: run the capture flows in light and dark and compare `.build/qa/run-18/S-nn-<light or dark>.png` with `context/design/screens/png/S-nn-<light or dark>.png`, and the Xcode preview "No training plan" for S-14 | One screenshot pair per listed state and appearance, each matching its frame in layout, theme, shape and copy |
| AC-2 | P3 | manual: run the colour guard grep and read `RunReady/Design/DesignTokens.swift` against `context/design/design-system/tokens.json` | The guard finds no colour literal or system colour in the three feature folders, and every hex in `DesignTokens.swift` equals its `tokens.json` value |
| AC-3 | P2 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/DesignThemeTests -only-testing:RunReadyTests/TodayViewModelTests test` | Keep, Reduce and Rest give `go`, `easy`, `rest`, and a Keep fixture whose model answer is Rest still gives High readiness text with the `rest` theme |
| AC-4 | P3 | manual: S-07, S-08 and S-09 captures in light and dark show the category chip and the suggestion line as text; the Maestro flow asserts both texts | Category text and suggestion text visible in all six screenshots, and not conveyed by colour alone |
| AC-5 | P2 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayViewModelTests -only-testing:RunReadyTests/DemoCompositionTests test` | `missingSleep` and `notEnoughHistory` give `incompleteData` with the completeness text and no category, and the ready state is not reachable for them |
| AC-6 | P3 | manual: capture the AX5 flows (`accessibility-extra-extra-extra-large`) for Keep, Reduce, Rest and incomplete data, scrolled to the end | Top and bottom screenshots show the headline, card title, suggestion and the whole rationale with no ellipsis, nothing hidden behind the tab bar. A single word wider than the card may break across lines (accepted) |
| AC-7 | P2 | automated: `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | The whole app test target passes including `A11yIDTests`, which pins every existing identifier string. `maestro test .maestro/flows` passes in P2 and again in P3 |
| AC-8 | P3 | manual: Demo captures S-07 to S-13 and S-24 show the Demo badge at the top right, and S-07, S-08, S-09, S-11 and S-24 show the disclaimer | Badge and disclaimer visible in the listed screenshots; the Maestro flows assert `today.demoBadge` and `today.disclaimer` |

## Phase 1: Welcome and Health access

Skill: implement

Restyle S-01 and S-02/S-21/S-22/S-23 with the existing `go` theme and add the one new component they need (the card). Make the three Health access states reachable with a synthetic repository and a launch argument.

#### Changes Required

**File**: `RunReady/Design/DesignCard.swift` (new)
**Intent**: The panel used by Health access (S-02) and, in P2, the Today card. `panel` fill, `DesignRadius.panel` corners, `DesignSpace.xl` padding, content leading-aligned.
**Contract**: `struct DesignCard<Content: View>: View` with `init(@ViewBuilder content: () -> Content)`. Reads `@Environment(\.designTheme)`. No colour literals.

**File**: `RunReady/Features/Welcome/WelcomeView.swift`, `RunReady/Features/Welcome/WelcomeViewModel.swift`
**Intent**: Frame S-01. Theme `go` through `.themedScreen(.go)`. The title uses `.display`, the pitch `.cheer`, "Use my Health data" is `.designPrimary`, "Try the demo" is `.designSecondary`, the note uses `.label` in `textSoft`. Content is in a `ScrollView` with a minimum height of the screen and the buttons at the end (D4). The title uses `minimumScaleFactor` so a long word never clips at the largest size.
**Contract**: copy from `screens.json` S-01. `title = "Run Ready"`, `pitch = "Know if today is a day to run, go easy or rest."`, `tryDemoLabel = "Try the demo"`, `demoNote = "The demo uses made-up data and needs no Health access."`. `useHealthLabel` is unchanged. Identifiers `welcome.title`, `welcome.tryDemo`, `welcome.useHealth` stay on the same elements. Add a `#Preview` per state (one state) with light and dark.

**File**: `RunReady/Features/HealthAccess/HealthAccessView.swift`, `RunReady/Features/HealthAccess/HealthAccessViewModel.swift`
**Intent**: Frames S-02, S-21, S-22, S-23. Theme `go`. Title `.title`, explanation `.body`, the four read types as plain `.item` lines inside a `DesignCard` (no icons, as in the frames). The failure message is a `DesignNotice` below the card, carrying `healthAccess.error`. One `.designPrimary` button at the end of the content: "Continue", then "Try again" after a failure, and while the request runs it is disabled and reads "Waiting for Apple Health". The red text is removed.
**Contract**: `HealthAccessViewModel` keeps `State` (`ready`, `requesting`, `failed(message:)`), `readTypeLabels`, `allowLabel`, `retryLabel`, `requestAccess() -> Bool`. Copy changes: `explanation = "RunReady uses four things from Apple Health. It only reads them, and they stay on your device."`, the `.readFailed` message becomes `"Health access couldn\u{2019}t be requested."`, and a new `requestingLabel = "Waiting for Apple Health"`. The `.unavailable` message becomes `"Apple Health isn\u{2019}t available on this device."` (S-23 uses the typographic apostrophe). The view's previews are rebuilt on `DemoHealthAccessRepository`: ready, requesting, unavailable, request failed. The private `PreviewHealthAccess` struct is deleted.

**File**: `Packages/RunReadyKit/Sources/DemoData/DemoHealthAccessRepository.swift` (new)
**Intent**: A synthetic `HealthAccessRepository` for previews and the `-healthAccess` launch argument. It never touches HealthKit.
**Contract**: `public struct DemoHealthAccessRepository: HealthAccessRepository` with `public enum Outcome: String, Sendable, CaseIterable { case granted, pending, unavailable, failed }` and `public init(outcome: Outcome)`. `granted` returns. `unavailable` throws `HealthDataError.unavailable`. `failed` throws `.readFailed`. `pending` suspends until the task is cancelled, then throws `.readFailed` (like the `loading` Demo fixture), so S-21 stays on screen.

**File**: `RunReady/Composition/LaunchConfiguration.swift`, `RunReady/Composition/DemoDependencies.swift`, `RunReady/RunReadyApp.swift`
**Intent**: Reach the Health access states without HealthKit. `LaunchConfiguration` gains `let healthAccessOutcome: DemoHealthAccessRepository.Outcome?`, read from `-healthAccess <value>` (nil when the argument is missing or unknown). `DemoDependencies` gains `static func healthAccessViewModel(outcome:) -> HealthAccessViewModel` that builds the view model inside a `withDependencies` override of `healthAccessRepository`. In `RunReadyApp` the `.healthAccess` case builds the view model through it when an outcome is set and with `HealthAccessViewModel()` otherwise.
**Contract**: `LaunchConfiguration.init(arguments:)` keeps its signature. Callers (inventory): `RunReady/RunReadyApp.swift:8-9`, `RunReadyTests/WelcomeFlowTests.swift:11,44`, `RunReadyTests/DeepLinkTests.swift:28,34,42,48,60`. None changes. No router, phase or `DeepLink` change: the screen is reached the real way (Welcome, "Use my Health data").

**File**: `RunReadyTests/WelcomeViewModelTests.swift` (new), `RunReadyTests/HealthAccessViewModelTests.swift`, `RunReadyTests/LaunchConfigurationTests.swift` (new), `RunReadyTests/A11yIDTests.swift` (new), `Packages/RunReadyKit/Tests/DemoDataTests/DemoHealthAccessRepositoryTests.swift` (new)
**Intent**: Pin the new copy and mechanisms, and pin every existing identifier so AC-7 can fail.
**Contract**: each new app test file starts with `@Suite struct <FileName> {}` and adds its `@Test`s in an extension.
- `WelcomeViewModelTests`: the five strings of S-01.
- `HealthAccessViewModelTests`: add tests for the new explanation, the `.readFailed` message, the `.unavailable` message and `requestingLabel`. Existing tests stay unchanged.
- `LaunchConfigurationTests`: `-healthAccess pending|unavailable|failed` map to the outcomes, `-healthAccess bogus` and no argument give `nil`, and the initial phase is unaffected.
- `A11yIDTests`: a parameterized test listing the raw string of every identifier of `A11yID.Welcome`, `HealthAccess`, `Today`, `Onboarding`, `Week` and `Launch` as they are at the base commit (for example `("welcome.tryDemo", A11yID.Welcome.tryDemo)`). It fails if any is renamed.
- `DemoHealthAccessRepositoryTests` (free `@Test` functions, like the other files of that module): `granted` returns, `unavailable` and `failed` throw the matching `HealthDataError`, `pending` stays suspended until cancelled and then throws `.readFailed`.

Caller inventory for changed signatures in P1: `WelcomeViewModel` string properties are read only by `WelcomeView`. `HealthAccessViewModel` gains `requestingLabel`; its callers are `HealthAccessView`, `RunReadyApp.swift:27` and `RunReadyTests/HealthAccessViewModelTests.swift:7-11`. `HealthAccessView.init(viewModel:onContinue:)` is unchanged (callers: `RunReadyApp.swift:27`, its previews).

#### Automated Verification

- The new test files join the project with `xcodegen generate`.
- The Swift package tests (Domain, Data, DemoData) pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- The new Demo repository tests pass with `xcrun swift test --package-path Packages/RunReadyKit --filter '^DemoDataTests\.'`.
- The Welcome, Health access and launch tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/WelcomeViewModelTests -only-testing:RunReadyTests/HealthAccessViewModelTests -only-testing:RunReadyTests/LaunchConfigurationTests -only-testing:RunReadyTests/A11yIDTests -only-testing:RunReadyTests/WelcomeFlowTests test`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- No colour literal or system colour is left in Welcome and Health access: `sh -c '! grep -rnE "Color\(|UIColor\(|#[0-9A-Fa-f]{6}|\.(red|orange|blue|green|gray|white|black|primary|secondary)([^A-Za-z]|$)" RunReady/Features/Welcome RunReady/Features/HealthAccess'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Phase 2: Today states, themes and the completeness presentation

Skill: implement

Finish the shared set and restyle the Today states that are not neutral-quiet. Add the Health guidance restyle (S-13) and the two Demo fixtures that make S-13 and S-24 reachable.

#### Changes Required

**File**: `RunReady/Design/DesignTokens.swift`
**Intent**: Add the `easy` and `rest` themes with the exact light and dark values of `tokens.json` (`color.easy`, `color.rest`), and `DesignRadius.pill = 999`.
**Contract**: `DesignTheme` gains `case easy` and `case rest`. The `colors` switch stays exhaustive. Callers of `DesignTheme` that switch over it (inventory: `rg "switch.*theme|case \.(go|neutral)" RunReady`): only `DesignTokens.swift` itself. Every other use is `.themedScreen(.go|.neutral)` or `theme.colors`.

**File**: `RunReady/Design/DesignTheme+Suggestion.swift` (new)
**Intent**: D2. The single place that maps the suggestion to a theme.
**Contract**: `extension DesignTheme { init(suggestion: Suggestion) }`: `.keep` to `.go`, `.reduce` to `.easy`, `.rest` to `.rest`. It imports `Domain` and takes no `ReadinessCategory`.

**File**: `RunReady/Design/DesignChip.swift` (new), `RunReady/Design/DesignChipFlow.swift` (new)
**Intent**: The chip of the frames: `label` type, `text` colour, 1.5 pt `line` outline, `DesignRadius.pill`, horizontal padding 12 and vertical 5 (from `components.css`, `.chip`). `DesignChipFlow` is a wrapping `Layout` (rows of chips with `DesignSpace.s` gaps) so the chips wrap at large sizes.
**Contract**: `struct DesignChip: View { let text: String }`. `struct DesignChipFlow: Layout`. No colour literals.

**File**: `RunReady/Design/DesignShape.swift` (new)
**Intent**: D1. The four background shapes and the backdrop that places them.
**Contract**: `struct DesignShape: View` with `enum Kind { case arrow, wave, circle, dottedRing }`, drawn from the paths of `context/design/screens/build.py:5-8` (arrow path with a 44 pt round-joined stroke, wave stroke 124 pt round caps, circle radius 232 at (268, 452), dotted ring radius 190 stroke 46 round caps dash `[0, 74.6]`), scaled by `min(width / 390, height / 844)` and anchored top centre, in `theme.colors.shape`, hidden from accessibility and not hit-testable. A `View` extension `designBackdrop(_ kind: DesignShape.Kind?)` applies it as a background that ignores the safe area.

**File**: `RunReady/Features/Today/TodayViewModel.swift`, `RunReady/Features/Today/TodayViewModel+Display.swift` (new)
**Intent**: Carry the theme, shape and frame copy so the views hold no logic. Size limit: `TodayViewModel` has 217 of the 250 code lines SwiftLint allows a type body (`.swiftlint.yml` sets no `type_body_length`, so the default applies and `--strict` fails on it). So the split is part of the phase: `TodayViewModel.swift` keeps the stored state, the `State` enum, `load`, `refresh`, `retry`, the dependency properties and the existing public fields. `TodayViewModel+Display.swift` is an `extension TodayViewModel` that holds the display structs (`TodayDisplay`, `CompletenessDisplay`, `MessageDisplay`, `FactorRow`, `UnscheduledDisplay`), `theme`, `backdrop`, and every copy and mapping helper (`state(for:)` overloads, the suggestion headline and cheer tables, the completeness presentation, the chip builder, the workout text). Moved helpers are `internal`, not `private`, so the main file can call them. Nested type names are unchanged, so `TodayViewModel.TodayDisplay` and the other readers keep compiling. `swiftlint --strict` (check 2.9) is the proof.
**Contract**:
- `TodayDisplay` gains `theme: DesignTheme`, `headline: String` and `cheer: String`; the view renders `category` then `factors` as chips. Copy by suggestion (U+2019 apostrophes): Keep `"Go run."` / `"You\u{2019}ve got this."`, Reduce `"Go easy."` / `"Short and relaxed today."`, Rest `"Rest up."` / `"No run today."`. `category`, `suggestion`, `rationale` and `factors` keep their text, and the `suggestionText` strings are unchanged. `plannedWorkout` and `alternative` use the frame format of gap 4: the capitalised run text, a comma and the minutes, from the existing `runText` ("easy run", "recovery run", "long run", "tempo run", "intervals session"), for example `"Easy run, 40 min"`.
- `FactorRow` keeps `name` and `impact`. The chip shows `name`. `impact` becomes part of the chip's accessibility label ("Sleep, lowering readiness").
- `CompletenessDisplay` becomes `headline` (`"Your call."`), `message` (the S-11 or S-24 sub line), `explanation`, `chips: [String]` and `plannedWorkout` (now `"Planned: "` plus the run text in lower case, as in S-11: `"Planned: easy run, 40 min"`). `missingItems` is replaced by `chips` (`"Missing: sleep"`, `"Missing: HRV history"`), built from `MissingInput`: `.today(signal)` gives `"Missing: \(signal.displayName)"` and `.baseline(signal)` gives `"Missing: \(signal.displayName) history"`. Presentation per D6. The S-11 explanation says "Last night\u{2019}s sleep is missing." for sleep and "Today\u{2019}s \(displayName) is missing." for the other signals, then "It\u{2019}s a gap, not a bad sign.". The S-24 explanation is `"RunReady needs at least \(ReadinessThresholds.minimumBaselineDays) days of history before it can compare."`.
- Loading: `loadingHeadline = "One sec."` and `loadingMessage = "Checking your recovery data."`.
- `healthAccessGuidance` message becomes the S-13 text: `"RunReady found no heart rate variability, resting heart rate, sleep or running data. Check in the Health app that RunReady can read them."` Title and `retryLabel` ("Try again") are unchanged.
- New `var theme: DesignTheme` (ready: the display's theme; every other state `.neutral`) and `var backdrop: DesignShape.Kind?` (ready: arrow, wave or circle by theme; loading and incomplete data: `dottedRing`; others `nil`).
- `usesQuietStyle` returns true for `.healthAccessGuidance` too.
- `disclaimer` becomes `"Experimental guidance, not medical advice."` in live mode and `"Experimental guidance from synthetic data, not medical advice."` in Demo Mode. `dateText`, `demoLabel`, `failedTitle`, `retryLabel` and all load logic are unchanged.

**File**: `RunReady/Features/Today/TodayView.swift`, `RunReady/Features/Today/QuietTodayContent.swift`, `RunReady/Features/Today/RecommendationTodayContent.swift` (new), `RunReady/Features/Today/TodayHeader.swift` (new), `RunReady/Features/Today/TodayPreviewScenario.swift`
**Intent**: D3, D4. `TodayHeader` is the date line (`today.title`) with the `DemoBadge` (`today.demoBadge`) at the top right in Demo Mode, shared by both layouts. `RecommendationTodayContent` shows header, headline (`.display`, new identifier `today.headline`), cheer or sub line (`.cheer`), then at the bottom the `DesignCard` and the disclaimer (`.label`, `textSoft`, `today.disclaimer`), all in a scrolling container of at least screen height, with `.designBackdrop(viewModel.backdrop)` and `.themedScreen(viewModel.theme)`. No `lineLimit` on the rationale, the suggestion or the headline text. Ready card order: the planned workout line with the existing strike-through and alternative (`today.plannedWorkout`, `today.alternative`), the suggestion line (`today.suggestion`), the rationale (`today.rationale`), then a `DesignChipFlow` with the category chip (`today.category`) and the factor chips (container `today.factors`). Incomplete data card: planned line, explanation, `chips`, container `today.completeness`, still no category. Loading shows the headline and sub line as one element with `today.loading`. `QuietTodayContent` adds the Health guidance case (title heading with `today.healthGuidance`, message, a `.designPrimary` button with the new identifier `today.healthGuidanceRetry` that calls `viewModel.retry()`) and uses the shared header. Previews: one `#Preview` per state on DemoData (the existing ones, plus "Not enough history" and "Health access guidance" from the new fixtures).
**Contract**: `TodayView.init(viewModel:onShowWeek:)` is unchanged. Callers: `RunReady/RunReadyApp.swift:32,37`, `TodayPreviewScenario.swift:33`, previews in `TodayView.swift`. Readers of `TodayViewModel.State`, `TodayDisplay` and `CompletenessDisplay`: `TodayView`, `QuietTodayContent`, `RunReadyTests/TodayViewModelTests.swift:18,94-99`, `RunReadyTests/TodayLiveStatesTests.swift:44,63`, `RunReadyTests/DemoCompositionTests.swift:43-45`. The state enum is unchanged, so the exhaustive `switch` in `DemoCompositionTests.swift:42-46` still compiles.

**File**: `RunReady/Composition/A11yID.swift`
**Intent**: Add only. `Today.headline = "today.headline"` and `Today.healthGuidanceRetry = "today.healthGuidanceRetry"`. No existing constant is changed or removed.

**File**: `Packages/RunReadyKit/Sources/DemoData/DemoFixture.swift`, `Packages/RunReadyKit/Sources/DemoData/DemoRecoveryInputsRepository.swift`, `Packages/RunReadyKit/Sources/DemoData/DemoRecoveryHistory.swift`
**Intent**: D5. `DemoFixture` gains `healthGuidance` and `notEnoughHistory`. `healthGuidance` throws `DomainError.healthUnavailable` from the inputs repository. `notEnoughHistory` returns synthetic history with fewer baseline days than `ReadinessThresholds.minimumBaselineDays` for all three signals and a sample for today, so only `.baseline` inputs are missing. In `DemoRecoveryHistory`, `Scenario` gains `var baselineDays = DemoRecoveryHistory.baselineDays` (14), set to 5 for `notEnoughHistory`, and `inputs(for:on:calendar:)` builds `priorDays` from `scenario.baselineDays` instead of the static value.
**Contract**: `DemoFixture` is `CaseIterable`, `Codable` and raw-string, so `-fixture healthGuidance` and `-fixture notEnoughHistory` work with no `LaunchConfiguration` change. Exhaustive `switch` statements over `DemoFixture` (inventory: `DemoRecoveryInputsRepository.swift` `inputs(for:)`, `DemoRecoveryHistory.swift` `Scenario.init`) are updated. `DemoFixtureWorkoutSource` is unchanged: both new fixtures keep a planned workout, so `DemoTrainingPlanRepositoryTests.swift:34` (all fixtures) still holds without edits.

**File**: `RunReadyTests/DesignThemeTests.swift` (new), `RunReadyTests/TodayViewModelTests.swift`, `RunReadyTests/TodayLiveStatesTests.swift`, `RunReadyTests/DemoCompositionTests.swift`, `RunReadyTests/WelcomeFlowTests.swift`, `Packages/RunReadyKit/Tests/DemoDataTests/DemoFixtureTests.swift`
**Intent**: Tests that can fail for AC-3, AC-5 and AC-7.
**Contract**:
- `DesignThemeTests` (`@Suite struct DesignThemeTests {}`): for every `Suggestion.allCases`, the theme is `go`, `easy` or `rest`.
- `TodayViewModelTests` additions: the Keep, Reduce and Rest fixtures give themes `go`, `easy`, `rest` and the headlines of S-07, S-08, S-09. A Keep fixture whose decider returns `.decided(AIDecision(suggestion: .rest, citedFactors: [.hrv], explanation: …))` through the existing `FixedOutcomeDecider` shows `category == "High readiness"` and `theme == .rest` (this fails if the theme follows the category). `missingSleep` gives `incompleteData` with headline `"Your call."`, message `"Not enough data for a recommendation."`, a chip `"Missing: sleep"` and no ready display. `notEnoughHistory` gives `incompleteData` with message `"Still learning your normal."` and chips that all end with `" history"`. Loading and `healthGuidance` and `retry` give `neutral`.
- Edited expectations, because the copy changed on purpose (five workout-format expectations plus the completeness and disclaimer ones, by file and line at the base commit): `TodayViewModelTests.swift:67` `"Easy · 40 min"` becomes `"Easy run, 40 min"`; `:83` `"Tempo · 30 min"` becomes `"Tempo run, 30 min"`; `:85` `"Easy · 20 min"` becomes `"Easy run, 20 min"`; `:156` `"Intervals · 45 min"` becomes `"Intervals session, 45 min"`; `:276` `"Easy \u{00B7} 30 min"` (the escaped form) becomes `"Easy run, 30 min"`; `:98` becomes `"Not enough data for a recommendation."`; `:99` asserts that `chips` contains `"Missing: sleep"` instead of `missingItems` containing `"Today's sleep"`. `TodayLiveStatesTests.swift:96` and `:98` keep their assertions and each gains an exact-string assertion of the new disclaimer. Completeness proof: a search for both `·` and `\u{00B7}` across `RunReady`, `RunReadyTests`, `Packages` and `.maestro` at the base commit finds only `TodayViewModel.swift:218` (the production formatter, replaced in P2), `OnboardingViewModel.swift:242` and `OnboardingViewModelTests.swift:108` (Onboarding's own text, untouched) and the five test lines above (`TodayViewModelTests.swift:67, 83, 85, 156, 276`). The implementer repeats the same search after P2 and expects only the two Onboarding hits.
- `TodayLiveStatesTests`: the guidance tests keep their assertions. Add one that the message does not contain "denied" and that `retry()` reloads.
- `DemoCompositionTests.swift:36`: add `.healthGuidance` and `.notEnoughHistory` to the fixture arguments and extend the `switch` case list accordingly (`healthGuidance` gives `.healthAccessGuidance`, so the first arm lists it).
- `WelcomeFlowTests.swift:36-42`: add `-fixture healthGuidance` and `-fixture notEnoughHistory` rows.
- `DemoFixtureTests.swift` (free functions): `healthGuidance` throws `.healthUnavailable`, `notEnoughHistory` reports incomplete data whose missing inputs are all `.baseline`.

#### Automated Verification

- The new files join the project with `xcodegen generate`.
- The Swift package tests pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- The Demo fixture tests pass with `xcrun swift test --package-path Packages/RunReadyKit --filter '^DemoDataTests\.'`.
- The theme and completeness tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/DesignThemeTests -only-testing:RunReadyTests/TodayViewModelTests test`.
- The completeness and Demo composition tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayViewModelTests -only-testing:RunReadyTests/DemoCompositionTests test`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- No existing identifier was removed or renamed: `sh -c '! git diff --unified=0 8bdd27e4ecd68def0415514b8a3c00dc9904c638 -- RunReady/Composition/A11yID.swift | grep -qE "^-[^-]"'`.
- No colour literal or system colour is left in the three feature folders: `sh -c '! grep -rnE "Color\(|UIColor\(|#[0-9A-Fa-f]{6}|\.(red|orange|blue|green|gray|white|black|primary|secondary)([^A-Za-z]|$)" RunReady/Features/Welcome RunReady/Features/HealthAccess RunReady/Features/Today'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The Maestro regression flows still pass against the new layout with `maestro test .maestro/flows`, after the build above and `xcrun simctl install booted .build/DerivedData/Build/Products/Debug-iphonesimulator/RunReady.app`.

## Phase 3: Maestro regression and screenshot capture

Skill: implement

Keep the Maestro regression flows passing with the new copy, add flows for the new states, add the capture flows that produce the screenshots for AC-1, AC-4, AC-6 and AC-8, and fix the four defects the captures found (the first four items under Changes Required below). Apart from those fixes, production code does not change.

#### Changes Required

**File**: `RunReady/Features/Today/TodayViewModel.swift`, `RunReady/Features/Today/TodayView.swift`, `RunReadyTests/TodayViewModelTests.swift`
**Intent**: Today loads once at launch. Confirm the cause at run time first (see Technical Assumptions). Then the view model owns the rule (views hold no logic): it refreshes on becoming active only if the app has been in the background since the last load. The view passes the scene phase to the view model, for example `viewModel.scenePhaseChanged(to:)`, and the view model remembers that `.background` was seen and clears the mark when it loads. Unit tests (Swift Testing, the existing `TodayViewModelTests` suite, a counting repository): launch activation does not reload; inactive then active does not reload; background, inactive, active reloads exactly once. The `retry` fixture is not changed. Result: `-fixture retry` shows S-12 and the `today-fixtures` Maestro flow passes.

**File**: `RunReady/Features/Today/RecommendationTodayContent.swift`
**Intent**: The explanation text of S-24 and S-11 wraps in full, with no ellipsis, at the default and the largest sizes. Find the truncation (a line limit, a fixed height or a frame proposal that gives the text one line) and remove it, using a vertical fixed size only if that is the cause.

**File**: `RunReady/Design/DesignChipFlow.swift`, `RunReady/Design/DesignChip.swift`
**Intent**: A chip wider than its row is limited to the row width and wraps its text (for example "Resting heart rate" at accessibility sizes). `DesignChipFlow` proposes at most the row width to each chip and measures it with that width, and `DesignChip` lets its text wrap over several lines inside the capsule.

**File**: `RunReady/Features/Today/TodayHeader.swift`
**Intent**: At accessibility text sizes the Demo badge and the date are stacked vertically (badge first or last as the frame order allows) so the date never breaks mid-word. At regular sizes the layout stays as it is (date left, badge top right). Both Today layouts use `TodayHeader`, so both are fixed. Use the environment `dynamicTypeSize.isAccessibilitySize` or `ViewThatFits`, with no new tokens.

**File**: `.maestro/flows/today-demo.yaml`
**Intent**: Keep every existing assertion (`today.demoBadge`, `today.category`, `today.suggestion`, text `Keep today's session`, `today.rationale`, `today.disclaimer`) and add the new frame copy: `today.headline` visible and text `Go run.` visible.

**File**: `.maestro/flows/today-fixtures.yaml` (new)
**Intent**: One flow, several launches with `-demoMode` and `-fixture`, asserting the copy and identifiers of each Today state (launch argument form as in `today-demo.yaml`, for example `-fixture: reduce`). Reduce: text `Go easy.`, `today.category`, text `Reduce: run easy instead`. Rest: text `Rest up.` and text `Rest: skip today's run`. `missingSleep`: text `Your call.`, text `Not enough data for a recommendation.`, `today.completeness` visible and `today.category` not visible. `notEnoughHistory`: text `Still learning your normal.` and `today.category` not visible. `loading`: `today.loading` visible and text `One sec.*` (the combined element's label holds both lines, and Maestro text is a regular expression over the whole label). `retry`: `today.error` visible, tap `today.retry`, then `today.headline` visible. `healthGuidance`: `today.healthGuidance` visible and `today.healthGuidanceRetry` visible. Text that the frames write with a typographic apostrophe is matched with `.` for that character (D7). Every state also asserts `today.demoBadge`. The `retry` launch must show S-12 (`today.error` visible) after a single load.

**File**: `.maestro/flows/welcome-health-access.yaml` (new)
**Intent**: Welcome and the Health access states. Clean launch: `welcome.title` and text `Know if today is a day to run, go easy or rest.` and `welcome.tryDemo` visible. Tap `welcome.useHealth`, then `healthAccess.title`, `healthAccess.types` and `healthAccess.allow` visible. Then launches with `-healthAccess: unavailable` (tap `welcome.useHealth`, tap `healthAccess.allow`, `healthAccess.error` visible with text `Apple Health isn.t available on this device.` (`.` matches the typographic apostrophe), button text `Try again`), `-healthAccess: failed` (error text `Health access couldn.t be requested.`) and `-healthAccess: pending` (button text `Waiting for Apple Health` visible after the tap). No Health prompt is ever shown, because the override replaces the repository.

**File**: `.maestro/capture/welcome-health-access.yaml`, `.maestro/capture/today-states.yaml`, `.maestro/capture-ax/today-states-ax.yaml` (new)
**Intent**: Screenshot flows, kept outside `.maestro/flows` so `maestro test .maestro/flows` does not run them. Before every `takeScreenshot` the flow waits (`extendedWaitUntil`) for a state-specific element of that state (for example `today.error` for S-12, `today.healthGuidance` for S-13, `today.headline` for S-07 to S-09, `today.completeness` for S-11 and S-24, `today.loading` for S-10, `welcome.title`, `healthAccess.title` and `healthAccess.error`), so no capture is blank. They use `takeScreenshot: ${SHOTS}/S-nn-${MODE}` with the environment variables `SHOTS` and `MODE`, and the same launch arguments as the regression flows. `welcome-health-access.yaml`: S-01, then tap `welcome.useHealth` and S-02, then the `pending`, `unavailable` and `failed` launches for S-21, S-23 and S-22. `today-states.yaml`: `-fixture` keep S-07, reduce S-08, rest S-09, loading S-10, missingSleep S-11, retry S-12, healthGuidance S-13, notEnoughHistory S-24. `today-states-ax.yaml`: keep (S-20), reduce, rest and missingSleep, each as `S-20-<fixture>-top-${MODE}` and, after `scroll` to the end, `S-20-<fixture>-end-${MODE}`; plus Welcome and Health access at the same size.

#### Automated Verification

- The Maestro regression flows pass with `maestro test .maestro/flows`, after the app is built by the profile's build command (the full app test command below) and installed with `xcrun simctl install booted .build/DerivedData/Build/Products/Debug-iphonesimulator/RunReady.app`.
- The whole app test target still passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- The Swift package tests still pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- The capture flows run without error in both appearances with `sh -c 'for m in light dark; do xcrun simctl ui booted appearance $m && maestro test -e MODE=$m -e SHOTS=.build/qa/run-18 .maestro/capture || exit 1; done'`.
- The AX capture flows run at the largest text size with `sh -c 'xcrun simctl ui booted content_size accessibility-extra-extra-extra-large && for m in light dark; do xcrun simctl ui booted appearance $m && maestro test -e MODE=$m -e SHOTS=.build/qa/run-18 .maestro/capture-ax || exit 1; done; xcrun simctl ui booted content_size large'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The Today reload rule passes its tests with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayViewModelTests test`.
- The colour guard finds nothing with `sh -c '! grep -rnE "Color\(|UIColor\(|#[0-9A-Fa-f]{6}|\.(red|orange|blue|green|gray|white|black|primary|secondary)([^A-Za-z]|$)" RunReady/Features/Welcome RunReady/Features/HealthAccess RunReady/Features/Today'`.

#### Manual Verification

How each state is reached, and which screenshot proves each criterion. Screenshots are in `.build/qa/run-18/` as `S-nn-light.png` and `S-nn-dark.png`. The approver compares each with `context/design/screens/png/S-nn-light.png` and `S-nn-dark.png`.

| State | Frame | How it is reached |
| --- | --- | --- |
| Welcome | S-01 | Clean launch, no argument |
| Health access | S-02 | Welcome, tap "Use my Health data" |
| Requesting, unavailable, request failed | S-21, S-23, S-22 | Launch with `-healthAccess pending`, `unavailable`, `failed`; Welcome, "Use my Health data", then "Continue" |
| Today Keep, Reduce, Rest | S-07, S-08, S-09 | `-demoMode -fixture keep`, `reduce`, `rest` |
| Loading | S-10 | `-demoMode -fixture loading` |
| Incomplete data | S-11 | `-demoMode -fixture missingSleep` |
| Failed | S-12 | `-demoMode -fixture retry` (first load fails) |
| Health access guidance | S-13 | `-demoMode -fixture healthGuidance` |
| Not enough history | S-24 | `-demoMode -fixture notEnoughHistory` |
| Largest text size | S-20 | Keep fixture at `accessibility-extra-extra-extra-large`, top and scrolled end |
| No plan | S-14 | Xcode preview "No training plan" in `TodayView.swift`, light and dark variants (no run-time path reaches it without navigation) |

- AC-1: the 13 pairs of screenshots S-01, S-02, S-07 to S-13 and S-21 to S-24 (light and dark), the S-20 pairs from the AX flows and the S-14 preview match their frames in theme, shape, layout and copy. Dynamic data text (rationale sentence, factor names, workout minutes) may differ, as the design README allows. The one accepted copy difference is the suggestion line (for example "Keep today's session") that S-07 to S-09 do not show; it is kept for AC-4, `today.suggestion` and the Maestro assertion. The number of missing-data chips may also differ (S-11 and S-24 show one chip; the app shows one per missing input). The disclaimer, the workout format, the "Planned:" line and the S-23 apostrophe must match.
- AC-2: the colour guard grep finds nothing, and every value in `RunReady/Design/DesignTokens.swift` for `go`, `easy`, `rest` and `neutral` equals the `tokens.json` value (read side by side). The screenshots use only token colours.
- AC-4: in S-07, S-08 and S-09 (light and dark) the category chip (for example "High readiness") and the suggestion line (for example "Keep today's session") are readable text, and the same screens still carry both texts when viewed in greyscale.
- AC-6: in the `S-20-<fixture>-top` and `-end` pairs at the largest size, the headline, the planned workout, the suggestion and the complete rationale show with no ellipsis, the chips wrap, and the last line of the disclaimer is not under the tab bar. The Welcome and Health access captures at that size show the whole title, text and button with no clipping.
- AC-8: the Demo badge is at the top right in S-07 to S-13 and S-24, the disclaimer is visible in S-07, S-08, S-09, S-11 and S-24 and above the tab bar, and Welcome and Health access (before Demo) show no badge.

## Testing Strategy

- Unit (Swift Testing, RunReadyTests and DemoDataTests): theme mapping and the category-versus-suggestion case (AC-3), completeness presentation and fixtures (AC-5), launch arguments, Welcome and Health access copy, and the pinned identifiers (AC-7). Fixtures are synthetic and deterministic with the fixed Demo clock.
- Maestro regression in Demo Mode: identifiers plus the changed copy (AC-4 text, AC-7, AC-8 badge and disclaimer).
- Manual with screenshots from Maestro capture flows: AC-1, AC-2, AC-4, AC-6, AC-8. There are no snapshot tests (AGENTS.md).
- NFR-1 (privacy): the new launch argument and fixtures use synthetic data only, and no network or SDK is added. NFR-2 (insufficient data): the completeness states show no category and never describe poor recovery (AC-5).
- Dark mode and light mode come from the system setting (`xcrun simctl ui booted appearance`), and the theme colours are adaptive, so no view branches on the colour scheme.

## References

- Frozen requirements: `handoff/requirements.md`
- Release scope: `context/product/releases/mvp.md` (E-1; FR-008, FR-009, FR-014)
- NFRs: `context/product/nfr.md` (NFR-1, NFR-2)
- Design: `context/design/README.md`, `context/design/design-system/tokens.json`, `context/design/screens/SCREENS.md`, `context/design/screens/screens.json`, `context/design/screens/build.py:5-8` (shape paths)
- Architecture: `context/tech/architecture.md`, `AGENTS.md` (Swift conventions, UI design)

## Progress

### Phase 1: Welcome and Health access

#### Automated

- [ ] 1.1 Add the new files to the Xcode project
- [ ] 1.2 Pass the Swift package tests
- [ ] 1.3 Pass the Demo Health access repository tests
- [ ] 1.4 Pass the Welcome, Health access, launch and identifier tests
- [ ] 1.5 Pass the whole app test target
- [ ] 1.6 Find no colour literal or system colour in Welcome and Health access
- [ ] 1.7 Pass lint and format

### Phase 2: Today states, themes and the completeness presentation

#### Automated

- [ ] 2.1 Add the new files to the Xcode project
- [ ] 2.2 Pass the Swift package tests
- [ ] 2.3 Pass the Demo fixture tests
- [ ] 2.4 Pass the theme and Today view model tests
- [ ] 2.5 Pass the completeness and Demo composition tests
- [ ] 2.6 Pass the whole app test target
- [ ] 2.7 Keep every existing accessibility identifier
- [ ] 2.8 Find no colour literal or system colour in the three feature folders
- [ ] 2.9 Pass lint and format
- [ ] 2.10 Pass the Maestro regression flows

### Phase 3: Maestro regression and screenshot capture

#### Automated

- [x] 3.1 Pass the Maestro regression flows — a3c66a7
- [x] 3.2 Pass the whole app test target — a3c66a7
- [x] 3.3 Pass the Swift package tests — a3c66a7
- [x] 3.4 Run the capture flows in light and dark — a3c66a7
- [x] 3.5 Run the capture flows at the largest text size — a3c66a7
- [x] 3.6 Pass lint and format — a3c66a7
- [x] 3.12 Pass the Today reload rule tests — a3c66a7
- [x] 3.13 Find no colour literal or system colour in the three feature folders — a3c66a7

#### Manual

- [ ] 3.7 AC-1: compare each state screenshot with its frame in light and dark
- [ ] 3.8 AC-2: confirm the colour guard and the token values
- [ ] 3.9 AC-4: confirm category and suggestion are text on S-07, S-08 and S-09
- [ ] 3.10 AC-6: confirm the largest text size shows the full recommendation and rationale
- [ ] 3.11 AC-8: confirm the Demo badge and the disclaimer
