---
requirements_sha256: "sha256:3da180c2f694699b04cfdeaf06dfe44fcc12647bf194333128ca78b0a4bc9cfa"
base_sha: "57c23d1c73a95923fe05f8de1b788ce159b360ef"
research_sha256: null
ticket: "linear:RUN-21"
docs: {"context/product/nfr.md": "sha256:815078d64f9dfef5ea07954f95a5d98be736136c859fbbf0b0627316422cba95", "context/product/prd.md": "sha256:84587991284c4d7989a1a04dc8b609085a354b3efa6959aa198b1ed7b35af97c"}
plan_revision: 4
---

# Plan for adding cheerful animations to the iPhone app

## Overview

The app has no animation code today. This change adds one motion style, the owner-approved A variants of the working prototype (Launch for Go run, Roll in for Go easy, Settle for Rest up, Hop into place for a rated run), to Today, the rating flow, Welcome and setup, Week and Edit week, with a calm Reduce Motion version. The design constraint is continuity: one state flows into the next, shared elements travel, and an interrupted animation continues from where it is.

Delivery in five phases, each leaving the app working:

- **P1** the motion foundation (`DesignMotion.swift`, haptics) and the press of the two button styles.
- **P2** Today: persistent background shape and theme above the state switch, the three entrances, the loading ring.
- **P3** the finished run and the rating, Hop into place.
- **P4** Welcome and setup as one continuous flow.
- **P5** Week and Edit week, the motion documentation in `context/design/motion/`, and a synthetic Demo Mode recording.

## Current State Analysis

- No animation exists: `grep` finds no `withAnimation` or `.animation` in `RunReady/`. `DesignButtonStyle.swift:21-30` changes the offset instantly and `DesignChoiceStyle.swift:31` fades opacity.
- `TodayView.swift:25-30` swaps `QuietTodayContent` and `RecommendationTodayContent` inside a `Group`, and `RecommendationTodayContent.swift:21-23` owns `designBackdrop` and `themedScreen`, so every state change tears the background down.
- `TodayViewModel.load()` sets `.loading` on every reload (`TodayViewModel.swift:~96`), so a reload returns to loading before the same decision comes back.
- `RunReadyApp.swift:47-79` switches phases (welcome, health access, onboarding) with no transition, and `OnboardingView.swift:21-27` swaps questions and preview inside one `Group`.
- `WeekView.swift` rows already use `DayRow.id = LocalDay` (`WeekViewModel.swift:31`), so identity by day exists.
- The Maestro flows use `assertVisible` by identifier and no explicit timeouts; the capture flows use `waitForAnimationToEnd` (`.maestro/capture/today-states.yaml:12`).
- The design README (`context/design/README.md`) has no motion section. RUN-17 left motion and haptics out.

## Desired End State

Every area in the ticket moves in the approved style. The final frame of each animation equals today's approved layout. With Reduce Motion on, nothing slides, bounces or scales. Existing app tests and Maestro flows pass unchanged. The motion style and the prototype are in `context/design/motion/`.

## What We're NOT Doing

- Mascots, cartoon illustrations and sports clichés.
- Sound.
- Changes to recommendations, copy, colours or layout beyond what movement needs.
- Celebrating missing data, or presenting it as good or poor recovery.
- Apple Watch animations.
- Third-party animation libraries.
- Domain, Data, DemoData or dependency changes.

## Implementation Approach

Technical decisions taken under the owner's delegation (source `Owner`, no ledger question was needed):

1. **Continuity first.** The owner asked for cheerful, energetic and smooth, with animations flowing into each other. Continuity is the main design constraint, not polish.
2. **One persistent scene.** The background-shape host and the theme live at the Today container above the state switch, so loading, recommendation, rating and completed never tear it down. Outgoing and incoming content overlap with no blank frame. Onboarding has a shared progress bar and container with content moving in the direction of travel, and Welcome flows into setup.
3. **All timing in `RunReady/Design/DesignMotion.swift`.** Named `.spring(duration:bounce:)` values with the prototype's A numbers, staggers, distances and the rating energy rule (Flying and Good full, Okay bounce at most 0.15, Heavy and Wrecked bounce 0 and 1.3x duration, no letter hop). Views never hold literal timings. Springs only, so interrupted animations keep velocity; no `Task.sleep`, timer or `DispatchQueue` to sequence (use animation delays, `phaseAnimator`, `keyframeAnimator` or completion criteria). The one exception is the loading ring's endless slow turn.
4. **Reduce Motion in one place.** `DesignMotion` resolves it to a short opacity fade and zero offset, scale and path change. Loading under Reduce Motion is still.
5. **The wave** is an `Animatable` `Shape` that interpolates control points. The arrow's tail extends to -200 so overshoot shows no gap. The final frame equals today's layout.
6. **First frame.** Headline and card title are visible from the first frame (opacity at least 0.6, on screen); buttons take taps at once (AC-5). Card travel is at most 13 pt so it never covers the disclaimer.
7. **Entrance identity.** An entrance plays when a decision first appears in the session or changes, not on tab return, scroll or a reload of the same decision. `TodayViewModel.entranceID` keeps its identity through a reload and `displayState` keeps the previous content while reloading; both are unit tested.
8. **Run done, A.** One travelling element carries the chosen row into the Felt good chip, and the title grows into the display headline.
9. **Loading and calm states.** The ring shows only on the first load. The dotted ring turns slowly. It must not stop Maestro: the flows only `assertVisible` an identifier, which does not wait for idle, and P2 re-runs them unchanged. Missing-data, failed and access states only fade (AC-7).
10. **Week and haptics.** Rows keep identity by day; runs move with matched geometry; a newly completed run draws its check mark once. `.sensoryFeedback`: light impact on main buttons, selection on chips and ratings, success once for a Flying or Good save, never for Heavy or Wrecked.
11. **Buttons** press down in 80 ms and spring back (0.3, 0.45) in `DesignButtonStyle` and `DesignChoiceStyle`.
12. **Documentation.** The motion style and the approved prototype go in `context/design/motion/` with one added row in `context/design/README.md`. Earlier runs only touched `context/design/` in `5a47e09` (RUN-17) and RUN-18 listed it as prohibited, so this plan allows exactly those new files.
13. **No Domain, Data or Watch changes, and no new dependency.**

