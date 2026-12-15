<!-- IMPL-REVIEW-REPORT -->
# Implementation review: run-10-onboarding-creates-a-saved-weekly-plan

- **Plan**: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md
- **Plan sha256**: sha256:3e22315095e6556429c6b5f69d0f0533f891b62459453d48db7c55bc8b9d2473
- **Head**: 7d077edf3522eb5084f0fe0bbdda49b55b3d0ba9
- **Base**: 26a2dff40869c85576034bec597101a8fa476250
- **Code tree**: sha256:7c226dc41c6380878f238b927c490ed5c6b6c9a815526bf81762cac07657dba0
- **Snapshot**: sha256:29b9895435136417bb258df833ca18d2394039e06a5e9e5f666e73e68cb09570
- **PR**: #6
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4, 5, 6, 7, 8, 9
- **Previous review**: reviews/impl-review-43aab9b.md
- **Attempt**: impl-review-impl-review-a2
- **Date**: 2026-12-15
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 1 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-1 to AC-9 hold. R1 closes the AC-2 correction on entry (RunReady/Features/Onboarding/OnboardingViewModel.swift:171), the AC-7 route back (OnboardingView.swift:30, OnboardingViewModel.swift:188) and the AC-8 test (RunReadyTests/DemoCompositionTests.swift:145). |
| Plan Adherence | PASS | R1 touches only the files of the six feedback items, plus the tests and Maestro flow they asked for. |
| Scope Discipline | PASS | M4 passes; no HealthKit, Strava or network additions. |
| Safety & Quality | PASS | A save on a later day shows a new preview and writes nothing (OnboardingViewModel.swift:203); an unknown stored version fails with the typed error (Packages/RunReadyKit/Sources/Data/Persistence/TrainingPlanRecord.swift:38). |
| Architecture | PASS | Domain is untouched by R1; the version check stays in Data/Persistence. |
| Standards & Patterns | PASS | New control has an A11yID and tokens only; the new tests use Swift Testing and a fixed or movable clock. |
| Success Criteria | PASS | Local check passed at 252e56e, bound to this code tree; CI passed at this head. |

## Evidence

- Diff: 71 files outside the change folder, 26a2dff..7d077ed; 61 of 65 planned paths changed (the four unchanged are listed in M5). R1 itself changed 11 non-context files (cbf9e01..252e56e).
- Local check passed at 252e56e, bound to this code tree (evidence/local-check-252e56e.json).
- CI at review: passed (evidence/ci-7d077ed.json).
- R1 targeted check: the profile full_check passed (evidence/targeted/R1-a1.json). The new ViewModel tests are in the app test target, which the full_check does not run; CI passed at this head.
- No QA records exist. S-28 has no frame for the back control; the repair reported that in its handoff.

## Mechanical Checks

| Check | Status | Notes |
| --- | --- | --- |
| M1 | pass | verified 252e56e, head 7d077ed (context commit only) |
| M2 | pass | local check bound to this tree |
| M3 | pass | every step checkpointed |
| M4 | pass | no out-of-scope path |
| M5 | advisory | four planned files unchanged; benign, as in the first review |
| M6 | advisory | Design/ helpers, preview support and one test file; unchanged since the first review and R1 added none |
| M7 | advisory | commands are profile test commands with filters; they prove their rows |
| M8 | pass | |
| M9 | pass | |

## Prior Findings

| ID | Source review | Status | Evidence |
| --- | --- | --- | --- |
| F1 | reviews/impl-review-43aab9b.md | persists | Packages/RunReadyKit/Sources/Domain/Today/ResolveTodaySession.swift:14 |
| F2 | reviews/impl-review-43aab9b.md | resolved | Packages/RunReadyKit/Sources/Data/Persistence/TrainingPlanRecord.swift:20 |

## Feedback Items

| ID | Status | Evidence |
| --- | --- | --- |
| FB1.1 | verified | RunReady/Features/Onboarding/OnboardingViewModel.swift:171 |
| FB1.2 | verified | RunReady/Features/Onboarding/OnboardingView.swift:30 |
| FB1.3 | verified | RunReady/Features/Week/WeekViewModel.swift:58 |
| FB1.4 | verified | RunReady/Features/Onboarding/OnboardingViewModel.swift:203 |
| FB1.5 | verified | RunReadyTests/DemoCompositionTests.swift:145 |
| FB1.6 | verified | Packages/RunReadyKit/Sources/Data/Persistence/TrainingPlanRecord.swift:38 |

## Findings

### F1 — Saved plan covers one week and never refreshes

- **Severity**: OBSERVATION
- **Impact**: LOW — after the sketched week ends, Today shows no session until the runner repeats onboarding.
- **Dimension**: Success Criteria
- **Location**: Packages/RunReadyKit/Sources/Domain/Today/ResolveTodaySession.swift:14
- **Carried from**: reviews/impl-review-43aab9b.md F1
- **Detail**: Unchanged by R1. The plan is sketched once from the save day. The snapshot excludes multi-week progression and RUN-11 owns schedule editing, so this is expected, but the merger should know. R1 makes it slightly more visible: a plan saved late in the week can hold no sessions and now shows as an empty saved week with its shortfall note (WeekViewModel.swift:79, WeekView.swift:67), which is accurate. No human decision names F1.
- **Fix**: None needed in this change.
- **Decision**: PENDING
