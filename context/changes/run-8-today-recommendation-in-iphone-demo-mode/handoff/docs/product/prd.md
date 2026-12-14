---
doc: prd
version: 1
status: accepted
accepted_revision: "sha256:83ceaf1cba32b840180d260a0032954624f28ffc3b14695ba7a286e2440f3295"
history:
  - { version: 1, date: 2026-12-13, change: "Migrated from the v1 PRD", by_change: "migration", adrs: [] }
---

# RunReady: product vision

## Vision

Static training plans don't account for daily changes in sleep, training load, recovery and life circumstances. A runner with an Apple Watch who has little time for training and an irregular life (a young father) faces the same question every day before a planned workout, and again at the start of each week when availability changes (e.g. holidays, number of possible sessions): should I do the planned workout today, reduce its intensity, or rest? Today they stick to a rigid plan despite fatigue (overtraining, injury, discouragement) or pay a coach.

The insight: (1) the plan adapts daily to recovery (HRV, resting heart rate, sleep, load), with an explanation; (2) objective watch data is combined with a subjective post-workout wellbeing rating; (3) life context from a weekly interview (availability, holidays) drives the plan; (4) one place brings together scattered sources (Apple Health, Garmin, Strava). The project is a portfolio prototype, not a product for scale.

## Problem

TODO: the v1 PRD wrote the vision and the problem as one section, kept under Vision above; split the problem out here.

## Users and Personas

**Primary persona — the time-constrained runner-parent.** Runs regularly with an Apple Watch, has little and unpredictable time for training (young father, irregular life). Reaches for RunReady every morning to decide what to do today, and at the start of each week to tell the app how much time they will have.

## Goals

### Primary
- The MVP flow works end-to-end: (1) user installs the app and grants Apple Health access; (2) onboarding interview — workouts per week, available days, goal; (3) in the morning the Today screen shows readiness, today's workout and a suggestion (keep / reduce / rest) with a rationale; (4) user does the workout, the app detects it and asks for a wellbeing rating; (5) the next day's recommendation takes that rating into account; (6) at the start of each week a short interview (e.g. "holidays this week, 2 workouts") and the plan adapts.

### Secondary
- A recorded demo of the app running in Demo Mode (Demo Mode itself is must-have FR-014).

### Guardrails
- Health data privacy: health data stays on the user's devices by default; nothing leaves the devices without explicit consent; the public repository contains synthetic data only.

## Non-Goals

- No multi-week plan generator / race periodization — the MVP generates only a weekly plan sketch from the interview (FR-003); daily adaptation is the core value.
- No RunReady account, no storage of user data outside the user's devices, and no cross-user sync — local profile only.
- No medical diagnosis and no physiological validation — recommendations are experimental and not medical advice.
- No sports other than running, and no conversational coach chat (P2 in the idea pitch).

## Releases

- [mvp](releases/mvp.md)

## Open Questions

1. **Garmin direct access** — direct Garmin integration (FR-007, nice-to-have) requires approval in Garmin's developer program (business application). Approval time is outside the user's control and may exceed the 1-week MVP. MVP fallback: Garmin data via Garmin Connect → Apple Health sync. Owner: user.
2. **AI decides vs. on-device privacy** — Resolved in v2: the decision happens on the device and no health data leaves it; when the AI is unavailable the rules' suggestion is used (Business Logic).
3. **Explainability of an AI-made decision** — Resolved in v2: the AI must name at least one factor that the rules computed, or its answer is discarded (FR-009, Business Logic).
4. **Strava connection credentials** — connecting Strava requires an app credential issued by Strava; with no RunReady account or off-device storage, how is it kept out of the public repository and protected, consistent with the privacy guardrail? Owner: user. By: tech-stack selection.
5. **Timeline risk** — the user kept full scope (5 must-have feature areas incl. Strava and the watch app) and committed to a 1-week MVP, against a 3-day budget in the original idea pitch. Acknowledged on 2026-11-30. Owner: user.