Derived from the code (source `Code`):

- **Tests.** `targeted_test` runs only the `RunReadyKit` package, and this change touches none of it, so a `tdd` phase could not record a red run. As in run-18, every phase is `implement`, and the unit tests of the pure motion rules run through the profile's `build` command with `-only-testing:RunReadyTests/<Suite>`. Each new suite declares `@Suite struct X {}`.
- **Guard.** Views must not hold timings. The guard checks only lines this change adds (git diff against the base plus new untracked files, excluding `DesignMotion.swift`, `*PreviewSupport.swift` and `*PreviewScenario.swift`), because `Task.sleep` already exists in two preview-support files. P1 shows the pattern can fail.
- **Design sources** (AGENTS.md "UI design"): `context/design/README.md`, `context/design/design-system/tokens.json` and the Today frames S-07 to S-13, the rating frames S-16, S-17, S-36 to S-39, Welcome S-01, setup S-03 to S-06, S-28 to S-30, Week S-18, S-33, S-34 and Edit week S-19, S-31, S-32, S-35. Final frames must still match them.

## Technical Assumptions

- The ledger has no open question for this plan.
- A reload (plan change or foreground) still sets the raw `.loading` state, as at the base commit, and the existing tests keep pinning it. The views read `displayState`, which keeps the previous content while a decision is known, and `entranceID` keeps the last decision's identity, so a reload of the same decision neither shows the ring nor replays the entrance.
- Success haptic fires for Flying and Good only (scores 5 and 4). Okay gets selection only.
- The prototype is read from `/Users/polszacki/Developer/CodingPole/runready-design-handoff/mockups/motion-batch-1.html`, outside the repository, and copied into `context/design/motion/`.
- `-only-testing:RunReadyTests/<Name>` runs zero tests, and still exits 0, unless `<Name>` is a `@Suite`. Suites named here that exist: `TodayViewModelTests`, `TodayLiveStatesTests`, `TodayRatingTests`, `WelcomeFlowTests`, `WelcomeViewModelTests`, `OnboardingViewModelTests`, `WeekViewModelTests`, `EditWeekViewModelTests`, `WeekCompletionTests` (the implementer confirms each is a `@Suite` before the step ends).
- AC-6 and the on-device parts of the other manual ACs are for the owner on a physical iPhone.
- NFR-1 and NFR-2: no health data is touched and the data-completeness message is unchanged; missing data is never celebrated (AC-7).
- Simulator `iPhone 18 Pro` (OS 27.2) is the profile's. Screenshots and the recording go to `.build/qa/run-21/` (git-ignored with `.build`).

## Rollout and Rollback

Not applicable beyond the repository: a local prototype with no CI and no release channel (AGENTS.md). Rollback is reverting the checkpoint commits of the phase. The motion has no flag; the only switch is the system Reduce Motion setting.

## Scope

```yaml
allowed:
  - "RunReady/Design/**"
  - "RunReady/Features/Today/**"
  - "RunReady/Features/Welcome/**"
  - "RunReady/Features/HealthAccess/**"
  - "RunReady/Features/Onboarding/**"
  - "RunReady/Features/Week/**"
  - "RunReady/RunReadyApp.swift"
  - "RunReady/Composition/A11yID.swift"
  - "RunReadyTests/**"
  - ".maestro/**"
  - "context/design/motion/**"
  - "context/design/README.md"
requires_approval: []
prohibited:
  - "Packages/RunReadyKit/**"
  - "RunReadyWatch/**"
  - "RunReadyWatchUITests/**"
  - "RunReady/Navigation/**"
  - "RunReady/Features/Launch/**"
  - "project.yml"
  - "context/design/design-system/**"
  - "context/design/screens/**"
```

