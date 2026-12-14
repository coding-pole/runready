---
project: "RunReady"
version: 1
status: draft
created: 2026-12-02
prd_revision: "sha256:b26d31916f9dd95e05bd78a142746821a9f85f11230bac504fc5855fde9aed8f"
history:
  - { version: 1, date: "2026-12-02", change: "product-roadmap", summary: "Initial roadmap: five outcome milestones sequencing PRD v2 FR-001 to FR-014", prd_revision: "sha256:b26d31916f9dd95e05bd78a142746821a9f85f11230bac504fc5855fde9aed8f" }
---

# Roadmap: RunReady

## M-1: A runner sees today's recommendation on iPhone and Apple Watch
Outcome: Someone with no health data opens the app in Demo Mode and sees a readiness category, today's workout and a keep / reduce / rest suggestion with a rationale on iPhone and Apple Watch.

### M-1/S-1: Decision core
- Status: planned
- Outcome: From given recovery, rating and availability inputs, the app produces a readiness category and a keep / reduce / rest suggestion whose rationale cites a computed factor.
- Dependencies: none
- PRD: FR-008, FR-009

### M-1/S-2: Walking skeleton in Demo Mode
- Status: in-progress
- Outcome: In Demo Mode with synthetic data, the iPhone Today screen and the Apple Watch app show today's recommendation from the decision core.
- Dependencies: blocks M-1/S-1
- PRD: FR-013, FR-014, US-01

## M-2: The recommendation reflects the runner's own Apple Health data
Outcome: With Apple Health access granted, the Today screen shows a recommendation computed from the runner's own HRV, resting heart rate, sleep and workouts, or a data-completeness message when the data is insufficient.

### M-2/S-1: Apple Health recovery signals and workout detection
- Status: planned
- Outcome: A runner grants Apple Health access and the daily recommendation uses their recovery signals against their own baseline, and completed workouts are detected.
- Dependencies: blocks M-1/S-2
- PRD: FR-005, FR-008

## M-3: The plan follows the runner's declared availability
Outcome: A runner states their goal and weekly availability, receives a weekly plan sketch, and sees the rest of the week adapt when availability changes.

### M-3/S-1: Onboarding interview and weekly plan sketch
- Status: planned
- Outcome: A new runner answers a short onboarding interview (goal, workouts per week, available days) and sees a weekly plan sketch that feeds today's planned workout.
- Dependencies: blocks M-1/S-2
- PRD: FR-001, FR-003

### M-3/S-2: Weekly interview and mid-week availability edits
- Status: planned
- Outcome: A runner answers a weekly availability interview or edits availability on any day, and the remaining days of the plan adapt; without an answer the previous week's availability carries over.
- Dependencies: blocks M-3/S-1
- PRD: FR-002, FR-004, US-01

## M-4: Post-workout wellbeing ratings shape the next recommendation
Outcome: After a detected workout the runner gives a one-tap wellbeing rating once, on iPhone or Apple Watch, and the next day's recommendation reflects it.

### M-4/S-1: One-tap rating on iPhone feeds the next recommendation
- Status: planned
- Outcome: After a completed workout is detected, the runner is asked once on iPhone for a one-tap rating, and the next recommendation names it as a factor.
- Dependencies: blocks M-2/S-1
- PRD: FR-010, FR-012, US-01

### M-4/S-2: Rating on Apple Watch, rated once across devices
- Status: planned
- Outcome: The runner can give the rating on Apple Watch instead, and a workout rated on one device is never asked about again on the other.
- Dependencies: blocks M-4/S-1
- PRD: FR-011

## M-5: Activities from other services count once
Outcome: A runner connects external services and their activities count toward training load once, even when the same workout also arrives through Apple Health.

### M-5/S-1: Strava connection and deduplicated import
- Status: planned
- Outcome: A runner connects their Strava account and imported activities appear once alongside Apple Health workouts.
- Dependencies: blocks M-2/S-1
- PRD: FR-006

### M-5/S-2: Direct Garmin connection (nice-to-have)
- Status: planned
- Outcome: A runner connects their Garmin account directly and its activities and health data are imported without duplicates.
- Dependencies: blocks M-2/S-1, relates M-5/S-1
- PRD: FR-007

## Notes

- M-1/S-1 is the work of the foundation-baseline change (its shape deliverable DL-1); that run was ticketed before this roadmap existed, so it carries no slice and the status here stays as the runner sets it.
- M-5/S-2 is nice-to-have and gated by Garmin's developer-program approval (PRD Open Questions 1). Until then Garmin data arrives through Garmin Connect's Apple Health sync, covered by M-2/S-1.
- The recorded Demo Mode demo (PRD Secondary success criterion) becomes possible once M-1/S-2 is done.
