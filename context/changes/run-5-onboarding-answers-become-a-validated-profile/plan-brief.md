# Plan brief: onboarding profile

> Full plan: `context/changes/run-5-onboarding-answers-become-a-validated-profile/plan.md` (plan_revision 1, base `7dc0aeb`)

## What & Why

RUN-5 (epic E-1): hold the onboarding interview answers (goal, workouts per week, available days) as one validated Domain value that the rest of the app can trust. Nothing validates them today.

## Starting Point

The Domain target has `Availability` (weekday numbers) and `LocalDay`, and no type for the interview answers. No UI or storage is involved.

## Desired End State

`OnboardingProfile` in `Packages/RunReadyKit/Sources/Domain/Onboarding/` with a throwing initializer and a typed `OnboardingProfileError`. It refuses no available days, a weekday outside 1 to 7, zero workouts per week, and more workouts than available days, and exposes an `Availability`.

## Key Decisions Made

| Decision | Source |
| --- | --- |
| One typed error enum with typed throws for this boundary | Code: architecture D-12 |
| Weekday numbers follow the existing `Availability` and `LocalDay` | Code: `Availability.swift:3`, `LocalDay.swift:21` |
| Provisional goal set `generalFitness`, `raceTraining`, `returnToRunning`, because the PRD lists no values | Assumption, see plan |
| Workouts per week may not exceed the number of available days | Assumption, see plan |
| One test-first phase, no research, no ledger questions | Code |

## Scope

Allowed: `Packages/RunReadyKit/Sources/Domain/Onboarding/**` and `Packages/RunReadyKit/Tests/DomainTests/OnboardingProfileTests.swift`. Requires approval: `Package.swift`, `project.yml`. Prohibited: the iOS and Watch apps, the Data and DemoData targets, the existing Readiness and Recommendation code, `.swiftlint.yml`.

## Phases at a Glance

| Step | What | Skill |
| --- | --- | --- |
| P1 | Tests first, then `OnboardingGoal`, `OnboardingProfileError` and `OnboardingProfile` | tdd |

## Open Risks & Assumptions

- The goal values are provisional until the product owner confirms them.
- Complexity: LOW (one small value type, no integration).

## Success Criteria (Summary)

AC-1 to AC-5 pass through the whole package check, the targeted test goes red then green, lint and format pass.
