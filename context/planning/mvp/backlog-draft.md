# Backlog draft: mvp

Revised from the v1 roadmap (M-1 to M-5). The decision core (M-1/S-1) is already delivered, so it has no ticket.

## E-1 · Today's recommendation on iPhone and Apple Watch

### mvp-walking-skeleton · Walking skeleton in Demo Mode
Outcome: In Demo Mode with synthetic data, the iPhone Today screen and the Apple Watch app show today's recommendation from the decision core.
Scope: FR-013, FR-014, US-01. A Today screen state mapped from the daily recommendation, including the data-completeness message (NFR-2), and a versioned Codable Watch snapshot that rejects an unknown version. Old roadmap M-1/S-2 (in progress: the app scaffold exists, the screens are placeholders).
Depends on: none
Light candidate: no

## E-2 · The recommendation reflects the runner's own Apple Health data

### mvp-health-signals · Apple Health recovery signals and workout detection
Outcome: A runner grants Apple Health access and the daily recommendation uses their recovery signals against their own baseline, and completed workouts are detected.
Scope: FR-005, FR-008. Old roadmap M-2/S-1.
Depends on: mvp-walking-skeleton
Light candidate: no

## E-3 · The plan follows the runner's declared availability

### mvp-onboarding-profile · Onboarding answers become a validated profile
Outcome: The answers of the onboarding interview (goal, workouts per week, available days) are held as one validated domain value that the rest of the app can rely on.
Scope: A Sendable OnboardingProfile value in the Domain target with validation, typed errors and tests. No UI or storage. Part of old roadmap M-3/S-1; implemented in pull request #3.
Depends on: none
Light candidate: no

### mvp-plan-sketch · Onboarding interview and weekly plan sketch
Outcome: A new runner answers a short onboarding interview (goal, workouts per week, available days) and sees a weekly plan sketch that feeds today's planned workout.
Scope: FR-001, FR-003. Old roadmap M-3/S-1.
Depends on: mvp-walking-skeleton, mvp-onboarding-profile
Light candidate: no

### mvp-weekly-availability · Weekly interview and mid-week availability edits
Outcome: A runner answers a weekly availability interview or edits availability on any day, and the remaining days of the plan adapt; without an answer the previous week's availability carries over.
Scope: FR-002, FR-004, US-01. Old roadmap M-3/S-2.
Depends on: mvp-plan-sketch
Light candidate: no

## E-4 · Post-workout ratings shape the next recommendation

### mvp-rating-iphone · One-tap rating on iPhone feeds the next recommendation
Outcome: After a completed workout is detected, the runner is asked once on iPhone for a one-tap rating, and the next recommendation names it as a factor.
Scope: FR-010, FR-012, US-01. Old roadmap M-4/S-1.
Depends on: mvp-health-signals
Light candidate: no

### mvp-rating-watch · Rating on Apple Watch, rated once across devices
Outcome: The runner can give the rating on Apple Watch instead, and a workout rated on one device is never asked about again on the other.
Scope: FR-011. Old roadmap M-4/S-2.
Depends on: mvp-rating-iphone
Light candidate: no

## E-5 · Activities from other services count once

### mvp-strava-import · Strava connection and deduplicated import
Outcome: A runner connects their Strava account and imported activities appear once alongside Apple Health workouts.
Scope: FR-006. The Strava credential must stay out of the public repository (PRD open question 4). Old roadmap M-5/S-1.
Depends on: mvp-health-signals
Light candidate: no

### mvp-garmin-direct · Direct Garmin connection (nice-to-have)
Outcome: A runner connects their Garmin account directly and its activities and health data are imported without duplicates.
Scope: FR-007, nice-to-have and gated by Garmin developer-program approval. Related to the Strava import. Old roadmap M-5/S-2.
Depends on: mvp-health-signals
Light candidate: no
