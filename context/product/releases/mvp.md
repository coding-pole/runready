---
doc: release
release: mvp
kind: mvp
version: 2
status: accepted
accepted_revision: "sha256:7d28d796f71aaab4118f8d75628b945ab74be99af04c928c5d8f4c69c2da3639"
history:
  - { version: 1, date: 2026-12-13, change: "Migrated from the v1 PRD and roadmap", by_change: "migration", adrs: [] }
  - { version: 2, date: 2026-12-14, change: "Restructured from the v1 roadmap: epics follow milestones M-1 to M-5", by_change: "planning:mvp", adrs: [] }
---

# RunReady: mvp release

## Goal

A runner with an Apple Watch gets, every morning, an adapted workout decision (keep, reduce or rest) with a readiness category and the factors behind it, and the plan adapts daily from objective recovery data, a one-tap wellbeing rating after each workout and a short weekly availability interview. Health data stays on the user's devices.

## Success Criteria

- The six-step MVP flow from the PRD's primary goal runs end to end: install and grant Apple Health access; onboarding interview; Today screen with readiness, today's workout and suggestion with rationale; workout detected and rated; next day's recommendation reflects the rating; weekly interview adapts the plan.
- Demo Mode runs the whole flow on synthetic data and a demo recording exists (secondary goal).
- Guardrail holds: no health data leaves the user's devices without explicit consent, and the public repository contains synthetic data only.

## Epics

### E-1 · Today's recommendation on iPhone and Apple Watch
Outcome: Someone with no health data opens the app in Demo Mode and sees a readiness category, today's workout and a keep / reduce / rest suggestion with a rationale on iPhone and Apple Watch.
Capabilities:
- FR-008: daily readiness assessment as a category (not a numeric score), with data completeness and the factors behind it.
- FR-009: today's planned workout with a keep / reduce / rest suggestion and a rationale naming at least one factor computed from the user's data.
- The decision rule: rules compare the signals with the user's own baseline and produce the category, factors and a suggested option; the on-device AI makes the final call and must cite a factor, otherwise (or when unavailable) the rules' suggestion stands.
- FR-013: see today's recommendation on Apple Watch.
- FR-014: run the app in Demo Mode with synthetic data.
Depends on: none
Order: 1

### E-2 · The recommendation reflects the runner's own Apple Health data
Outcome: With Apple Health access granted, the Today screen shows a recommendation computed from the runner's own HRV, resting heart rate, sleep and workouts, or a data-completeness message when the data is insufficient.
Capabilities:
- FR-005: grant Apple Health access so the app reads HRV, resting heart rate, sleep and workouts.
- FR-008: recovery signals are compared with the user's own baseline, and insufficient data shows a completeness message.
- Completed workouts are detected.
- Single user with no RunReady account or sign-in; data lives on the user's devices and Apple Health access uses the system permission.
Depends on: E-1
Order: 2

### E-3 · The plan follows the runner's declared availability
Outcome: A runner states their goal and weekly availability, receives a weekly plan sketch, and sees the rest of the week adapt when availability changes.
Capabilities:
- FR-001: a short onboarding interview (goal, workouts per week, available days), capped at 3-4 questions.
- FR-002: a weekly interview about the coming week; without an answer the previous week's availability carries over.
- FR-003: a weekly plan sketch (which days, which workout type) that feeds today's planned workout.
- FR-004: edit availability on any day and the remaining days of the plan adapt.
- US-01: at the start of a week the user can answer the availability interview.
Depends on: E-1
Order: 3

### E-4 · Post-workout ratings shape the next recommendation
Outcome: After a detected workout the runner gives a one-tap wellbeing rating once, on iPhone or Apple Watch, and the next day's recommendation reflects it.
Capabilities:
- FR-010: ask for a one-tap wellbeing rating after a completed workout is detected from any connected source.
- FR-011: rate on iPhone or Apple Watch; each workout is rated once and both devices know it.
- FR-012: later recommendations take the ratings into account.
- US-01: the next day's recommendation reflects the rating.
Depends on: E-2
Order: 4

### E-5 · Activities from other services count once
Outcome: A runner connects external services and their activities count toward training load once, even when the same workout also arrives through Apple Health.
Capabilities:
- FR-006: connect a Strava account to import activities; the same workout from several sources counts once.
- FR-007 (nice-to-have): connect Garmin directly to import activities and health data without duplicates.
- External sources are authorized with the user's own account at that service.
Depends on: E-2
Order: 5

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
- Assumption: Garmin developer approval is outside the user's control; until then Garmin data arrives through Garmin Connect's Apple Health sync (E-2).
- The recorded Demo Mode demo becomes possible once the Demo Mode walking skeleton (E-1) is done.
- Open: how the Strava app credential is kept out of the public repository (PRD open question 4).

## Exit Criteria

- Every epic's outcome is demonstrable, and the six-step MVP flow runs end to end on a device.
- Demo Mode runs the flow on synthetic data.
- No real health data or credentials in the public repository.
- Epics E-1 to E-5 are delivered through merged pull requests (FR-007 excepted).

## Release History

- Decision core (old roadmap M-1/S-1): delivered and merged in pull request #1 (change foundation-baseline). It is the Domain recommendation logic of FR-008 and FR-009, with no UI.

## Related Documents

- [Non-functional requirements](../nfr.md)
- [Architecture](../../tech/architecture.md)
- [Stack](../../tech/stack.md)
- [Full requirement wording and rationale (archived v1 PRD)](../../.v1-archive/foundation/prd.md)