New app and test files need no `project.yml` change (the targets take `sources: [RunReady]` and `[RunReadyTests]`). Run `xcodegen generate` first in every phase that adds files.

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P5 | manual: confirm the owner's message of 2026-12-17 "Go with A - cheerful and energetic are good directions" (recorded in the ticket) and the prototype copy made in P1 in `context/design/motion/motion-batch-1.html` | The prototype file exists in `context/design/motion/` and the motion README cites the owner's message |
| AC-2 | P5 | manual: watch `.build/qa/run-21/motion-demo.mp4` for all six areas | The recording shows each area using the one motion style |
| AC-3 | P5 | manual: launch `-demoMode -fixture keep`, `reduce`, `rest` and watch each entrance | Three distinct entrances: Launch, Roll in, Settle |
| AC-4 | P5 | manual: Reduce Motion on, walk the recording flow | Only short fades; the pure resolver is also covered by `DesignMotionTests` in P1 |
| AC-5 | P2 | automated: xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayEntranceTests -only-testing:RunReadyTests/DesignMotionTests test | First-frame opacity at least 0.6, card travel at most 13 pt and a stable entrance identity (constants), plus behavioural evidence in P2 and P3: the Maestro flows that tap during the entrance and the hop with no wait, and the guard that no entrance code blocks input |
| AC-6 | P5 | manual: run the Demo flow on a physical iPhone | No visible stutter (user, on device) |
| AC-7 | P5 | manual: `-fixture missingSleep`, `retry`, `healthGuidance` | Calm fade only, no bounce |
| AC-8 | P5 | automated: xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test | The whole app test target passes, and `maestro test .maestro/flows` passes with no removed check and no longer timeout |
| AC-9 | P5 | manual: watch the recording and the device for the listed transitions | No blank frame, jump or restarting animation |

## Phase 1: Motion foundation and buttons

Skill: implement

Create the one file that holds every motion number, the Reduce Motion resolution and the haptics, and use it in the two button styles. Nothing else moves yet, so the app looks the same except that buttons press and spring back.

#### Changes Required

**File**: `RunReady/Design/DesignMotion.swift` (new)
**Intent**: The single home of timing. Named springs from the approved prototype's A values (`MOTION` in `motion-batch-1.html`, copied into `context/design/motion/` in P1, before any value from it is used): Launch arrow (0.55, 0.32, from -430, tail -200), Launch word (0.45, 0.45, from -18, at 60 ms, gap 50 ms), card (0.5, 0.45, from 13, delay 90 ms), chip (0.35, 0.45, from 0.8, delay 220 ms, gap 45 ms), Roll in wave (0.95, 0.12, shift 90, flat 0.06) and words (0.8, 0.18, gap 110 ms) and card (0.9, 0.1, delay 120 ms), Settle circle (1.15, 0), head (1.0, 0) and the card fade (600 ms), Hop into place (fly 0.5/0.28, title 0.5/0.3, others fade 150 ms, hop lift 12, Okay lift 6, hop gap 30 ms, hop spring 0.4/0.4), press (down 80 ms, back 0.3/0.45). Also the step and row staggers used in P4 and P5.
**Contract**: `enum DesignMotion` with `struct Spring { duration, bounce }` and `Animation` accessors built only with `.spring(duration:bounce:)`, delays through `.delay(_:)` on the animation. A pure `RatingEnergy` rule: score 5 and 4 as given, score 3 bounce `min(b, 0.15)`, scores 2 and 1 bounce 0 and duration x1.3, no letter hop for 2 and 1. A pure `resolve(_:reduceMotion:)` that returns, under Reduce Motion, a short opacity fade (from 0.6) with zero offset, scale and path change. `EnvironmentValues.designMotionReduced` read from `accessibilityReduceMotion`. First-frame rules as constants: headline and card title opacity at least 0.6 and inside the screen, card travel at most 13 pt. The one non-spring exception is the loading ring's endless turn (a slow continuous rotation), declared here and nowhere else.

**File**: `context/design/motion/motion-batch-1.html` (new), `context/design/motion/README.md` (new)
**Intent**: Copy the approved prototype from `/Users/polszacki/Developer/CodingPole/runready-design-handoff/mockups/motion-batch-1.html` first, before any value from it is used, and start the motion README (the style, the A variants, and a pointer to `RunReady/Design/DesignMotion.swift` as the one place that holds numbers).
**Contract**: The README records the owner's message of 2026-12-17 "Go with A - cheerful and energetic are good directions" as quoted in the ticket. No generated design file is edited.

**File**: `RunReady/Design/DesignFeedback.swift` (new)
**Intent**: The haptics, in one place, through `.sensoryFeedback` only.
**Contract**: Light impact for main buttons, selection for chips and ratings, success once when a Flying or Good rating is saved, never success for Okay, Heavy or Wrecked (pure `RatingFeedback.kind(for score:)` so it is testable).

**File**: `RunReady/Design/DesignButtonStyle.swift`, `RunReady/Design/DesignChoiceStyle.swift`
**Intent**: Press down in 80 ms, spring back (0.3, 0.45), driven by `configuration.isPressed` with `DesignMotion` animations, so an interrupted press keeps its velocity. Replace today's instant offset and the choice style's opacity change.
**Contract**: Same layout, same colours, same identifiers. Under Reduce Motion the press is a colour or opacity change only, with no offset.

**File**: `RunReadyTests/DesignMotionTests.swift` (new)
**Intent**: `@Suite struct DesignMotionTests {}` with parameterized tests.
**Contract**: Reduce Motion gives opacity only with zero offset and scale; the rating energy rule for scores 1 to 5; first-frame constants (opacity at least 0.6, card travel at most 13); feedback kind per score; press values equal 80 ms and (0.3, 0.45).

#### Automated Verification

