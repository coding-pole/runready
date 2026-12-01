---
project: "RunReady"
version: 2
status: draft
created: 2026-11-30
context_type: greenfield
product_type: mobile
target_scale:
  users: small
  qps: low
  data_volume: small
timeline_budget:
  mvp_weeks: 1
  hard_deadline: null
  after_hours_only: false
history:
  - { version: 2, date: "2026-12-01", change: "foundation-baseline", summary: "The on-device AI makes the daily keep/reduce/rest call from rules-computed factors, must cite one, and falls back to the rules; resolves Open Questions 2 and 3", adrs: ["context/changes/foundation-baseline/discovery/adr/ADR-1-ai-decides-with-cited-rules-factors.md"] }
---

# RunReady — Product Requirements

## Vision & Problem Statement

Static training plans don't account for daily changes in sleep, training load, recovery and life circumstances. A runner with an Apple Watch who has little time for training and an irregular life (a young father) faces the same question every day before a planned workout, and again at the start of each week when availability changes (e.g. holidays, number of possible sessions): should I do the planned workout today, reduce its intensity, or rest? Today they stick to a rigid plan despite fatigue (overtraining, injury, discouragement) or pay a coach.

The insight: (1) the plan adapts daily to recovery (HRV, resting heart rate, sleep, load), with an explanation; (2) objective watch data is combined with a subjective post-workout wellbeing rating; (3) life context from a weekly interview (availability, holidays) drives the plan; (4) one place brings together scattered sources (Apple Health, Garmin, Strava). The project is a portfolio prototype, not a product for scale.

## User & Persona

**Primary persona — the time-constrained runner-parent.** Runs regularly with an Apple Watch, has little and unpredictable time for training (young father, irregular life). Reaches for RunReady every morning to decide what to do today, and at the start of each week to tell the app how much time they will have.

## Success Criteria

### Primary
- The MVP flow works end-to-end: (1) user installs the app and grants Apple Health access; (2) onboarding interview — workouts per week, available days, goal; (3) in the morning the Today screen shows readiness, today's workout and a suggestion (keep / reduce / rest) with a rationale; (4) user does the workout, the app detects it and asks for a wellbeing rating; (5) the next day's recommendation takes that rating into account; (6) at the start of each week a short interview (e.g. "holidays this week, 2 workouts") and the plan adapts.

### Secondary
- A recorded demo of the app running in Demo Mode (Demo Mode itself is must-have FR-014).

### Guardrails
- Health data privacy: health data stays on the user's devices by default; nothing leaves the devices without explicit consent; the public repository contains synthetic data only.

## User Stories

### US-01: Runner gets an adapted daily workout and feeds back how it went

- **Given** a user who has granted Apple Health access and completed the onboarding interview
- **When** they open the app in the morning
- **Then** they see a readiness category, today's planned workout and a suggestion (keep / reduce / rest) with a rationale

#### Acceptance Criteria
- After a completed workout is detected, the user is asked once (iPhone or Apple Watch) for a one-tap wellbeing rating.
- The next day's recommendation reflects that rating.
- At the start of a week the user can answer a short availability interview; without an answer the plan uses the previous week's availability.

## Functional Requirements

### Interview & plan
- FR-001: User can complete a short onboarding interview stating their goal, number of workouts per week and available days. Priority: must-have
  > Socrates: Counter-argument considered: "a long interview will put off a time-constrained young father." Resolution: kept; onboarding is capped at 3–4 questions.
