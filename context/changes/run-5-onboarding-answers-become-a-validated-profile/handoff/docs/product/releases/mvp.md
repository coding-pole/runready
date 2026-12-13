---
doc: release
release: mvp
kind: mvp
version: 1
status: accepted
accepted_revision: "sha256:a8fa2b460ef8ffc8e0ed6eff43a92395d6c9d27c5b0aa0bdc4fc048ef0fc7d47"
history:
  - { version: 1, date: 2026-12-13, change: "Migrated from the v1 PRD and roadmap", by_change: "migration", adrs: [] }
---

# RunReady: mvp release

## Goal

A runner with an Apple Watch gets, every morning, an adapted workout decision (keep, reduce or rest) with a readiness category and the factors behind it, and the plan adapts daily from objective recovery data, a one-tap wellbeing rating after each workout and a short weekly availability interview. Health data stays on the user's devices.

## Success Criteria

- The six-step MVP flow from the PRD's primary goal runs end to end: install and grant Apple Health access; onboarding interview; Today screen with readiness, today's workout and suggestion with rationale; workout detected and rated; next day's recommendation reflects the rating; weekly interview adapts the plan.
- Demo Mode runs the whole flow on synthetic data and a demo recording exists (secondary goal).
- Guardrail holds: no health data leaves the user's devices without explicit consent, and the public repository contains synthetic data only.

## Epics

### E-1 · Onboarding, data sources and access
Outcome: Onboarding, data sources and access: a user can complete the onboarding interview, grant Apple Health access and connect Strava, with no RunReady account.
Capabilities:
- FR: Interview & plan: - FR-001: User can complete a short onboarding interview stating their goal, number of workouts per week and available days. Priority: must-have > Socrates: Counter-argument considered: "a long interview will put off a time-constrained young father." Resolution: kept; onboarding is capped at 3–4 questions. - FR-002: User can complete a weekly interview about the coming week's availability (number of workouts, constraints such as holidays). Priority: must-have > Socrates: Counter-argument considered: "weekly questions cause fatigue; the user will stop answering." Resolution: kept; the plan must keep working without an answer (defaults to the previous week's availability). - FR-003: User receives a weekly training plan sketch (which days, which workout type) generated from their goal and interview answers. Priority: must-have > Socrates: Counter-argument considered: "a weekly sketch is enough — the core value is daily adaptation; a full multi-week generator is a separate product." Resolution: revised from "multi-week plan generated for the goal" to a weekly plan sketch. - FR-004: User can update their availability on any day of the week, and the remaining days of the plan adapt. Priority: must-have > Socrates: Counter-argument considered: "life changes mid-week; an interview only at the start of the week is not enough." Resolution: revised from "plan adapts to the weekly interview" to "availability editable any day; the rest of the week adapts".
- FR: Data sources: - FR-005: User can grant Apple Health access so the app reads HRV, resting heart rate, sleep and workouts. Priority: must-have > Socrates: No counter-argument; stands as written. - FR-006: User can connect a Strava account to import activities. Priority: must-have > Socrates: Counter-argument considered: "Strava usually syncs to Apple Health too, so the same workout arrives twice." Resolution: kept; the same workout coming from several sources must be counted once. - FR-007: User can connect a Garmin account directly to import activities and health data. Priority: nice-to-have > Socrates: Counter-argument considered: "Garmin access requires developer-program approval outside the user's control and could block the MVP for weeks." Resolution: demoted to nice-to-have; in the MVP Garmin data arrives via Garmin Connect → Apple Health sync.
- AC: Single user, no RunReady account, no sign-up/sign-in. Data lives on the user's devices (local profile). The user grants Apple Health access via system permission and connects external sources (Strava; Garmin as nice-to-have) by authorizing with their own account at that service. No roles; one flat user model.
Depends on: none
Order: 1