- The new files join the project with `xcodegen generate`.
- The motion tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/DesignMotionTests test`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- No line this change adds to a production file holds a spring, ease, sleep or timer outside `DesignMotion.swift` (existing code and `*PreviewSupport.swift` and `*PreviewScenario.swift` are excluded) with `sh -c '! { git diff --unified=0 57c23d1c73a95923fe05f8de1b788ce159b360ef -- RunReady ":(exclude)RunReady/Design/DesignMotion.swift" ":(exclude)*PreviewSupport.swift" ":(exclude)*PreviewScenario.swift"; git ls-files -o --exclude-standard RunReady | grep -vE "DesignMotion.swift|PreviewSupport.swift|PreviewScenario.swift" | xargs -I{} sed "s/^/+/" {}; } | grep -E "^\+[^+].*(\.spring\(|\.easeIn|\.easeOut|\.linear\(|\.interpolatingSpring|Task\.sleep|DispatchQueue|Timer\.scheduledTimer|\.bouncy|\.snappy|\.smooth)"'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The guard's pattern matches a line that adds a spring, so it can fail: `sh -c 'echo "+    .spring(duration: 1)" | grep -qE "^\+[^+].*(\.spring\(|\.easeIn|\.easeOut|\.linear\(|\.interpolatingSpring|Task\.sleep|DispatchQueue|Timer\.scheduledTimer|\.bouncy|\.snappy|\.smooth)"'`.
- The approved prototype is copied before its values are used: `sh -c 'test -s context/design/motion/motion-batch-1.html && test -s context/design/motion/README.md'`.

## Phase 2: Today entrances, loading and continuity

Skill: implement

Make Today one continuous scene. One persistent background-shape host and the theme live at the Today container, above the state switch, so loading, recommendation, rating and completed states never tear it down. Add the three decision entrances and the loading ring.

#### Changes Required

**File**: `RunReady/Design/DesignShape.swift`
**Intent**: Make the shapes animatable and persistent. The wave is an `Animatable` `Shape` that interpolates its control points (Roll in: start 90 left and squashed to 6% of its height). The arrow's tail extends to -200 so overshoot never shows a gap. The dotted ring turns slowly. The final frame of each shape equals today's approved layout exactly.
**Contract**: `DesignShape` keeps `init(kind:)`. A new `DesignShapeHost` holds the current kind and the incoming one, so a change draws both for the overlap and never an empty frame. Hit testing stays off and VoiceOver stays hidden.

**File**: `RunReady/Features/Today/TodayView.swift`, `RunReady/Features/Today/RecommendationTodayContent.swift`, `RunReady/Features/Today/QuietTodayContent.swift`, `RunReady/Features/Today/TodayHeader.swift`
**Intent**: Move `designBackdrop` and `themedScreen` out of the content views into `TodayView`, above the quiet or recommendation switch. State changes run under one `withAnimation`-equivalent `.animation(DesignMotion..., value:)` so outgoing and incoming content overlap. Add the entrances: Go run (Launch: arrow shoots in and shoves the words, card rises 13 pt, chips pop), Go easy (Roll in), Rest up (Settle: circle sinks, no bounce; card fades). Headline and card title are visible from the first frame and buttons take taps at once. Failed, missing-data, health-access and no-plan states use a calm fade only (AC-7).
**Contract**: Views read timings only from `DesignMotion`. Colours only from the theme. Identifiers unchanged. Under Reduce Motion everything resolves to the short fade and the ring is still.

**File**: `RunReady/Features/Today/TodayViewModel.swift`, `RunReady/Features/Today/TodayViewModel+Display.swift`
**Intent**: The ViewModel exposes `entranceID: TodayEntranceID?` (the day and the suggestion of a ready decision). It keeps the last decision's identity through a reload, so decision X, loading, decision X gives one identity and no replay; it differs only when the decision first appears or changes. The ViewModel also exposes `displayState`: while a reload runs and a decision is already known, it is the previous content, so the screen stays still, and the loading ring shows only on the first load. Everything the screen draws comes from one displayed snapshot: `theme`, `backdrop`, the rating card the views read, `showsEditWeek` and `usesQuietStyle` all follow `displayState` while a reload runs, and the rating is replaced only when the reload finishes (`load()` still clears the raw `rating` as today; the views read a held displayed rating). A reload that ends in a different state replaces the held content. The views read `displayState`. The view plays an entrance only when `entranceID` changes (`onChange`), never on tab return or scroll.
**Contract**: The raw `state`, the raw `rating` and every existing test stay unchanged. Pure and `Equatable`. No Domain change.

**File**: `.maestro/flows/today-tap-during-entrance.yaml` (new)
**Intent**: A Demo Mode flow that taps during the entrance, for AC-5: launch, then `tapOn` the Demo badge `today.demoBadge` (`A11yID.Today.demoBadge`), which opens the Demo menu, then `tapOn` the "Finish a run" item `today.demoFinishRun` (`A11yID.Today.demoFinishRun`). Both taps use `waitToSettleTimeoutMs: 0` with no wait before either.
**Contract**: Synthetic data only. It asserts the tap took effect (`today.completed` is visible).

