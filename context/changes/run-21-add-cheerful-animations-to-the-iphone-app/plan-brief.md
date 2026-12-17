# Plan brief: add cheerful animations to the iPhone app

> Full plan: `plan.md` (plan_revision 4, ticket linear:RUN-21, base `57c23d1`)

## What & Why

The app has no motion. The owner approved the A variants of a working prototype on 2026-12-17 (Launch, Roll in, Settle, Hop into place). This change brings that style to Today, the rating flow, Welcome and setup, Week and Edit week, with a calm Reduce Motion version. Complexity: MEDIUM-HIGH. The code is SwiftUI only, but continuity (no blank frame, no jump, no restarting animation across states) forces structural changes to Today's container and the app's phase switch.

## Starting Point

- No `withAnimation` or `.animation` anywhere. Buttons change instantly.
- Today swaps two content views and each owns its own backdrop and theme, so every state change tears the background down.
- `load()` sets loading on every reload.
- `RunReadyApp` switches phases with no transition; Onboarding swaps questions and preview in one `Group`.
- The design docs have no motion section.

## Desired End State

Every area moves in the approved style, one state flowing into the next. Final frames equal today's approved layout. Reduce Motion gives short fades only. Existing app tests and Maestro flows pass with no removed check and no longer timeout. The style and the prototype live in `context/design/motion/`.

## Key Decisions Made

| Decision | Choice | Source |
| --- | --- | --- |
| Main constraint | Continuity: shared elements travel, interrupted animations keep velocity | Owner |
| Today structure | One persistent shape host and theme above the state switch; outgoing and incoming overlap | Owner |
| Timing | All numbers in `RunReady/Design/DesignMotion.swift`, `.spring(duration:bounce:)` only, no sleep, timer or `DispatchQueue` (one exception: the loading ring's endless turn) | Owner |
| Reduce Motion | Resolved in `DesignMotion`: short opacity fade, no offset, scale or path change; loading is still | Owner |
| Wave and arrow | Animatable wave interpolating control points; arrow tail extended to -200 | Owner |
| First frame | Headline and card title opacity at least 0.6; taps work at once; card travel at most 13 pt | Owner |
| Entrance | Plays when a decision first appears or changes, via `TodayViewModel.entranceID`, which keeps its identity through a reload; `displayState` keeps the previous content while reloading so the ring shows only on the first load. Unit tested (F2) | Owner |
| Timing guard | Checks only lines this change adds, excluding `DesignMotion.swift` and preview support files; P1 shows it can fail (F1) | Code |
| AC-5 evidence | Constants plus Maestro flows that tap during the entrance and the hop with no wait, and a guard against input-blocking entrance code (F3) | Review r1 |
| Displayed snapshot | `theme`, `backdrop`, rating, `showsEditWeek` and `usesQuietStyle` follow `displayState` during a reload; the rating is replaced only when the reload ends; tested (F5) | Review r2 |
| Capture flow | Starts with `clearState: true` and covers Welcome, every setup step and the plan reveal, ending on Today (F6) | Review r2 |
| AC-5 tap flow and guard | Flow taps the Demo badge `today.demoBadge` to open the menu, then `today.demoFinishRun`; the guard uses `git diff -w` and allows the existing `.disabled(viewModel.isSaving)` line; its failing example fails (F8) | Review r2 |
| Prototype copy | Copied into `context/design/motion/` in P1, before use; AC-1 cites the owner's 2026-12-17 message (F4) | Review r1 |
| Run done | One travelling element, row into chip, title grows to headline | Owner |
| Haptics | `.sensoryFeedback`: light on main buttons, selection on chips and ratings, success only for Flying and Good | Owner |
| Documentation | New `context/design/motion/` and one row in `context/design/README.md` | Owner |
| Tests | All phases `implement`: `targeted_test` covers only the package, which this change does not touch; unit tests run through the app test command | Code |

No ledger question was asked.

## Scope

Allowed: `RunReady/Design/**`, the Today, Welcome, HealthAccess, Onboarding and Week feature folders, `RunReadyApp.swift`, `A11yID.swift`, `RunReadyTests/**`, `.maestro/**`, `context/design/motion/**`, `context/design/README.md`. Prohibited: the whole package (Domain, Data, DemoData), the Watch, Navigation, Launch, `project.yml`, the generated design system and screens.

Not in scope: copy, colours or layout changes, sound, mascots, Watch, new dependencies.

## Phases at a Glance

| Step | Skill | What it delivers |
| --- | --- | --- |
| P1 | implement | `DesignMotion.swift`, haptics, button press and spring back, motion unit tests, the prototype copy in `context/design/motion/` |
| P2 | implement | Persistent Today scene, three entrances, loading ring, entrance identity and tests |
| P3 | implement | Finished-run moment and Hop into place rating travel, saved score and tests |
| P4 | implement | Welcome entrance, continuous setup with a shared progress bar, plan reveal |
| P5 | implement | Week and Edit week motion, motion docs completed, capture flow and Demo Mode recording |

## Open Risks & Assumptions

- Revision 3 resolves review r2 F5 to F8 (F7: P1 Intent now says P1). Revision 2 resolved F1 to F4. A reload keeps the raw loading state and its tests; the views read `displayState`, so only the first load shows the ring.
- The turning ring must not break Maestro. The flows only `assertVisible` by identifier and are re-run in P2 unchanged; the loading capture flow may stop waiting for animation to end.
- Success haptic for Flying and Good only is an assumption.
- AC-6 and the on-device parts of the manual ACs are for the owner on a physical iPhone; all manual checks are one list in P5.
- Allowing `context/design/motion/**` and one row in `context/design/README.md` is new: RUN-18 listed `context/design/**` as prohibited. Plan review should confirm it.

## Success Criteria (Summary)

- Automated: motion rules and entrance identity (AC-5), the whole app test target and Maestro flows (AC-8), the no-literal-timing guard, lint and format.
- Manual: AC-1 to AC-4, AC-6, AC-7 and AC-9 from the recording and the owner's iPhone.
