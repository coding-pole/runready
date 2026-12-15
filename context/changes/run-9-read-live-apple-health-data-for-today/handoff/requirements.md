# Read live Apple Health data for Today

## Outcome

With Health access granted, Today uses the runner's own HRV, resting heart rate, sleep and running workout history to compute the daily recommendation against their baseline. When access is denied, reads fail, or history is incomplete, Today explains the missing data and never presents missing inputs as poor recovery.

## Scope

* Configure the iPhone target's HealthKit capability and accurate read usage description through `project.yml`.
* Add a user-initiated Health access path that explains the four read types before requesting authorization. Do not request write access.
* Implement the live HealthKit read adapter behind the Domain repository protocols introduced here and compose it with the existing on-device recommendation decider.
* Assemble recommendation inputs for today from HealthKit records using the runner's local calendar: current-day HRV, resting heart rate and sleep, plus available history for personal baselines and running load, following existing Domain completeness rules.
* Support refresh/retry and distinguish read failure from unavailable or missing data without inferring permission denial from an empty read in Today state.
* Clearly label the temporary test-session recommendation in the UI until the saved weekly plan is delivered. Do not fabricate or ship a sample workout as live data.
* Import the previous 28 local days and today. Expose completed runs by Health workout ID and sum unique running minutes per day. Refresh on foreground and local day rollover.

## Exclusions

* No onboarding or persistence of a user profile or weekly training plan.
* No persistent prompt tracking, background delivery or rating UI. These are later tickets.
* No Watch app reads, WatchConnectivity, Strava or other external data sources.
* No change to the accepted data completeness thresholds or recommendation rules.

## Acceptance Criteria

* **AC-1** Before the system authorization prompt appears, the access screen identifies HRV, resting heart rate, sleep and workouts as read-only data used for the recommendation *(verify: test)*
* **AC-2** Given authorized HealthKit samples for today and sufficient baseline history, refreshing Today assembles inputs from those samples and shows the resulting category, suggestion and a rationale citing a computed factor *(verify: test)*
* **AC-3** When readings are unavailable, Today offers Health access guidance without asserting that the runner denied permission. *(verify: test)*
* **AC-4** Given a HealthKit read failure, Today shows a read-failure message and retry action. A subsequent successful read replaces the failure state with the resulting recommendation or completeness state *(verify: test)*
* **AC-5** Given missing current-day recovery data or insufficient baseline history, Today shows the specific completeness message and no readiness category or suggestion *(verify: test)*
* **AC-6** Given an empty HealthKit history, Today shows an empty/incomplete-data state and never displays a sample workout or sample recovery values as live data *(verify: test)*
* **AC-7** Given sleep samples spanning midnight and overlapping asleep intervals, assembled sleep is attributed to the wake local day, overlapping asleep time is counted once, and awake intervals are excluded *(verify: test)*
* **AC-8** The HealthKit adapter requests read access only for the four supported data classes and performs no HealthKit write *(verify: test)*
* **AC-9** Two copies of the same 30-minute run contribute 30 minutes of load to its local day. *(verify: test)*
* **AC-10** With all three current readings present, moving one signal from 13 to 14 distinct prior days in the 28-day window clears its baseline warning. *(verify: test)*
* **AC-11** After local midnight, reopening Today replaces yesterday’s result with the new day’s inputs. *(verify: test)*
* **AC-12** On a signed iPhone, a morning check with sufficient real history produces a cited decision. This verifies device permissions and sync timing unavailable to fixture tests. *(verify: manual)*

## Technical Notes

HealthKit and authorization handling live in Data behind Domain protocols. Tests use synthetic samples and never access real HealthKit. Use `AppClock` and `LocalDay` for local-day boundaries. Keep health values private in logs and local to the device per NFR-1. Missing inputs must follow NFR-2. FR-005, FR-008. Gate the temporary test session behind a development-only configuration. Wire the live decider through Data and exercise the fallback without calling a real model in tests.

## Open Questions

None.

```cp-meta
epic: E-2
dependencies: ["RUN-8"]
doc_refs: ["nfr.md#requirements","releases/mvp.md#e-2"]
design_refs: []
light_candidate: false
```