**File**: `RunReadyTests/TodayEntranceTests.swift` (new)
**Intent**: `@Suite struct TodayEntranceTests {}`: ready, reload, same decision keeps the identity and the displayed content throughout (never the loading ring) and so do `theme`, `backdrop`, the rating, `showsEditWeek` and `usesQuietStyle` across the reload, with the rating replaced only when the reload finishes; a different decision changes the identity once; the first load shows loading and has no identity. Reuses the existing Today fakes.
**Contract**: Also asserts AC-5 evidence from the pure constants: first-frame opacity at least 0.6 and card travel at most 13 pt.

#### Automated Verification

- The new files join the project with `xcodegen generate`.
- The entrance and motion tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayEntranceTests -only-testing:RunReadyTests/DesignMotionTests test`.
- The Today view model tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/TodayViewModelTests -only-testing:RunReadyTests/TodayLiveStatesTests test`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- No line this change adds to a production file holds a spring, ease, sleep or timer outside `DesignMotion.swift` with `sh -c '! { git diff --unified=0 57c23d1c73a95923fe05f8de1b788ce159b360ef -- RunReady ":(exclude)RunReady/Design/DesignMotion.swift" ":(exclude)*PreviewSupport.swift" ":(exclude)*PreviewScenario.swift"; git ls-files -o --exclude-standard RunReady | grep -vE "DesignMotion.swift|PreviewSupport.swift|PreviewScenario.swift" | xargs -I{} sed "s/^/+/" {}; } | grep -E "^\+[^+].*(\.spring\(|\.easeIn|\.easeOut|\.linear\(|\.interpolatingSpring|Task\.sleep|DispatchQueue|Timer\.scheduledTimer|\.bouncy|\.snappy|\.smooth)"'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The Maestro regression flows pass with `maestro test .maestro/flows`, after the app is built by the full app test command and installed with `xcrun simctl install booted .build/DerivedData/Build/Products/Debug-iphonesimulator/RunReady.app`. The turning loading ring must not break `today.loading` assertions or add a timeout.
- No added line (compared ignoring whitespace, so a re-indented line is not added; the existing `.disabled(viewModel.isSaving)` line in `RatingCardView.swift` is allowed) uses `allowsHitTesting(false)` or `disabled` on content (the decorative shape is excluded) with `sh -c '! { git diff -w --unified=0 57c23d1c73a95923fe05f8de1b788ce159b360ef -- RunReady ":(exclude)RunReady/Design/DesignMotion.swift" ":(exclude)*PreviewSupport.swift" ":(exclude)*PreviewScenario.swift" ":(exclude)RunReady/Design/DesignShape.swift"; git ls-files -o --exclude-standard RunReady | grep -vE "DesignMotion.swift|PreviewSupport.swift|PreviewScenario.swift|DesignShape.swift" | xargs -I{} sed "s/^/+/" {}; } | grep -vF ".disabled(viewModel.isSaving)" | grep -E "^\+[^+].*(allowsHitTesting\(false\)|\.disabled\()"'`.
- The flow `.maestro/flows/today-tap-during-entrance.yaml` (new) launches `-demoMode -fixture keep`, taps the Demo badge `today.demoBadge` at once to open its menu, then taps `today.demoFinishRun` (its A11yID), with `waitToSettleTimeoutMs: 0` and no wait before either tap, and passes with `maestro test .maestro/flows/today-tap-during-entrance.yaml`.
- The input-blocking guard can fail: `sh -c 'echo "+    .disabled(isAnimating)" | grep -vF ".disabled(viewModel.isSaving)" | grep -qE "^\+[^+].*(allowsHitTesting\(false\)|\.disabled\()"'`.

## Phase 3: Finished run and rating

Skill: implement

Give the finished run its cheerful moment and make the rating flow into the rated state: Hop into place (A). The chosen rating row travels into the Felt good chip and the title grows into the display headline.

#### Changes Required

**File**: `RunReady/Features/Today/CompletedTodayContent.swift`, `RunReady/Features/Today/RatingCardView.swift`, `RunReady/Features/Today/TodayViewModel+Completed.swift`
**Intent**: One travelling element: `matchedGeometryEffect` (or an equivalent single element) carries the chosen row into the chip, the other rows fade in 150 ms, the card and Later fade in 120 ms, the title `Run done.` grows into the display headline, then its letters hop once (none for Heavy or Wrecked, lift 6 for Okay). The energy follows `RatingEnergy`. Run detected: a lively arrival of `Run done.`. Presses and haptics: selection on rating, success once for Flying and Good.
**Contract**: The rated state and the rating-pending state keep their identifiers. A failed save keeps the run pending with no travel. Under Reduce Motion the change is a short cross-fade.

**File**: `RunReady/Features/Today/RatingCardViewModel.swift`
**Intent**: Expose the saved score so the view can run the travel and pick the feedback.
**Contract**: No change to what is saved. `RatingFeedback.kind(for:)` from P1 decides the haptic.

**File**: `.maestro/flows/rating-tap-during-hop.yaml` (new)
**Intent**: A Demo Mode flow for AC-5. It opens the Demo menu with `tapOn` the Demo badge `today.demoBadge`, then taps the "Finish a run" item `today.demoFinishRun`, as `.maestro/flows/pilot-journey.yaml` does, and then taps a rating row during the arrival hop. The menu taps and the rating-row tap each use `waitToSettleTimeoutMs: 0` with no wait before them.
**Contract**: Synthetic data only. It asserts the rated state appears.

**File**: `RunReadyTests/RatingMotionTests.swift` (new)
**Intent**: `@Suite struct RatingMotionTests {}`: the saved score is exposed after a save and not after a failed save; success haptic only for scores 5 and 4.
**Contract**: Uses the existing rating fakes.

#### Automated Verification

- The rating tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/RatingMotionTests -only-testing:RunReadyTests/TodayRatingTests -only-testing:RunReadyTests/DesignMotionTests test`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- No line this change adds to a production file holds a spring, ease, sleep or timer outside `DesignMotion.swift` with `sh -c '! { git diff --unified=0 57c23d1c73a95923fe05f8de1b788ce159b360ef -- RunReady ":(exclude)RunReady/Design/DesignMotion.swift" ":(exclude)*PreviewSupport.swift" ":(exclude)*PreviewScenario.swift"; git ls-files -o --exclude-standard RunReady | grep -vE "DesignMotion.swift|PreviewSupport.swift|PreviewScenario.swift" | xargs -I{} sed "s/^/+/" {}; } | grep -E "^\+[^+].*(\.spring\(|\.easeIn|\.easeOut|\.linear\(|\.interpolatingSpring|Task\.sleep|DispatchQueue|Timer\.scheduledTimer|\.bouncy|\.snappy|\.smooth)"'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The Maestro regression flows pass with `maestro test .maestro/flows`, after the app is built by the full app test command and installed with `xcrun simctl install booted .build/DerivedData/Build/Products/Debug-iphonesimulator/RunReady.app`.
- No added line (compared ignoring whitespace, so a re-indented line is not added; the existing `.disabled(viewModel.isSaving)` line in `RatingCardView.swift` is allowed) uses `allowsHitTesting(false)` or `disabled` on content with `sh -c '! { git diff -w --unified=0 57c23d1c73a95923fe05f8de1b788ce159b360ef -- RunReady ":(exclude)RunReady/Design/DesignMotion.swift" ":(exclude)*PreviewSupport.swift" ":(exclude)*PreviewScenario.swift" ":(exclude)RunReady/Design/DesignShape.swift"; git ls-files -o --exclude-standard RunReady | grep -vE "DesignMotion.swift|PreviewSupport.swift|PreviewScenario.swift|DesignShape.swift" | xargs -I{} sed "s/^/+/" {}; } | grep -vF ".disabled(viewModel.isSaving)" | grep -E "^\+[^+].*(allowsHitTesting\(false\)|\.disabled\()"'`.
- The flow `.maestro/flows/rating-tap-during-hop.yaml` (new) opens the Demo menu with `today.demoBadge`, finishes a Demo run with "Finish a run", taps a rating row during the arrival hop with `waitToSettleTimeoutMs: 0` and no wait before the tap, and passes with `maestro test .maestro/flows/rating-tap-during-hop.yaml`.
- The guard allows the existing line: `sh -c '! { echo "+        .disabled(viewModel.isSaving)"; } | grep -vF ".disabled(viewModel.isSaving)" | grep -qE "^\+[^+].*(allowsHitTesting\(false\)|\.disabled\()"'`.

## Phase 4: Welcome and setup

Skill: implement

A lively first screen and one continuous setup. Welcome to health access to onboarding share a container, the progress bar persists across steps and content moves in the direction of travel. The plan reveal staggers its rows.

#### Changes Required

**File**: `RunReady/Features/Welcome/WelcomeView.swift`, `RunReady/RunReadyApp.swift`
**Intent**: Welcome entrance (title words launch in with the Go springs, buttons rise). The phase switch in `RunReadyApp` animates between welcome, health access and onboarding with overlapping transitions, so no blank frame appears.
**Contract**: Identifiers and copy unchanged. No change to `AppRouter`, which only holds the phase.

**File**: `RunReady/Features/Onboarding/OnboardingView.swift`, `RunReady/Features/Onboarding/PlanPreviewView.swift`, `RunReady/Design/ProgressSegments.swift`, `RunReady/Features/HealthAccess/HealthAccessView.swift`
**Intent**: One container owns `ProgressSegments` (segments fill with a spring), and question content slides in the direction of travel (forward on Next or Continue, back on Back). The preview rows reveal with a stagger and a satisfying plan reveal. Choices use selection haptics. Health access outcome states use a calm fade.
**Contract**: The goal, week and preview steps keep their identifiers. Under Reduce Motion everything is the short fade.

**File**: `RunReady/Features/Onboarding/OnboardingViewModel.swift`
**Intent**: Expose `travel` (`forward` or `back`) set by `continueToWeek`, `showPreview` and `back`.
**Contract**: A display value only, no change to the profile or the saved plan.

**File**: `RunReadyTests/OnboardingMotionTests.swift` (new)
**Intent**: `@Suite struct OnboardingMotionTests {}`: travel is forward after continue and preview and back after back.
**Contract**: Reuses the Onboarding fakes.

#### Automated Verification

- The new files join the project with `xcodegen generate`.
- The onboarding tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/OnboardingMotionTests -only-testing:RunReadyTests/OnboardingViewModelTests -only-testing:RunReadyTests/WelcomeFlowTests -only-testing:RunReadyTests/WelcomeViewModelTests test`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- No line this change adds to a production file holds a spring, ease, sleep or timer outside `DesignMotion.swift` with `sh -c '! { git diff --unified=0 57c23d1c73a95923fe05f8de1b788ce159b360ef -- RunReady ":(exclude)RunReady/Design/DesignMotion.swift" ":(exclude)*PreviewSupport.swift" ":(exclude)*PreviewScenario.swift"; git ls-files -o --exclude-standard RunReady | grep -vE "DesignMotion.swift|PreviewSupport.swift|PreviewScenario.swift" | xargs -I{} sed "s/^/+/" {}; } | grep -E "^\+[^+].*(\.spring\(|\.easeIn|\.easeOut|\.linear\(|\.interpolatingSpring|Task\.sleep|DispatchQueue|Timer\.scheduledTimer|\.bouncy|\.snappy|\.smooth)"'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The Maestro regression flows pass with `maestro test .maestro/flows`, after the app is built by the full app test command and installed with `xcrun simctl install booted .build/DerivedData/Build/Products/Debug-iphonesimulator/RunReady.app`.

## Phase 5: Week, Edit week, motion documentation and evidence

Skill: implement

Week and Edit week keep stable rows and move them when the plan changes. The motion style is documented next to the design system with the approved prototype, and a synthetic Demo Mode recording is produced for the manual checks.

#### Changes Required

**File**: `RunReady/Features/Week/WeekView.swift`, `RunReady/Features/Week/EditWeekView.swift`, `RunReady/Features/Week/WeekViewModel.swift`, `RunReady/Features/Week/WeekViewModel+Display.swift`
**Intent**: Rows keep identity by day (`DayRow.id` is the `LocalDay`) and runs move to their new day with matched geometry. A run that just became done draws its check mark once, with a small flourish; the ViewModel exposes the days newly completed between two loads (pure). Edit week choices use selection haptics and the press springs. Week loading and failed states use a calm fade.
**Contract**: No change to what the plan contains. Reduce Motion: fade only.

**File**: `context/design/motion/README.md`, `context/design/README.md`
**Intent**: Complete the motion README that P1 started (each screen bounces once then stays still, the continuity rules, the rating energy rule, Reduce Motion, haptics). Add one row to the table in `context/design/README.md` that links the motion style.
**Contract**: The prototype itself was copied in P1. One added row only. No generated design file (`screens/png`, `index.html`) is edited.

**File**: `.maestro/capture/motion-states.yaml` (new)
**Intent**: A capture flow that starts with `clearState: true` and covers Welcome, `welcome.tryDemo`, every setup step (goal, week, preview, with the identifiers of `.maestro/flows/onboarding-demo.yaml`) and the plan reveal, ending on Today, then goes in Demo Mode through Go run, Go easy, Rest up, a finished run rated Good, Week and Edit week, with `waitForAnimationToEnd` only where the state is still.
**Contract**: Synthetic data only. No longer timeout and no removed check in existing flows.

**File**: `RunReadyTests/WeekMotionTests.swift` (new)
**Intent**: `@Suite struct WeekMotionTests {}`: newly completed days between two loads, and row identity stays the day.
**Contract**: Reuses the Week fakes.

#### Automated Verification

- The new files join the project with `xcodegen generate`.
- The Week tests pass with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/WeekMotionTests -only-testing:RunReadyTests/WeekViewModelTests -only-testing:RunReadyTests/EditWeekViewModelTests -only-testing:RunReadyTests/WeekCompletionTests test`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- The Swift package tests still pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- No line this change adds to a production file holds a spring, ease, sleep or timer outside `DesignMotion.swift` with `sh -c '! { git diff --unified=0 57c23d1c73a95923fe05f8de1b788ce159b360ef -- RunReady ":(exclude)RunReady/Design/DesignMotion.swift" ":(exclude)*PreviewSupport.swift" ":(exclude)*PreviewScenario.swift"; git ls-files -o --exclude-standard RunReady | grep -vE "DesignMotion.swift|PreviewSupport.swift|PreviewScenario.swift" | xargs -I{} sed "s/^/+/" {}; } | grep -E "^\+[^+].*(\.spring\(|\.easeIn|\.easeOut|\.linear\(|\.interpolatingSpring|Task\.sleep|DispatchQueue|Timer\.scheduledTimer|\.bouncy|\.snappy|\.smooth)"'`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.
- The Maestro regression flows pass with `maestro test .maestro/flows`, after the app is built by the full app test command and installed with `xcrun simctl install booted .build/DerivedData/Build/Products/Debug-iphonesimulator/RunReady.app`. No flow lost a check and none got a longer timeout: `sh -c '! git diff --unified=0 57c23d1c73a95923fe05f8de1b788ce159b360ef -- .maestro/flows | grep -E "^-[^-]"'`.
- The recording is made with `sh -c 'mkdir -p .build/qa/run-21 && xcrun simctl io booted recordVideo --force .build/qa/run-21/motion-demo.mp4 & pid=$!; sleep 2; maestro test .maestro/capture/motion-states.yaml; status=$?; kill -INT $pid; wait $pid; test $status -eq 0 && test -s .build/qa/run-21/motion-demo.mp4'`.

