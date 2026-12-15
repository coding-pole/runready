<!-- IMPL-REVIEW-REPORT -->
# Implementation review: run-10-onboarding-creates-a-saved-weekly-plan

- **Plan**: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md
- **Plan sha256**: sha256:3e22315095e6556429c6b5f69d0f0533f891b62459453d48db7c55bc8b9d2473
- **Head**: 43aab9be43ed2f4c498e9cd2a6ed393fe0123c9f
- **Base**: 26a2dff40869c85576034bec597101a8fa476250
- **Code tree**: sha256:81ae59f6bad66039398a7ab495326c1e0851c0723734c8a09de931ee3c8588b2
- **Snapshot**: sha256:29b9895435136417bb258df833ca18d2394039e06a5e9e5f666e73e68cb09570
- **PR**: #6
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4, 5, 6, 7, 8, 9
- **Previous review**: none
- **Attempt**: impl-review-impl-review-a1
- **Date**: 2026-12-15
- **Verdict**: APPROVED
- **Findings**: 0 critical 0 warnings 2 observations
- **Blocking**: none

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-1 to AC-9 implemented. Sketch picks the first eligible day then the farthest, so Mon/Wed/Fri with two runs gives Mon and Fri (Packages/RunReadyKit/Sources/Domain/Plan/PlanSketcher.swift:16); minutes follow AC-4 (PlanSketcher.swift:32). |
| Plan Adherence | PASS | All nine steps checkpointed; M5 gaps are files that needed no change. |
| Scope Discipline | PASS | M4 passes; no HealthKit, Strava or network additions. |
| Safety & Quality | PASS | Save is transactional with rollback (LiveTrainingPlanRepository.swift:30); a failed load never overwrites a stored plan (LaunchGateViewModel.swift). |
| Architecture | PASS | Domain imports Foundation only; SwiftData stays in Data/Persistence behind TrainingPlanRepository. |
| Standards & Patterns | PASS | Typed throws, AppClock, DependencyKeys and a ViewModel per view are followed. |
| Success Criteria | PASS | Local check and CI passed at this code tree. |

## Evidence

- Diff: 85 files, 26a2dff..43aab9b; plan files 29/33 changed
- Local check passed at d780209, bound to this code tree (evidence/local-check-d780209.json).
- CI at review: passed (evidence/ci-43aab9b.json).
- Targeted checks P1 to P9 passed; no QA records exist.
- AC-1 to AC-9 have tests in PlanSketcherTests, SaveOnboardingPlanTests, ResolveTodaySessionTests, TrainingPlanRepositoryTests, DemoTrainingPlanRepositoryTests and OnboardingViewModelTests.

## Mechanical Checks

| Check | Status | Notes |
| --- | --- | --- |
| M1 | pass | verified d780209, head 43aab9b |
| M2 | pass | local check bound to this tree |
| M3 | pass | every step checkpointed |
| M4 | pass | no out-of-scope path |
| M5 | advisory | four planned files unchanged; judged benign (already compatible) |
| M6 | advisory | extra Design/ helpers and preview support files serve the plan's screens; judged acceptable |
| M7 | advisory | agent-chosen commands are the profile's test commands with filters; they prove their rows |
| M8 | pass | |
| M9 | pass | |

## Prior Findings

None. This is the first review.

## Findings

### F1 — Saved plan covers one week and never refreshes

- **Severity**: OBSERVATION
- **Impact**: LOW — after the sketched week ends, Today shows no session until the runner repeats onboarding.
- **Dimension**: Success Criteria
- **Location**: Packages/RunReadyKit/Sources/Domain/Today/ResolveTodaySession.swift:14
- **Detail**: The plan is sketched once from the save day. The snapshot excludes multi-week progression and RUN-11 owns schedule editing, so this is expected, but the merger should know.
- **Fix**: None needed in this change.
- **Decision**: PENDING

### F2 — Plan payload is an unversioned JSON blob

- **Severity**: OBSERVATION
- **Impact**: LOW — a later change to the payload shape has no version field to migrate from.
- **Dimension**: Architecture
- **Location**: Packages/RunReadyKit/Sources/Data/Persistence/TrainingPlanRecord.swift:11
- **Detail**: `TrainingPlanRecord` stores one `Data` payload and `PlanPayload` has no schema version. AGENTS.md asks for a VersionedSchema once TestFlight builds exist, so add a version before then.
- **Fix**: Add a version field or VersionedSchema in the change that first alters the payload.
- **Decision**: PENDING
