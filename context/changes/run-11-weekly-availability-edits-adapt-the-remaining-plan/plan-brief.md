# Plan brief: weekly availability edits adapt the remaining plan

> Full plan: `plan.md` (plan_revision 2, ticket linear:RUN-11, base `20d1e04`)

## What & Why

The runner edits this week's run count and weekdays from Week or Today's new "Edit week" link, pauses the rest of the week, and answers or skips a check-in when a new week starts. Only today and later days without a completed run are replanned; completed and past days stay. FR-002, FR-004, US-01, E-3; frames S-18, S-19, S-26, S-31 to S-35. Complexity: HIGH. It touches the Domain plan model, the stored payload, three view models, the router, new views and Demo Mode.

## Starting Point

- The saved plan has no notion of its week: a plan from last week leaves Today on "no more runs this week" (`SavedPlanWorkoutSource.swift:9-11`).
- `PlanSketcher` is the only spreading and template code (`PlanSketcher.swift:6-38`); validation and its copy live in `OnboardingProfile` and `OnboardingViewModel`.
- The plan is a versioned JSON payload in one SwiftData record beside RUN-12's ledger (`TrainingPlanRecord.swift:11-48`, `PlanStore.swift:18-20`). No TestFlight build exists.
- Completed days come from RUN-12's `CompletedRunSource`, removed runs already excluded.

## Desired End State

Week with done marks, progress, shortfall, Edit week and Pause week (S-18, S-33, S-34); Edit week with onboarding validation (S-19, S-31, S-32); Today's Edit week link (S-26) and refresh after any save; a new week rebuilt from the previous availability with a check-in that can be answered or skipped (S-35); every state reachable from a Demo fixture.

## Key Decisions Made

