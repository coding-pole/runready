# Onboarding creates a saved weekly plan

## Outcome

A new runner answers the onboarding questions, reviews a one-week plan, and saves a validated profile and plan. The saved plan supplies Today with its scheduled workout after the app is reopened.

## Scope

* Add the iPhone onboarding flow for goal, workouts per week, and available weekdays, using the existing `OnboardingProfile` Domain value.
* Validate that at least one weekday is selected and the weekly run count is between 1 and the number of selected weekdays. Keep invalid answers in setup with a correction message.
* Sketch the current local-calendar week from today onward deterministically: choose the earliest eligible day, then spread remaining runs as evenly as possible across eligible days, breaking ties earlier.
* Use the plan’s session templates: general fitness uses 30 minutes easy. Returning uses 20 minutes easy. Race training uses 30 minutes easy and, with at least two sessions, a 40-minute long final session.
* Show the one-week preview before save, allow the runner to return and correct answers, then persist profile and plan locally and route to Today.
* Connect Today’s scheduled workout to the saved plan. A day without a planned session displays the next planned session and a link to Week without generating a recommendation for that day.
* Cover onboarding and plan state with deterministic tests and accessible identifiers for interactive and asserted UI elements.
* Route both Demo and live setup through the interview. Keep their stores separate. Use the saved session instead of the development placeholder when live reads are available.

## Exclusions

* No weekly availability interview or mid-week schedule editing. That is RUN-11.
* No HealthKit reads, workout detection, ratings, Watch app flow, Strava, or network service.
* No multi-week progression, race calendar, or physiological claims about session templates.

## Acceptance Criteria

* **AC-1** A runner can choose a supported goal, select weekdays, and choose a weekly run count, then reach a preview showing exactly that many sessions on eligible days *(verify: test)*
* **AC-2** Selecting no weekdays or selecting more runs than available weekdays keeps the runner in setup and shows a correction message *(verify: test)*
* **AC-3** With Monday, Wednesday and Friday available from Monday and two runs requested, the sketch schedules Monday and Friday. *(verify: test)*
* **AC-4** General fitness sessions are 30 minutes easy, returning sessions are 20 minutes easy, and race training uses a 30-minute easy session plus a 40-minute long final session when the plan has at least two sessions *(verify: test)*
* **AC-5** Confirming the preview persists the profile and plan locally. After relaunch Today displays the saved plan’s session for a scheduled day *(verify: test)*
* **AC-6** On an unscheduled day Today links to Week and omits the decision, showing the next session if one exists. *(verify: test)*
* **AC-7** Returning from the preview to change an answer updates the preview, and saving persists the corrected plan *(verify: test)*
* **AC-8** Saving a demo profile does not change the live profile on relaunch. *(verify: test)*
* **AC-9** A failed local save keeps the corrected answers visible for retry. *(verify: test)*

## Technical Notes

FR-001, FR-003, E-3. Reuse RUN-5. Use AppClock and LocalDay, SwiftData repositories in Data and a ViewModel per view. RUN-9 can be implemented independently behind the same recommendation input boundary. If the current week has fewer slots left than requested, show the shortfall without scheduling past runs.

## Open Questions

None.

```cp-meta
epic: E-3
dependencies: ["RUN-5","RUN-8"]
doc_refs: ["nfr.md#requirements","releases/mvp.md#e-3"]
design_refs: ["context/design/README.md","context/design/design-system/tokens.json","context/design/screens/SCREENS.md"]
light_candidate: false
```
