# RunReady • iPhone MVP delivery plan

Proposal for the solo build · 14 December 2026 · baseline `main` at `2ee3beb`

**A runner opens Today before a planned run and can say what to do, what changed and why.** After the run, one tap tells RunReady how it felt. The next morning that feedback joins the runner’s own recovery data. When plans change, the runner can move the remaining sessions.

The first release is for runners who already record runs, sleep, resting heart rate and HRV in Apple Health. A Watch can supply those readings without a RunReady Watch app. The first test of value is whether the runner can make a decision at the time they normally leave for a run.

**Scope decision required before changing the release.** Keep the [PRD’s six steps](../product/prd.md#goals) on iPhone, the on-device decision policy, Demo Mode and both [NFRs](../product/nfr.md). Move FR-013, FR-011 and FR-006 to later releases. The [accepted exit criteria](../product/releases/mvp.md#exit-criteria) still require Watch and Strava. Until a revised release and backlog are accepted through the harness, treat this as an iPhone milestone within that release. Leave the [frozen plan](mvp/state.json) intact.

## What the runner sees

| Moment | Screen and action | Observable result |
| --- | --- | --- |
| First launch | Welcome offers Connect Apple Health and Try Demo. Explain the four read types and local processing before requesting access. | Both paths reach the three setup questions. Demo is visibly labeled, uses separate synthetic state and makes zero Health requests. |
| Setup | Pick a goal, available weekdays and number of runs. Show a one-week preview and allow correction before saving. | Require at least one day and 1 to the number of selected days for runs. Relaunch opens Today with the saved week. |
| Before a run | Today shows the original session, one prominent action, a reason naming a computed factor, then the readiness category and supporting factors. | Keep preserves the session. Reduce shows a concrete easier alternative alongside the original. Rest suggests skipping today’s run and leaves the original plan visible. Include a short experimental guidance disclaimer. |
| No session or incomplete history | A free day shows the next planned session and Edit week. On a scheduled day with missing data, show the plan separately from the missing inputs. | No invented workout, category or recommendation. Explain whether today’s reading or baseline is missing. Offer refresh, Health access guidance and the labeled demo. A read failure gets a retry action. |
| After a run | A pending card on Today asks “How did that run feel?” with five labeled choices from 1 (very bad) to 5 (very good). | One tap saves the rating. Dismissal leaves it available. A completed run replaces the pre-run action so the app never suggests repeating it. |
| Returning | Today refreshes on foreground and local date change. Week offers an availability edit and a check-in at the start of the week. | The next decision includes a recent rating among its factors. Skipping the check-in carries the prior schedule forward. Earlier and completed runs stay fixed. |

**Example for the demo.** Tuesday’s plan is a 30-minute easy run. With a normal baseline and one mildly negative sleep factor, the rules fixture shows “Reduce · 20 min easy” and explains that sleep was below the runner’s usual range. The runner records a 2/5 after the run. On Wednesday, with otherwise neutral recovery and a scheduled run, the rules fixture moves from Keep to Reduce. Removing the rating restores Keep. The live model can choose a different option under ADR-1, so show the rating in the factors even when the final action stays the same.

## Build in this order

Use the existing [backlog](mvp/backlog-draft.md) as the starting point. RUN references below come from the local Linear cache. Live lookup returned no matching tickets. Confirm the mapping before changing tracker records. Each row ends with a demonstration a solo developer can run.

| Order and dependency | Deliverable | Done when |
| --- | --- | --- |
| 1 · RUN-8, iPhone part of E-1 · FR-008, FR-009, FR-014 | Replace the title with Today. Wire the existing use case through an observable ViewModel, a fixed clock, synthetic histories and a fake decider. Add the missing Dependencies wiring at the app edge. | Welcome → Demo runs the actual evaluator. Fixtures cover Keep, Reduce, Rest, missing sleep, loading and retry. A failed model or a response with no valid citation uses the rules. |
| 2 · RUN-9 after 1 · E-2 · FR-005, FR-008 | Prove live reads on a signed iPhone immediately. Configure HealthKit through XcodeGen, request read access, assemble local-day inputs and connect the live on-device decider. Use a clearly marked test session until 3 lands. | Check at the runner’s usual morning hour. Existing history is usable on first launch. Empty, partial and late reads recover on refresh. A complete case reaches a cited decision. No live build ships with a sample workout. |
| 3 · RUN-5 and RUN-10 after 1 · E-3 · FR-001, FR-003 | Reuse the validated profile from [open PR #3](https://github.com/coding-pole/runready/pull/3) once integrated. Add setup, local SwiftData storage, a deterministic weekly sketch and Week. Join with 2 for the first usable morning. | Select two runs across three days. Exactly two sessions appear, the spare day has no recommendation, and Today agrees with Week after relaunch. Invalid counts stay in setup with a correction. |
| 4 · RUN-12 after 2 and 3 · E-4 · FR-010, FR-012 | Detect completed runs on launch and foreground. Persist pending and rated workout IDs locally. Use the same ingestion path for background delivery. Backfill history for load without prompting for old runs. | Import the same new run twice, relaunch, rate once and advance the demo clock. Verify the paired next-day example above and that the prompt stays gone. A missed background event is recovered on reopen. |
| 5 · RUN-11 after 3 · E-3 · FR-002, FR-004 | Reuse Week for edits and weekly check-in. Recompute only remaining slots, then refresh Today. | Complete one of three sessions, remove a future day and see at most two remaining. When slots run out, show the shortfall. Skip next week’s prompt and verify carryover. |
| 6 · After 1–5 · iPhone pilot | Remove the Watch embedding dependency from the iPhone pilot configuration if the companion is still a placeholder. Keep the Watch target buildable. Prepare a signed TestFlight build and record the synthetic walkthrough. | The release checks below pass on a clean install and a returning install. No placeholder companion, sample live data or account setup is required. |

### Defaults proposed for the first build

- **Weekly sketch.** Use the runner’s local calendar. Select the first eligible day and spread the remaining sessions as evenly as possible across eligible days, breaking ties earlier. Count completed runs against the weekly target. For a week off, allow a temporary pause without invalidating the saved profile. Resume the usual schedule next week.
- **Session templates.** Use 30 minutes easy for general fitness and 20 minutes easy for returning. For race training, use 30 minutes easy and make the last session a 40-minute long run when there are at least two sessions. Reduce switches to easy and takes two thirds of the planned minutes, rounded down to whole minutes. These are product assumptions to test with runners, without a claim of physiological validity. No race calendar or multi-week progression.
- **Live data.** Read today and the previous 28 local days. Attribute overnight sleep to wake day, merge overlapping asleep intervals and exclude awake time. Use consistent units for HRV, resting heart rate and sleep. Start with daily running minutes for load. Deduplicate by Health workout ID. Store only profile, plan and feedback state locally. Keep synthetic and live stores isolated.
- **Feedback.** Use the workout’s local completion day for rating attribution. The evaluator uses today or yesterday and the lowest score on the most recent rated day. Offer pending cards for new runs in that window. Do not invent a neutral rating for a skipped prompt.

## One-week checkpoint and release decision

Treat the original week as a timebox. Reserve day 1 for Today and signing, day 2 for morning Health reads, days 3–4 for the saved plan and its connection to live inputs, day 5 for ratings, day 6 for week edits and day 7 for device checks and the recording. Re-estimate after day 2. These are targets for one developer, with no allowance for account or provisioning delays.

**The biggest risk is an empty morning.** The current engine needs today’s HRV, resting heart rate and sleep plus at least 14 distinct prior days per signal within 28 days. Short workout history alone does not block a decision. Test two actual mornings early. If a regular wearer consistently lacks a required reading at run time, record only which input class blocked the pilot, investigate mapping and sync timing, then revisit the completeness policy through product review if needed. Keep NFR-2 intact. A successful demo alone cannot clear this gate.

If the week slips, postpone proactive prompts while preserving background ingestion and detection on reopen. If only steps 1–3 work, label the build a morning pilot. Finish ratings and weekly adaptation before calling the iPhone MVP complete. A delayed TestFlight build can be evaluated on a signed development device, with distribution still outstanding.

### Release checklist

- [ ] **Decision correctness.** Swift Testing covers 13 versus 14 baseline days, each missing current signal, short load history, model fallback and the paired rating fixture. Verify that incomplete inputs never call the decider or display a stale assessment.
- [ ] **State and persistence.** Test ViewModel transitions, duplicate imports, failed saves, restart, day rollover and week edits with a fixed clock. A failed rating save keeps the card available. Check VoiceOver labels and large text on Today.
- [ ] **Synthetic journey.** Maestro covers setup → Today → completed run → rating → next day → changed week and an incomplete-data branch. Record the full synthetic journey. Run package tests, iOS tests, strict lint and format per the [repository profile](../../.cp/repository-profile.yaml).
- [ ] **Live journey.** On a physical phone, verify permission, historical read, a completed run, one saved rating and the next morning’s factors. Repeat with missing access and after access is restored. Check device-local operation without a network connection.
- [ ] **Usability.** Ask three target runners independently to open Today, explain the action and reason within 15 seconds, then rate a run and change a day without coaching. Aim for all three to succeed. If anyone confuses absent data with poor recovery, fix the copy and repeat before release. This is a proposed pilot target.
- [ ] **Privacy and delivery.** Scan tracked files and release evidence for credentials and real health data. Keep only synthetic recordings and pass/fail notes. Verify the signed build installs and reopens with the same profile. Confirm the revised exit criteria and merged work before declaring release completion.

## Later releases

- **Watch companion** — FR-013 and FR-011, remaining RUN-8 and RUN-13. Mirror Today and accept one rating across devices.
- **More activity sources** — FR-006, RUN-14. Add Strava after credential handling and duplicate matching are resolved.
- **Optional Garmin** — FR-007, RUN-15. Revisit direct access only if approved and Apple Health sync leaves a meaningful gap.

## Evidence behind the plan

The package check passed on the baseline with 52 Domain and 12 Data tests. The device and usability checks above remain unverified.

- The iPhone still renders a title in `RunReady/Features/Today/TodayView.swift:3`. The current smoke flow checks that title in `.maestro/flows/launch.yaml:3`. The phone embeds Watch in `project.yml:40`.
- Reuse `Packages/RunReadyKit/Sources/Domain/Recommendation/ComputeDailyRecommendation.swift:12` and `Packages/RunReadyKit/Sources/Data/Decision/LiveFoundationModelsDecider.swift:8`. The latter needs an app-facing composition path. The package currently declares no external dependencies in `Packages/RunReadyKit/Package.swift:12`.
- `Packages/RunReadyKit/Sources/Domain/Recommendation/RecommendationInputs.swift:7` requires a workout. Handle an unscheduled day before building inputs. A day the runner could train is different from a day the plan actually schedules.
- See `Packages/RunReadyKit/Sources/Domain/Readiness/CompletenessCheck.swift:9`, `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessThresholds.swift:5` and `Packages/RunReadyKit/Sources/Domain/Readiness/ReadinessEvaluator.swift:66` for the data and rating rules. The [earlier demo acceptance cases](../changes/product-roadmap/plan.md#acceptance-mapping) remain useful for step 1.