| Decision | Choice | Source |
| --- | --- | --- |
| Week identity | `SavedTrainingPlan` gains defaulted `weekStart`, `isPaused`, `checkIn`; week = seven local days from `clock.calendar.firstWeekday`; legacy plans use the first session's week | Code (`PlanSketcher.swift:7-8`, `WeekProgress.swift:20-22`), Technical Notes |
| Replan | One `RemainingWeekPlanner` with the spreading rule and templates extracted from `PlanSketcher` unchanged; keeps sessions before today and on completed days; schedules `runs - done` on eligible days; the rest is the shortfall | Requirements, code |
| Done count | Distinct completed days in the week, scheduled or not (AC-2's "one of three") | AC-2 |
| Edits carry forward | Edit and check-in answers replace the profile, so Skip and the next rollover use them ("last week's answers", S-35); Pause is a flag that leaves the profile alone | Requirements, S-35, FR-002 |
| Rollover | `PrepareCurrentWeek` on Today and Week load: one jump to the current week from the previous availability, pending check-in; no write when already current | FR-002, code |
| Skipped vs unanswered | Same plan; pending opens the check-in again on the next load that week, skipped and answered do not | FR-002, S-35 |
| Failures | Saves are atomic and keep the old plan; edit and pause fail closed on a ledger read error; rollover counts no runs then | Code (`LiveTrainingPlanRepository.swift:25-39`) |
| Schema | Payload v2 (optional fields), reads v1; no SwiftData entity change, no `VersionedSchema`; a test opens a RUN-12-shaped store with plan and ledger intact | AGENTS.md, code |
| Today wiring | New `currentWeekSource` key with a `nil` test value (existing Today tests never set the plan repository); refresh through a root `planRevision` and `.onChange`, which does not fire at launch | Code (`TrainingPlanRepositoryKey.swift:6`, `TodayViewModel.swift:89-122`) |
| Navigation | `AppRouter.sheet` (`editWeek`, `weekCheckIn`) as full-screen covers; view models get closures, never the router | AGENTS.md |
| Demo | Four fixtures through `DemoSession.weekSeed`, so the pinned `seedPlan` test stays; the Demo calendar becomes Monday-first, as in the frames (no existing assertion reads it; keep Sunday-first and report if the app tests say otherwise) (F3) | Code (`DemoSessionTests.swift:113-118`, `WeekViewModelTests.swift:14`) |
| Demo on the saved plan | Once the Demo repository holds a plan, Today's session and the recommendation inputs' planned workout come from it; the fixture workout applies only while none exists, via optional `plans` on `DemoFixtureWorkoutSource` and `DemoRecoveryInputsRepository` (F1) | Code (`DemoDependencies.swift:18-21`, `DemoRecoveryInputsRepository.swift:30-33`) |
| Week total | Runs the runner asked for, never less than done; missed past sessions stay listed and do not raise it ("0 of 3"); paused shows its state, no shortfall (F2) | Review r1, code (`WeekProgress.swift:15-29`) |
| Rollover safety | Compare-and-save (`save(_:ifStoredIs:)`, default in a protocol extension, atomic in Live and Demo); on a changed plan it reloads (F4). Unreadable completed runs: show the new week unsaved, retry next load; edit, pause and skip fail closed (F5) | Review r1, code (`LiveTrainingPlanRepository.swift:25-39`) |
| Refresh | A rollover that wrote calls `onPlanChanged` from Today and Week, so the other tab reloads; the factories default it to a no-op so P3 builds alone (F6) | Review r1 |
| Frame differences kept | Week's RUN-10 shortfall copy (tested), no decision card in Week's today row, no S-14 "Plan my week", link shown on every plan state | Existing tests, scope |
| Every step builds | `DemoFixture` switches (`DemoRecoveryHistory.swift:53`, `DemoRecoveryInputsRepository.swift:19`) in P2; no `DomainError`, `TodayViewModel.State` or `WeekViewModel.State` case added | Lesson from RUN-18/RUN-12 |

No ledger question was needed: the code and the accepted documents settle each choice.

## Scope

Allowed: Domain, Data, DemoData and package tests; Today and Week features; `OnboardingViewModel.swift` (one visibility change); `AppRouter.swift`; Design, Composition, `RunReadyApp.swift`; `RunReadyTests/**`; `.maestro/**`. Requires approval: `Package.swift`, `project.yml` (neither expected to change). Prohibited: the Watch, other Onboarding views, Welcome, Health access, Launch, `DeepLink.swift`, entitlements, `Config/**`, `context/design/**`.

## Phases at a Glance

| Step | Skill | What it delivers |
| --- | --- | --- |
| P1 | tdd | Plan week, replan, pause, rollover, edit, skip, new progress count (AC-2, AC-8) |
| P2 | implement | Payload v2 reading v1, existing-store test, current-week key, four Demo fixtures (AC-3) |
| P3 | implement | Edit and check-in view model, Week actions and paused display, Today rollover, link and check-in trigger, router sheet, composition (AC-1, AC-4, AC-5, AC-6, AC-7, AC-9) |
| P4 | implement | Edit week view, Week buttons, Today link, app wiring, identifiers, previews, Maestro flows and captures in light, dark and the largest size; fixes what they expose |

## Open Risks & Assumptions

- A v2 payload cannot be read by a reverted build; acceptable before TestFlight (reinstall).
- With a Monday-first Demo calendar the week-shortfall fixture cannot arise by replanning (only Monday is past), so it stores its shortfall directly.
- Concurrent rollovers: the second compare-and-save writes nothing.

## Review r1 findings resolved

- F1: Demo Today and recommendation inputs follow the saved plan (D9); continuous Demo journey test in P3.
- F2: planned is the requested runs, never less than done; tests in P1 and P3.
- F3: Demo calendar Monday-first in P2, with a fallback if an existing assertion would change.
- F4: compare-and-save in P1 (Domain, default), P2 (atomic overrides); tests in both.
- F5: unsaved new week and retry; edit, pause and skip fail closed; test in P1.
- F6: `onPlanChanged` from Today and Week; defaults in P3, wiring in P4.

## Success Criteria (Summary)

- Automated: Domain, Data and Demo package tests; app tests including `WeekAvailabilityTests`, `EditWeekViewModelTests`, `WeekCheckInTests`, `TodayWeekRefreshTests`; Maestro flows; identifier, live-composition and no-deleted-test guards; lint and format in every phase.
- Manual: captures of S-18, S-19, S-26, S-31 to S-35 in light and dark, and S-18, S-19, S-35 at the largest size, match their frames apart from the listed differences.
