# Weekly availability edits adapt the remaining plan

## Outcome

A runner can change availability for the current week or answer the next week’s short check-in. RunReady updates only the uncompleted sessions, preserves completed sessions, and carries the prior schedule forward when the runner skips the check-in.

## Scope

* Add a Week view showing the current week’s planned sessions and completion state, with an availability edit action available on any day.
* Let the runner edit available weekdays and weekly run count, applying the same validation as onboarding.
* Recompute only remaining slots using the established weekly sketch and goal-specific session templates. Preserve completed sessions and past days.
* Show a shortfall when the remaining available slots cannot fit the remaining planned runs.
* At the start of a new week, offer a brief availability check-in. Allow explicit skip and carry the previous schedule forward.
* Persist weekly availability and plan changes locally and refresh Today to reflect the updated schedule.
* Cover scheduling behavior and UI states with deterministic tests and accessible identifiers for interactive and asserted UI elements.
* Offer a separate Pause this week action that preserves the usual profile. Link Edit week from Today.

## Exclusions

* No multi-week progression, race calendar, or proactive notification/prompt.
* No changes to completed workouts, ratings, HealthKit data, recommendation policy, or Watch sync.
* No new goals or session templates beyond those established by onboarding.

## Acceptance Criteria

* **AC-1** Week displays the current week’s planned sessions and exposes an availability edit action *(verify: test)*
* **AC-2** After one of three sessions is completed, editing the week schedules at most two remaining runs without changing completed or past days. *(verify: test)*
* **AC-3** Reopening the app after an edit restores the revised weekly schedule. *(verify: test)*
* **AC-4** Submitting an empty weekday selection or a run count greater than selected weekdays is rejected with a correction message and leaves the saved plan unchanged *(verify: test)*
* **AC-5** At the start of a new week the runner can answer the availability check-in, and the next week’s plan reflects the submitted availability *(verify: test)*
* **AC-6** Skipping the new-week check-in creates the next week’s plan from the prior availability *(verify: test)*
* **AC-7** Saving a week edit updates Today’s displayed session for the affected day *(verify: test)*
* **AC-8** Pausing the current week clears only remaining sessions. The usual availability returns at the next week boundary. *(verify: test)*
* **AC-9** With two runs still requested and only one future eligible day, Week reports one unscheduled run. *(verify: test)*

## Technical Notes

FR-002, FR-004, US-01. Use AppClock and LocalDay for the week boundary. Reuse RUN-10 storage and templates. Take completed days from an injected source so synthetic fixtures work independently of the live adapter. Design reference: `context/design/README.md`, frames S-18, S-19, S-26 and S-31 to S-35.

## Open Questions

None.

```cp-meta
epic: E-3
dependencies: ["RUN-10"]
doc_refs: ["nfr.md#requirements","releases/mvp.md#e-3"]
design_refs: ["context/design/README.md","context/design/screens/SCREENS.md"]
light_candidate: false
```
