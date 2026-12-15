# iPhone post-run feedback and rating attribution

## Outcome

After a new completed run is detected, the runner can rate how it felt once on iPhone. The saved rating is available to the next recommendation as a named factor, and the runner is not prompted again for that workout.

## Scope

* Detect completed Apple Health runs when the app launches or returns to the foreground, and recover missed background delivery through the same ingestion path.
* Persist pending and rated workout IDs and ratings locally. Deduplicate imports by Health workout ID.
* Backfill workout history needed for training load without creating rating prompts for historical runs.
* Show a pending Today card with five labeled choices from 1 (very bad) to 5 (very good). Allow dismissal without losing the pending prompt.
* Attribute a rating to the workout's local completion day and pass it to the recommendation evaluator according to the accepted recent-rating rule.
* Use HealthKit background delivery and reconcile on foreground. Only runs completed after initial sync and dated today or yesterday are eligible. Reflect completed sessions in Week and suppress the pre-run action on Today. Provide a synthetic completion and date advance for the demo.

## Exclusions

* Rating on Apple Watch or cross-device rating synchronization (FR-011. Later release).
* Proactive notifications for pending ratings.
* Ratings for workouts imported before this feature's new-workout detection window.

## Acceptance Criteria

* **AC-1** Importing the same newly completed workout twice creates one pending rating card keyed to its Health workout ID *(verify: test)*
* **AC-2** A backfilled historical workout contributes to load and creates no pending rating card *(verify: test)*
* **AC-3** Selecting any of the five labeled choices saves that score with the workout ID and local completion day *(verify: test)*
* **AC-4** Dismissing a pending card leaves it available on the next Today visit *(verify: test)*
* **AC-5** After a rating is saved, relaunching the app does not show that workout's pending card *(verify: test)*
* **AC-6** A failed rating save leaves the workout pending and available to rate again *(verify: test)*
* **AC-7** A completed run detected on launch or foreground is ingested even if its background delivery event was missed *(verify: test)*
* **AC-8** Given neutral recovery and a scheduled next-day run, the paired fixture with a 2/5 rating changes the rules recommendation from Keep to Reduce. Removing the rating restores Keep *(verify: test)*
* **AC-9** Of two ratings on the latest eligible day, the lower one is reflected in the visible wellbeing factor even if the model keeps the same action. *(verify: test)*
* **AC-10** A rating from two local days ago contributes no wellbeing factor. *(verify: test)*
* **AC-11** A completed scheduled run replaces the pre-run action on Today with a completed state. *(verify: test)*
* **AC-12** A background completion followed by a foreground refresh leaves exactly one pending card for that workout. *(verify: test)*

## Technical Notes

Dependencies: RUN-9 and RUN-10. Release capability references: FR-010 and FR-012. E-4. Use the existing Health workout ID for deduplication. Use the fixed AppClock and synthetic fixtures for day rollover and attribution tests. Keep all rating state device-local. Design reference: `context/design/README.md`, frames S-16, S-17, S-27 and S-36 to S-39.

## Open Questions

None.

```cp-meta
epic: E-4
dependencies: ["RUN-10","RUN-9"]
doc_refs: ["nfr.md#requirements","releases/mvp.md#e-4"]
design_refs: ["context/design/README.md","context/design/screens/SCREENS.md"]
light_candidate: false
```
