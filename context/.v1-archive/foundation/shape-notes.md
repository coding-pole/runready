---
project: "RunReady"
context_type: greenfield
created: 2026-11-30
updated: 2026-11-30
product_type: mobile
target_scale:
  users: small
  qps: low
  data_volume: small
timeline_budget:
  mvp_weeks: 1
  hard_deadline: null
  after_hours_only: false
checkpoint:
  current_phase: 8
  phases_completed: [1, 2, 3, 4, 5, 6, 7]
  gray_areas_resolved:
    - topic: "primary persona"
      decision: "runner with Apple Watch, little time for training and an irregular life (young father)"
    - topic: "project goal"
      decision: "portfolio prototype, as in the idea pitch"
    - topic: "insight"
      decision: "daily recovery-based adaptation + objective & subjective data + weekly life context + one place for many sources"
    - topic: "access model"
      decision: "local on-device profile, no RunReady account; user connects external sources (Strava, Garmin) via their OAuth"
    - topic: "MVP scope"
      decision: "scope-cost surfaced (5 must-haves vs. 3-day pitch budget); user chose to keep all 5 features incl. direct Garmin + Strava APIs and watchOS as must-have"
    - topic: "MVP timeline"
      decision: "1 week"
    - topic: "plan source"
      decision: "user first chose full plan generator; Socrates round revised to a weekly plan sketch generated from interview answers (no multi-week generator)"
    - topic: "wellbeing rating surface"
      decision: "iPhone and Apple Watch; rated once, never asked twice"
    - topic: "watchOS MVP scope"
      decision: "today's recommendation + post-workout wellbeing rating"
    - topic: "Garmin"
      decision: "direct API demoted to nice-to-have; MVP gets Garmin data via Garmin Connect -> Apple Health sync"
    - topic: "who makes the daily decision"
      decision: "AI decides the suggestion (user override of the pitch's deterministic-rules approach)"
    - topic: "product framing"
      decision: "mobile (iOS + watchOS); small scale (me + a few reviewers); no hard deadline; done during work time, not after hours"
    - topic: "cost today"
      decision: "sticks to a rigid plan despite fatigue; or pays a coach"
  frs_drafted: 14
  quality_check_status: accepted
---

# RunReady — shape notes

## Seed idea (verbatim)

Must-have features (user, 2026-11-30):
1. Rekomendacja codziennego treningu na podstawie informacji o użytkowniku pobieranych z różnych źródeł.
2. Pobieranie informacji z Garmina, Strava i Apple Health.
3. Aplikacja na watchOS i iOS.
4. Po każdym wykrytym wykonanym treningu ocena samopoczucia i dostosowanie kolejnych zaleceń.
5. Wywiad z użytkownikiem na początku i potem co tydzień o jego możliwościach (liczba treningów, plany na tydzień, np. wakacje itd.).

Source brief: `RunReady - idea pitch.md`

## Vision & Problem Statement

**Pain:** Static training plans don't account for daily changes in sleep, training load, recovery and life circumstances. The user faces the question: should I do the planned workout today, reduce its intensity, or rest?
**Person:** A runner with an Apple Watch who has little time for training and an irregular life (a young father).
**Moment:** Every day before a planned workout, and at the start of each week when availability changes (e.g. holidays, number of possible sessions).
**Cost today:** They stick to a rigid plan despite fatigue (overtraining, injury, discouragement) or pay a coach.

**Insight:** (1) The plan adapts daily to recovery (HRV, resting HR, sleep, load), with an explanation. (2) Objective watch data is combined with a subjective post-workout wellbeing rating. (3) Life context from a weekly interview (availability, holidays) drives the plan. (4) One place that brings together scattered sources (Apple Health, Garmin, Strava).

**Project goal:** A portfolio prototype (see idea pitch), not a product for scale.

## User & Persona

