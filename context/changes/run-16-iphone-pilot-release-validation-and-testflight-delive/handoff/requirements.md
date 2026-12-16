# iPhone pilot release validation and TestFlight delivery

## Outcome

A signed iPhone pilot build demonstrates the end-to-end iPhone journey on a clean install and a returning install, with synthetic and live-data paths verified and release evidence that contains no real health data or credentials.

## Scope

* Remove the iPhone pilot's dependency on embedding a placeholder Watch companion while keeping the Watch target buildable.
* Prepare and install a signed TestFlight build that needs no account setup or sample workout for the live path.
* Verify the synthetic journey from setup through Today, run completion, rating, next-day recommendation and availability change, plus an incomplete-data branch.
* Verify the live journey on a physical iPhone: Health permission, historical reads, completed workout, one saved rating and next-morning factors. Repeat with access missing and restored.
* Complete release checks for decision correctness, persistence and recovery, accessibility, device-local operation, signed installation, and repository/evidence privacy.
* Record a synthetic walkthrough and concise pass/fail evidence for the release checklist.

## Exclusions

* Watch rating or Watch companion delivery (FR-011 and FR-013), Strava or Garmin connections, and any change to the accepted release scope.
* Public App Store release, marketing materials, analytics, or production support operations.
* Real health data in recordings, screenshots, logs or repository evidence.

## Acceptance Criteria

* **AC-1** A clean iPhone install launches the signed TestFlight build without requiring an account or a sample live workout *(verify: manual)*
* **AC-2** The iPhone pilot configuration does not embed the placeholder Watch companion, and the Watch target still builds *(verify: test)*
* **AC-3** The synthetic Maestro journey completes setup, Today, completed run, rating, next-day recommendation, week change and incomplete-data branch *(verify: test)*
* **AC-4** Package tests, iOS tests, strict lint and format checks pass using the repository profile's verified commands *(verify: test)*
* **AC-5** On a physical iPhone with Health access, historical reads and a completed run produce one saved rating whose factor appears in the next morning's recommendation *(verify: manual)*
* **AC-6** With Health access missing, Today explains the missing inputs without showing a stale assessment. Granting access and refreshing displays the newly available result *(verify: manual)*
* **AC-7** With network access disabled after installation, the live recommendation and rating flow complete on device *(verify: manual)*
* **AC-8** On a returning install, the profile and plan remain available after relaunch *(verify: manual)*
* **AC-9** Release evidence contains only synthetic data and pass/fail notes, and the tracked-file scan finds no credentials or real health data *(verify: test)*
* **AC-10** Three target runners independently identify the Today action and its reason within 15 seconds, then rate a run and change an available day without coaching *(verify: manual)*
* **AC-11** If any runner confuses missing data with poor recovery, corrected copy is retested with that runner and the distinction is understood *(verify: manual)*
* **AC-12** The recorded synthetic walkthrough shows the complete journey and incomplete-data branch *(verify: manual)*
* **AC-13** On a physical iPhone, VoiceOver announces the action, rationale and all five rating labels in the intended order. *(verify: manual)*
* **AC-14** At the largest accessibility text size on iPhone, the entire recommendation and rating controls remain reachable. *(verify: manual)*
* **AC-15** The release build contains no development-only sample session on its live path. *(verify: test)*

## Technical Notes

E-4, FR-014, NFR-1, NFR-2. Use the repository profile for checks. Device, TestFlight, recording and observed runner sessions require manual verification. Use synthetic data for participant sessions. Keep private device observations to pass/fail notes. Distribution requires signing and an authorized TestFlight account.

## Open Questions

None.

```cp-meta
epic: E-4
dependencies: ["RUN-11","RUN-12"]
doc_refs: ["nfr.md#requirements","releases/mvp.md#e-4"]
design_refs: []
light_candidate: false
```