### E-2 · Daily readiness recommendation
Outcome: Daily readiness recommendation: the user sees a readiness category, data completeness, the contributing factors and a keep / reduce / rest suggestion for today's workout.
Capabilities:
- US US-01: Runner gets an adapted daily workout and feeds back how it went: - **Given** a user who has granted Apple Health access and completed the onboarding interview - **When** they open the app in the morning - **Then** they see a readiness category, today's planned workout and a suggestion (keep / reduce / rest) with a rationale #### Acceptance Criteria - After a completed workout is detected, the user is asked once (iPhone or Apple Watch) for a one-tap wellbeing rating. - The next day's recommendation reflects that rating. - At the start of a week the user can answer a short availability interview; without an answer the plan uses the previous week's availability.
- FR: Daily recommendation: - FR-008: User sees a daily readiness assessment as a category (not a precise score), with data completeness and the factors behind it. Priority: must-have > Socrates: Counter-argument considered: "a 0–100 score implies precision that doesn't exist." Resolution: revised; readiness is shown as a category plus contributing factors, not a numeric 0–100 score. - FR-009: User sees today's planned workout with a suggestion (keep / reduce / rest) and a rationale that names at least one factor computed from their data. Priority: must-have > Socrates: Counter-argument considered: "an AI decision can't be explained." Resolution: the AI must cite a computed factor or its answer is discarded (v2).
- BL: Every day the app decides whether to keep, reduce or skip today's planned workout, and names the factors behind that call.
- BL: It weighs the workout from the weekly plan sketch against the user's recovery deviations (HRV, resting heart rate, sleep, training load) from their own personal baseline, their recent wellbeing ratings and their declared availability.
- BL: Inputs (user-facing): recovery signals from connected sources compared with the user's own history; one-tap wellbeing ratings after detected workouts; availability declared in the onboarding/weekly interview or edited mid-week; the weekly plan sketch. Output: a readiness category, a suggestion (keep / reduce / rest) for today's workout, and a rationale naming the factors that drove it. The user meets it every morning on the Today screen (iPhone) and on Apple Watch.
- BL: The rule is per-user, against each user's own baseline; the user states it does not change at 100x scale.
- BL: Who decides (v2): rules compare the user's signals with their own baseline and produce the readiness category, the factors behind it and a suggested option. The on-device AI then makes the final keep / reduce / rest call from those factors and must name at least one of them in the rationale; an answer that names none is discarded and the rules' suggestion stands. When the AI is unavailable (unsupported device, Apple Intelligence off, model not ready), the rules' suggestion stands with a standard rationale. The decision is made on the device, so no health data leaves it and no consent flow is needed.
Depends on: E-1
Order: 2

### E-3 · Post-workout feedback, Watch and demo
Outcome: Post-workout feedback, Watch and demo: the user rates each detected workout in one tap, sees today's recommendation on Apple Watch, and can run the app in Demo Mode with synthetic data.
Capabilities:
- FR: Post-workout feedback: - FR-010: User is asked for a wellbeing rating after a completed workout is detected from any connected source. Priority: must-have > Socrates: Counter-argument considered: "asking after every workout causes notification fatigue." Resolution: kept; the rating must take a single tap. - FR-011: User can give the wellbeing rating on either iPhone or Apple Watch. Priority: must-have > Socrates: Counter-argument considered: "double rating — after rating on the watch, the iPhone must not ask again." Resolution: kept; each workout is rated once, and both devices know whether it has been rated. - FR-012: User sees subsequent recommendations take their wellbeing ratings into account. Priority: must-have > Socrates: No counter-argument; stands as written.
- FR: Watch & demo: - FR-013: User can see today's recommendation on Apple Watch. Priority: must-have > Socrates: No counter-argument; stands as written. - FR-014: User can run the app in Demo Mode with synthetic data. Priority: must-have > Socrates: Counter-argument considered: "this is a portfolio project — a recruiter doesn't have your health data, so without a demo they won't see the product." Resolution: promoted from nice-to-have to must-have.
Depends on: E-2
Order: 3

## Out of Scope

- Multi-week plan generation and race periodization (only a weekly plan sketch from the interview).
- A RunReady account, off-device storage of user data, cross-user sync.
- Medical diagnosis or physiological validation; recommendations are experimental, not medical advice.
- Sports other than running; a conversational coach chat.
- Direct Garmin integration (FR-007, nice-to-have) is not committed: the fallback is Garmin data via Garmin Connect and Apple Health.

## Constraints and Assumptions

- Time: one-week MVP, acknowledged by the user on 2026-11-30 against a 3-day budget in the original idea pitch; full scope kept (five must-have feature areas including Strava and the watch app).
- Platform: iPhone with Apple Health and Apple Watch.
- Privacy: the decision runs on the device; the public repository holds synthetic data only.
- Assumption: Garmin developer approval is outside the user's control; the Apple Health sync fallback is used.
- Open: how the Strava app credential is kept out of the public repository (PRD open question 4).

## Exit Criteria

- Every epic's outcome is demonstrable, and the six-step MVP flow runs end to end on a device.
- Demo Mode runs the flow on synthetic data.
- No real health data or credentials in the public repository.
- Epics E-1 to E-3 are delivered through merged pull requests.

## Related Documents

- [Non-functional requirements](../nfr.md)
- [Architecture](../../tech/architecture.md)
- [Stack](../../tech/stack.md)