**Primary persona — the time-constrained runner-parent.** Runs regularly with an Apple Watch, has little and unpredictable time for training (young father, irregular life). Reaches for RunReady every morning to decide what to do today, and at the start of each week to tell the app how much time they will have.

## Access Control

Single user, no RunReady account, no sign-up/sign-in. Data lives on-device (local profile). The user grants Apple Health access via system permission and connects external sources (Strava, Garmin) through their own account authorization (OAuth). No roles; one flat user model.

## MVP flow (first session)

1. User installs the app and grants Apple Health access.
2. Onboarding interview: how many workouts per week, which days are available, goal.
3. In the morning the Today screen shows readiness, today's workout and a suggestion (keep / reduce / rest) with a rationale.
4. User does the workout; the app detects it and asks for a wellbeing rating.
5. The next day's recommendation takes that rating into account.
6. At the start of each week a short interview (e.g. "holidays this week, 2 workouts") and the plan adapts.

## Success Criteria

### Primary
- The 6-step MVP flow above works end-to-end: onboarding interview → daily recommendation → post-workout wellbeing rating → adjusted next recommendation → weekly interview adapts the plan.

### Secondary
- A recorded demo of the app running in Demo Mode (Demo Mode itself became must-have FR-014).

### Guardrails
- Health data privacy: health data stays on-device by default; nothing leaves the device without explicit consent; the public repository contains synthetic data only.

## Timeline budget

mvp_weeks: 1 (user: "1 tydzień, jestem szybki").

## Timeline acknowledgment

Acknowledged on 2026-11-30: scope-cost was surfaced (5 must-have features incl. direct Garmin and Strava integrations and watchOS vs. the 3-day pitch budget); user chose to keep full scope and committed to a 1-week MVP with sustained effort. External risk noted: Garmin API access depends on Garmin's developer-program approval, which the user's pace does not control (see Open Questions).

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
  > Socrates: Counter-argument considered: "Garmin API access requires developer-program approval outside the user's control and could block the MVP for weeks." Resolution: demoted to nice-to-have; in the MVP Garmin data arrives via Garmin Connect → Apple Health sync.

### Daily recommendation
- FR-008: User sees a daily readiness assessment as a category (not a precise score), with data completeness and the factors behind it. Priority: must-have
  > Socrates: Counter-argument considered: "a 0–100 score implies precision that doesn't exist." Resolution: revised; readiness is shown as a category plus contributing factors, not a numeric 0–100 score.
- FR-009: User sees today's planned workout with a suggestion (keep / reduce / rest) and a rationale. Priority: must-have
  > Socrates: No counter-argument; stands as written.

### Post-workout feedback
- FR-010: User is asked for a wellbeing rating after a completed workout is detected from any connected source. Priority: must-have
  > Socrates: Counter-argument considered: "asking after every workout causes notification fatigue." Resolution: kept; the rating must take a single tap.
- FR-011: User can give the wellbeing rating on either iPhone or Apple Watch. Priority: must-have
  > Socrates: Counter-argument considered: "double rating — after rating on the watch, the iPhone must not ask again." Resolution: kept; each workout is rated once, and both devices know whether it has been rated.
- FR-012: User sees subsequent recommendations take their wellbeing ratings into account. Priority: must-have
  > Socrates: No counter-argument; stands as written.

### watchOS & demo
- FR-013: User can see today's recommendation on Apple Watch. Priority: must-have
  > Socrates: No counter-argument; stands as written.
- FR-014: User can run the app in Demo Mode with synthetic data. Priority: must-have
  > Socrates: Counter-argument considered: "this is a portfolio project — a recruiter doesn't have your health data, so without a demo they won't see the product." Resolution: promoted from nice-to-have to must-have.

## User Stories

### US-01: Runner gets an adapted daily workout and feeds back how it went

- **Given** a user who has granted Apple Health access and completed the onboarding interview
- **When** they open the app in the morning
- **Then** they see a readiness category, today's planned workout and a suggestion (keep / reduce / rest) with a rationale

