# Add cheerful animations to the iPhone app

## Outcome

The app feels lively and friendly instead of raw. Movement gives the daily answer energy, rewards a finished run and connects the screens, without slowing the runner down.

## Scope

* Define a small motion style for the approved design: timing, springs, and how each decision moves. The style is bold and bouncy with a grown-up feel: each screen bounces once, then stays still.
* Use the approved prototype directions: Launch for Go run (the arrow shoots in and shoves the headline), Roll in for Go easy (the wave swells and the words ride it), Settle for Rest up (the circle sinks into place without a bounce) and Hop into place for a rated run (the chosen rating travels into the card).
* Continuity: one state flows into the next. Shared elements travel between states, and an interrupted animation continues from where it is.
* Today: the headline, background shape and card arrive with a personality per decision. Go run is energetic, Go easy is relaxed and Rest up is calm.
* Finished run and rating: a cheerful moment when a run is detected, clear feedback on the chosen rating, and a smooth change to the rated state.
* Welcome and setup: a lively first screen, smooth steps between questions and a satisfying plan reveal.
* Week and Edit week: days and runs move to their new place when the plan changes, and a completed run gets its check mark with a small flourish.
* Buttons and chips: the chunky buttons press down and spring back, with light haptic feedback on key actions.
* Loading: a friendly moving state in place of a still screen.
* A calm version of every animation when Reduce Motion is on.

## Exclusions

* Mascots, cartoon illustrations and sports clichés.
* Sound.
* Changes to recommendations, copy, colours or layout beyond what movement needs.
* Celebrating missing data, or presenting it as good or poor recovery.
* Apple Watch animations.
* Third-party animation libraries.

## Acceptance Criteria

* **AC-1** The owner approved the motion style from a working prototype *(verify: manual)*
* **AC-2** Today, rating, Welcome, setup, Week and Edit week all use the approved motion style *(verify: manual)*
* **AC-3** Each of the three decisions has its own recognisable entrance *(verify: manual)*
* **AC-4** With Reduce Motion on, no element slides, bounces or scales, and every state is still clear *(verify: manual)*
* **AC-5** Today's action can be read and buttons can be tapped without waiting for an animation to end *(verify: test)*
* **AC-6** Animations run without visible stutter on a physical iPhone *(verify: manual)*
* **AC-7** Missing-data and error states use calm movement only *(verify: manual)*
* **AC-8** Existing app tests and Maestro flows pass without longer timeouts or removed checks *(verify: test)*
* **AC-9** Changes between loading, recommendation, rating and rated states, and between setup steps, flow without a blank frame, a jump or an animation that restarts *(verify: manual)*

## Technical Notes

The owner approved the A variants of the working prototype on 2026-12-17. Its timings and springs are the starting values. The app has no animation code today. The RUN-17 design left motion and haptics out, so the approved style must be added to `context/design/`. Use native SwiftUI animation and keep timings in one shared place next to the design tokens. Check light, dark and the largest text size. Synthetic data only.

## Open Questions

None.

```cp-meta
epic: null
dependencies: []
doc_refs: ["nfr.md#requirements"]
design_refs: []
light_candidate: false
```
