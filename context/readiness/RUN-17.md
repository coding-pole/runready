# High-fidelity design for the iPhone screens

## Outcome

The iPhone app has an approved high-fidelity visual design: screens, states, light and dark appearance and shared design tokens. Later UI tickets can cite it as their design reference instead of each inventing the look.

## Scope

* High-fidelity frames in a design tool (Figma or equivalent) for the screens that exist today: Welcome (with the Demo Mode entry), Health access and Today, with every Today state: loading, incomplete data, ready with Keep, Reduce and Rest, failed, check Health access and no plan.
* High-fidelity frames for the planned iPhone screens: the onboarding questions, the weekly plan and availability edit, the pending post-run rating card with five labeled choices, and the completed-run state on Today.
* Health access states (RUN-9): the four read types before the system prompt, request in progress with the button disabled, request failed, and Apple Health unavailable on the device.
* Remaining Today states (RUN-9, RUN-10, RUN-11): not enough baseline history, no run planned with and without a next session, and the link to edit the week.
* Remaining onboarding states (RUN-10): correction messages, the plan preview, the preview when fewer days are left than runs requested, and a failed save.
* Remaining week states (RUN-11): correction messages while editing, a run that doesn't fit, a paused week, and the new-week availability check-in with skip.
* Remaining post-run states (RUN-12): yesterday's unrated run beside today's decision, a completed run without a rating, a failed rating save, and a recommendation that shows the wellbeing factor.
* Design tokens for color, type, spacing and corner radius, defined for light and dark appearance.
* A screen index that lists each frame, the states it covers and the ticket it informs, so those tickets can cite it as a design reference.
* Exports of the approved frames, filled with synthetic data only.

## Exclusions

* Any SwiftUI implementation or restyling of existing views (separate tickets that cite this design).
* Apple Watch screens and Watch rating (the Watch release follows the iPhone release).
* Strava and Garmin connection screens (deferred release).
* App icon, App Store or TestFlight marketing assets, and the demo recording.
* Motion, haptics and sound design.
* The development-only test-session label (RUN-16 keeps it out of the release build).

## Acceptance Criteria

* **AC-1** Frames exist for Welcome and for each Today state (loading, incomplete data, ready with Keep, Reduce and Rest, failed), each in light and dark appearance *(verify: manual)*
* **AC-2** Frames exist for the onboarding questions, the weekly plan with an availability edit, the pending rating card with its five labeled choices, and the completed-run state on Today *(verify: manual)*
* **AC-3** The design tokens list color, type, spacing and corner radius values with a light and a dark value for every color *(verify: manual)*
* **AC-4** Every text and background color pair used in the frames has a contrast ratio of at least 4.5:1 in both appearances, with the measured ratios recorded *(verify: manual)*
* **AC-5** The Today frames show the readiness category and the Keep, Reduce or Rest suggestion with a text label or icon, never by color alone *(verify: manual)*
* **AC-6** The Today ready frame at the largest accessibility text size shows the full recommendation and rationale without truncation *(verify: manual)*
* **AC-7** The incomplete-data frame shows a data-completeness message and no recovery category, so missing data is not presented as poor recovery *(verify: manual)*
* **AC-8** Every frame and export contains synthetic values only, with no real health data or personal details *(verify: manual)*
* **AC-9** The screen index lists every frame with the ticket it informs, and the user has approved the frames before any ticket cites them *(verify: manual)*
* **AC-10** Health access frames show the four read types before the system prompt, the request in progress with its button disabled, the failed request with a retry, and Apple Health unavailable on the device *(verify: manual)*
* **AC-11** Today frames exist for not enough baseline history, check Health access, no plan, and no run planned with and without a next session, and none of them shows a readiness category or a suggestion *(verify: manual)*
* **AC-12** Onboarding frames exist for the correction with no day selected, the correction with more runs than days, the plan preview, the preview with a shortfall, and a failed save that keeps the answers visible *(verify: manual)*
* **AC-13** Week frames exist for the edit correction with no day selected, the edit correction with more runs than days, one unscheduled run, a paused week, and the new-week check-in with a skip action *(verify: manual)*
* **AC-14** A Today frame shows the link to edit the week *(verify: manual)*
* **AC-15** Post-run frames exist for yesterday's pending rating card beside today's decision, a completed run without a rating, a failed rating save with the five choices still available, and a recommendation with the wellbeing factor *(verify: manual)*
* **AC-16** The rating card frame at the largest accessibility text size shows all five labels without truncation *(verify: manual)*
* **AC-17** Every frame exists in light and dark appearance *(verify: manual)*

## Technical Notes

The Figma connector is not authorized in this setup, so the design tool is the user's choice. Whichever is used, the committed exports and the screen index are the reference the tickets cite; the tool link goes in each citing ticket's design references. Existing screens to match or improve: Welcome and Today in `RunReady/Features/`. Relevant tickets that would cite the design: RUN-5, RUN-10, RUN-11 and RUN-12. NFR-1 and NFR-2 apply to the content of the frames. Light and dark appearance both matter because the app is SwiftUI with system colors by default. All acceptance criteria are verified manually because a person must judge a design; nothing here is checked by an automated test or a browser.

## Open Questions

None.

```cp-meta
epic: null
dependencies: []
doc_refs: ["nfr.md#requirements"]
design_refs: []
light_candidate: false
```