- FR-002: User can complete a weekly interview about the coming week's availability (number of workouts, constraints such as holidays). Priority: must-have
  > Socrates: Counter-argument considered: "weekly questions cause fatigue; the user will stop answering." Resolution: kept; the plan must keep working without an answer (defaults to the previous week's availability).
- FR-003: User receives a weekly training plan sketch (which days, which workout type) generated from their goal and interview answers. Priority: must-have
  > Socrates: Counter-argument considered: "a weekly sketch is enough — the core value is daily adaptation; a full multi-week generator is a separate product." Resolution: revised from "multi-week plan generated for the goal" to a weekly plan sketch.
- FR-004: User can update their availability on any day of the week, and the remaining days of the plan adapt. Priority: must-have
  > Socrates: Counter-argument considered: "life changes mid-week; an interview only at the start of the week is not enough." Resolution: revised from "plan adapts to the weekly interview" to "availability editable any day; the rest of the week adapts".

### Data sources
- FR-005: User can grant Apple Health access so the app reads HRV, resting heart rate, sleep and workouts. Priority: must-have
  > Socrates: No counter-argument; stands as written.
- FR-006: User can connect a Strava account to import activities. Priority: must-have
  > Socrates: Counter-argument considered: "Strava usually syncs to Apple Health too, so the same workout arrives twice." Resolution: kept; the same workout coming from several sources must be counted once.
- FR-007: User can connect a Garmin account directly to import activities and health data. Priority: nice-to-have
  > Socrates: Counter-argument considered: "Garmin access requires developer-program approval outside the user's control and could block the MVP for weeks." Resolution: demoted to nice-to-have; in the MVP Garmin data arrives via Garmin Connect → Apple Health sync.

### Daily recommendation
- FR-008: User sees a daily readiness assessment as a category (not a precise score), with data completeness and the factors behind it. Priority: must-have
  > Socrates: Counter-argument considered: "a 0–100 score implies precision that doesn't exist." Resolution: revised; readiness is shown as a category plus contributing factors, not a numeric 0–100 score.
- FR-009: User sees today's planned workout with a suggestion (keep / reduce / rest) and a rationale that names at least one factor computed from their data. Priority: must-have
  > Socrates: Counter-argument considered: "an AI decision can't be explained." Resolution: the AI must cite a computed factor or its answer is discarded (v2).

### Post-workout feedback
- FR-010: User is asked for a wellbeing rating after a completed workout is detected from any connected source. Priority: must-have
  > Socrates: Counter-argument considered: "asking after every workout causes notification fatigue." Resolution: kept; the rating must take a single tap.
- FR-011: User can give the wellbeing rating on either iPhone or Apple Watch. Priority: must-have
  > Socrates: Counter-argument considered: "double rating — after rating on the watch, the iPhone must not ask again." Resolution: kept; each workout is rated once, and both devices know whether it has been rated.
- FR-012: User sees subsequent recommendations take their wellbeing ratings into account. Priority: must-have
  > Socrates: No counter-argument; stands as written.

### Watch & demo
- FR-013: User can see today's recommendation on Apple Watch. Priority: must-have
  > Socrates: No counter-argument; stands as written.
- FR-014: User can run the app in Demo Mode with synthetic data. Priority: must-have
  > Socrates: Counter-argument considered: "this is a portfolio project — a recruiter doesn't have your health data, so without a demo they won't see the product." Resolution: promoted from nice-to-have to must-have.

## Non-Functional Requirements

- Health data does not leave the user's devices without the user's explicit consent; the public repository contains no real health data and no credentials.
- When data is insufficient, the user sees a data-completeness message instead of a readiness assessment; missing data is never presented as poor recovery.

## Business Logic

Every day the app decides whether to keep, reduce or skip today's planned workout, and names the factors behind that call.

It weighs the workout from the weekly plan sketch against the user's recovery deviations (HRV, resting heart rate, sleep, training load) from their own personal baseline, their recent wellbeing ratings and their declared availability.

Inputs (user-facing): recovery signals from connected sources compared with the user's own history; one-tap wellbeing ratings after detected workouts; availability declared in the onboarding/weekly interview or edited mid-week; the weekly plan sketch. Output: a readiness category, a suggestion (keep / reduce / rest) for today's workout, and a rationale naming the factors that drove it. The user meets it every morning on the Today screen (iPhone) and on Apple Watch.

The rule is per-user, against each user's own baseline; the user states it does not change at 100x scale.

Who decides (v2): rules compare the user's signals with their own baseline and produce the readiness category, the factors behind it and a suggested option. The on-device AI then makes the final keep / reduce / rest call from those factors and must name at least one of them in the rationale; an answer that names none is discarded and the rules' suggestion stands. When the AI is unavailable (unsupported device, Apple Intelligence off, model not ready), the rules' suggestion stands with a standard rationale. The decision is made on the device, so no health data leaves it and no consent flow is needed.

## Access Control

Single user, no RunReady account, no sign-up/sign-in. Data lives on the user's devices (local profile). The user grants Apple Health access via system permission and connects external sources (Strava; Garmin as nice-to-have) by authorizing with their own account at that service. No roles; one flat user model.

## Non-Goals

- No multi-week plan generator / race periodization — the MVP generates only a weekly plan sketch from the interview (FR-003); daily adaptation is the core value.
- No RunReady account, no storage of user data outside the user's devices, and no cross-user sync — local profile only.
- No medical diagnosis and no physiological validation — recommendations are experimental and not medical advice.
- No sports other than running, and no conversational coach chat (P2 in the idea pitch).

## Open Questions

1. **Garmin direct access** — direct Garmin integration (FR-007, nice-to-have) requires approval in Garmin's developer program (business application). Approval time is outside the user's control and may exceed the 1-week MVP. MVP fallback: Garmin data via Garmin Connect → Apple Health sync. Owner: user.
2. **AI decides vs. on-device privacy** — Resolved in v2: the decision happens on the device and no health data leaves it; when the AI is unavailable the rules' suggestion is used (Business Logic).
3. **Explainability of an AI-made decision** — Resolved in v2: the AI must name at least one factor that the rules computed, or its answer is discarded (FR-009, Business Logic).
4. **Strava connection credentials** — connecting Strava requires an app credential issued by Strava; with no RunReady account or off-device storage, how is it kept out of the public repository and protected, consistent with the privacy guardrail? Owner: user. By: tech-stack selection.
5. **Timeline risk** — the user kept full scope (5 must-have feature areas incl. Strava and the watch app) and committed to a 1-week MVP, against a 3-day budget in the original idea pitch. Acknowledged on 2026-11-30. Owner: user.