#### Manual Verification

Screens are reached with `-demoMode -fixture <name>`; the on-device checks are collected here as the one list for the owner.

- AC-1: confirm the owner approval: The prototype was copied in P1 to `context/design/motion/motion-batch-1.html`, and the motion README cites the owner's message of 2026-12-17 "Go with A - cheerful and energetic are good directions" as recorded in the ticket.
- AC-2: watch the recording: `.build/qa/run-21/motion-demo.mp4` shows Today, rating, Welcome, setup, Week and Edit week in the approved style.
- AC-3: watch the three entrances: Go run, Go easy and Rest up each have their recognisable entrance (`-demoMode -fixture keep`, `reduce`, `rest`).
- AC-4: turn Reduce Motion on: In Settings, Accessibility, Motion, Reduce Motion: no element slides, bounces or scales on any screen of the recording flow, and every state is clear.
- AC-6: on a physical iPhone: Run the Demo flow on your iPhone and confirm no visible stutter in the entrances, the rating travel and the plan reveal.
- AC-7: calm states: Missing data, failed, Health access guidance and no plan (`-fixture missingSleep`, `retry`, `healthGuidance`) only fade in, with no bounce or celebration.
- AC-9: look for gaps: In the recording and on the device, loading to decision, rating to rated, Welcome to setup and between setup steps show no blank frame, no jump and no restarting animation.

