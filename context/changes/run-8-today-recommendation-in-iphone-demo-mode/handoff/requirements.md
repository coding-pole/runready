# Today recommendation in iPhone Demo Mode

## Outcome

A runner can open the iPhone app in Demo Mode and see a Today recommendation produced by the existing decision core from synthetic recovery history. The screen makes the recommendation, its rationale and any missing-data state visible without using HealthKit.

## Scope

* Replace the placeholder iPhone title screen with a Today screen backed by an observable `TodayViewModel`.
* Wire the existing daily recommendation use case at the app composition edge using `swift-dependencies`. Inject a fixed clock, synthetic histories and a fake recommendation decider for Demo Mode.
* Provide deterministic fixtures for Keep, Reduce, Rest, missing sleep, loading and retry states. Demo Mode must remain isolated from live HealthKit access.
* Map recommendation state to the category, planned workout, suggestion, rationale and supporting factors. Show a data-completeness message when inputs are insufficient.
* Provide a Demo entry path from the new Welcome screen and retain accessibility identifiers on interactive or asserted elements.
* Show the original workout beside the action. Reduce changes it to an easy run at two thirds of the planned minutes rounded down. Rest leaves the plan intact. Label Demo and show an experimental guidance disclaimer.

## Exclusions

* No live HealthKit reads, permissions or HealthKit configuration. Those belong to RUN-9.
* No onboarding interview, persisted profile or weekly plan generation. Those belong to the E-3 plan tickets.
* No workout detection, post-workout rating, Watch UI or Watch synchronization.
* No changes to the Domain recommendation policy or product requirements.

## Acceptance Criteria

* **AC-1** Launching with Demo Mode and the Keep fixture shows Today with a readiness category, planned workout, Keep suggestion, rationale naming a computed factor and the supporting factors *(verify: test)*
* **AC-2** For a 30-minute session with a Reduce decision, Today shows a 20-minute easy alternative beside the original. *(verify: test)*
* **AC-3** The missing-sleep fixture shows a data-completeness message and no readiness category or suggestion *(verify: test)*
* **AC-4** While input loading is suspended, Today shows progress without a stale decision. *(verify: test)*
* **AC-5** Starting the app in Demo Mode makes no HealthKit authorization or query request *(verify: test)*
* **AC-6** After a simulated load failure, tapping Retry renders the recovered fixture. *(verify: test)*
* **AC-7** The Rest fixture suggests skipping the run while preserving the original session. *(verify: test)*
* **AC-8** A failed, unavailable or uncited model answer produces the rules suggestion with its template rationale. *(verify: test)*
* **AC-9** Tapping Try Demo on Welcome enters visibly labeled Demo Mode without a live profile. *(verify: test)*

## Technical Notes

Use the existing `ComputeDailyRecommendation` and `DecisionPolicy`. Do not duplicate readiness or fallback rules in the ViewModel. Keep synthetic fixture data deterministic and separate from any live store. Domain remains Foundation-only. FR-008, FR-009, FR-014, NFR-2. Use Maestro for the visible demo journey and Swift Testing with fake dependencies for the decision states.

## Open Questions

None.

```cp-meta
epic: E-1
dependencies: []
doc_refs: ["nfr.md#requirements","releases/mvp.md#e-1"]
design_refs: []
light_candidate: false
```