#### Acceptance Criteria
- After a completed workout is detected, the user is asked once (iPhone or Apple Watch) for a one-tap wellbeing rating.
- The next day's recommendation reflects that rating.
- At the start of a week the user can answer a short availability interview; without an answer the plan uses the previous week's availability.

## Business Logic

Every day the app decides whether to keep, reduce or skip the workout from the weekly plan sketch, based on the user's recovery deviations (HRV, resting heart rate, sleep, training load) from their own personal baseline, their recent wellbeing ratings and their declared availability.

Inputs (user-facing): recovery signals from connected sources compared with the user's own history; one-tap wellbeing ratings after detected workouts; availability declared in the onboarding/weekly interview or edited mid-week; the weekly plan sketch. Output: a readiness category, a suggestion (keep / reduce / rest) for today's workout, and a rationale naming the factors that drove it. The user meets it every morning on the Today screen (iPhone) and on Apple Watch.

The suggestion is made by AI (user decision, overriding the idea pitch, where deterministic rules decided and AI only narrated the rationale).

## Non-Functional Requirements

- Health data does not leave the user's devices without the user's explicit consent; the public repository contains no real health data and no API keys.
- When data is insufficient, the user sees a data-completeness message instead of a readiness assessment; missing data is never presented as poor recovery.

## Non-Goals

- No multi-week plan generator / race periodization — the MVP generates only a weekly plan sketch from the interview (FR-003); daily adaptation is the core value.
- No RunReady account, no server-side storage and no cross-user sync — local profile, data stays on-device.
- No medical diagnosis and no physiological validation — recommendations are experimental and not medical advice.
- No sports other than running, and no conversational AI coach chat (P2 in the idea pitch).

## Scale note

Socrates (100x scale): user states the domain rule does not change at 100x scale — it is per-user, against each user's own baseline.

## Forward: tech-stack

Informational, not part of the PRD. From the idea pitch (user's own brief): Swift 6 with strict concurrency, SwiftUI, Observation, Swift Charts, HealthKit (optional background updates), WorkoutKit (P1 export), SwiftData only if needed, Swift Testing + XCTest UI, GitHub Actions CI, feature-based architecture with dependency injection, AI behind a provider protocol with structured output. Public repo name: `runready-ios`. Must reconcile with: AI makes the daily decision (Open Question 2) and Strava OAuth without a backend (Open Question 4).

## Forward: technical-roadmap

Informational, not part of the PRD. From the idea pitch: README in English with GIF/demo, architecture diagram, ADRs, actual test and performance results, description of AI-agent workflow; 60–90 s demo recording.

## Open Questions

1. **Garmin API access** — direct Garmin integration requires approval in Garmin's developer program (business application, server-side push). Approval time is outside the user's control and may exceed the 1-week MVP. Owner: user. Fallback to decide: Garmin data via Garmin Connect → Apple Health sync.
2. **AI decides vs. on-device privacy** — the daily suggestion is made by AI, while health data must not leave the device without explicit consent. Resolve: does the decision happen without health data leaving the device, or does the user consent to sending (aggregated) data? Also: what does the user see when AI is unavailable (offline, failure)? Owner: user. By: before tech-stack selection.
3. **Explainability of an AI-made decision** — FR-009 requires a rationale naming the factors; with AI deciding, how is it guaranteed that the rationale matches what actually drove the decision? Owner: user.
4. **Strava OAuth without a backend** — the client secret would live in the app (public repo + privacy guardrail). Owner: user. By: tech-stack selection.

## Quality cross-check

Run 2026-11-30. Access Control: present. Business Logic (one-sentence rule): present. Project artifacts: present. Timeline-cost ack: present (mvp_weeks 1, acknowledgment recorded). Non-Goals: present (4). No gaps; open questions 1–4 carry forward to the PRD.