## Testing Strategy

Pure motion rules (Reduce Motion resolution, rating energy, first-frame limits, haptic kind, entrance identity, onboarding travel, newly completed days) are unit tested with Swift Testing through the app test target. Views stay free of logic. Maestro keeps its flows unchanged (AC-8) and one new capture flow plus a simulator recording gives the manual evidence. Smoothness on a device (AC-6) is the owner's check.

## References

- Frozen requirements: `context/changes/run-21-add-cheerful-animations-to-the-iphone-app/handoff/requirements.md`
- Approved prototype: `/Users/polszacki/Developer/CodingPole/runready-design-handoff/mockups/motion-batch-1.html` (`MOTION`, `playToday`, `chooseDone`, variants `go.A`, `easy.A`, `rest.A`, `done.A`)
- `context/design/README.md`, `context/product/nfr.md`
- Format example: `context/changes/run-18-apply-the-approved-design-to-welcome-health-access-an/plan.md`

## Progress

### Phase 1: Motion foundation and buttons

#### Automated

- [x] 1.1 Add the new files to the Xcode project — bb82eff
- [x] 1.2 Pass the motion tests — bb82eff
- [x] 1.3 Pass the whole app test target — bb82eff
- [x] 1.4 Find no literal timing outside DesignMotion — bb82eff
- [x] 1.5 Pass lint and format — bb82eff
- [x] 1.6 Show the timing guard can fail — bb82eff
- [x] 1.7 Keep the approved prototype in the repository — bb82eff

### Phase 2: Today entrances, loading and continuity

#### Automated

- [x] 2.1 Add the new files to the Xcode project — 90536d8
- [x] 2.2 Pass the Today entrance and motion tests — 90536d8
- [x] 2.3 Pass the Today view model tests — 90536d8
- [x] 2.4 Pass the whole app test target — 90536d8
- [x] 2.5 Find no literal timing in views — 90536d8
- [x] 2.6 Pass lint and format — 90536d8
- [x] 2.7 Pass the Maestro regression flows — 90536d8
- [x] 2.8 Find no entrance code that blocks input — 90536d8
- [x] 2.9 Pass the tap-during-entrance flow — 90536d8
- [x] 2.10 Show the input-blocking guard can fail — 90536d8

### Phase 3: Finished run and rating

#### Automated

- [x] 3.1 Pass the rating motion and rating tests — b61744a
- [x] 3.2 Pass the whole app test target — b61744a
- [x] 3.3 Find no literal timing in views — b61744a
- [x] 3.4 Pass lint and format — b61744a
- [x] 3.5 Pass the Maestro regression flows — b61744a
- [x] 3.6 Find no entrance code that blocks input — b61744a
- [x] 3.7 Pass the tap-during-hop flow — b61744a
- [x] 3.8 Show the input-blocking guard ignores re-indented and existing lines — b61744a

### Phase 4: Welcome and setup

#### Automated

- [x] 4.1 Add the new files to the Xcode project — fd8b390
- [x] 4.2 Pass the onboarding motion and onboarding tests — fd8b390
- [x] 4.3 Pass the whole app test target — fd8b390
- [x] 4.4 Find no literal timing in views — fd8b390
- [x] 4.5 Pass lint and format — fd8b390
- [x] 4.6 Pass the Maestro regression flows — fd8b390

### Phase 5: Week, Edit week, motion documentation and evidence

#### Automated

- [x] 5.1 Add the new files to the Xcode project
- [x] 5.2 Pass the Week motion and Week tests
- [x] 5.3 Pass the whole app test target
- [x] 5.4 Pass the Swift package tests
- [x] 5.5 Find no literal timing outside DesignMotion
- [x] 5.6 Pass lint and format
- [x] 5.7 Pass the Maestro regression flows
- [ ] 5.8 Record the synthetic Demo Mode run

#### Manual

- [ ] 5.9 AC-1: confirm the owner approval
- [ ] 5.10 AC-2: watch the recording
- [ ] 5.11 AC-3: watch the three entrances
- [ ] 5.12 AC-4: turn Reduce Motion on
- [ ] 5.13 AC-6: on a physical iPhone
- [ ] 5.14 AC-7: calm states
- [ ] 5.15 AC-9: look for gaps
