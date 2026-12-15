# Brief: onboarding creates a saved weekly plan (RUN-10)

> Full plan: context/changes/run-10-onboarding-creates-a-saved-weekly-plan/plan.md

## What & Why

A new runner answers goal, workouts per week and weekdays, reviews a one-week preview, and saves a plan that Today then uses (FR-001, FR-003, E-3). Today has no onboarding and no persisted plan, only a DEBUG placeholder session.

## Starting Point

`OnboardingProfile` validates answers but is unused. `PlannedWorkoutSource` is sync with a DEBUG-only source. There is no SwiftData, Week screen or tab navigation. Demo goes Welcome straight to Today.

## Desired End State

Interview (Demo and live) to preview to save to Today, with separate demo and live stores. Today shows the saved session on a scheduled day and a Week link plus the next session on an unscheduled day. A failed save keeps the answers.

## Key Decisions Made

| Decision | Choice | Source |
| --- | --- | --- |
| Sketch rule | Earliest eligible day, then greedy max distance, ties earlier; week from `firstWeekday`; shortfall shown, no past days | Requirements, Code |
| Persistence | SwiftData repository actor with a lazy container, `*Record` types in Data; DemoData in-memory actor | AGENTS.md, Code |
| Source | `PlannedWorkoutSource` becomes async and saved-plan backed; `ResolveTodaySession` classifies the day | Code |
| Week screen | Minimal read-only list, only as the link target (RUN-11 owns editing) | Assumption |
| Demo fixtures (F1) | Demo keeps fixture workouts through a demo `PlannedWorkoutSource`; the saved Demo plan drives only onboarding and Week; no seeded plan | Approver, review r1 |
| Demo store lifetime (F2) | The app root owns one demo repository per Demo session and passes it to every `withDependencies` factory; composition test saves via onboarding and reads via Today and Week | Approver |
| Relaunch (F3) | A launch gate ViewModel loads `trainingPlanRepository`; a returning live runner skips Welcome to Today; router stays dependency-free; tested | Approver |
| Evidence (F4, F5) | AC-5 mapped to `TodayViewModelTests` on a real saved-plan source and a temp store, with the P4 round trip; the P9 live-mode relaunch is optional and non-gating (F12); AC-8 mapped to a demo-save-then-live-load-is-nil test | Approver |
| Navigation (F6) | Minimal `DeepLink`, `-route` goes through `AppRouter.apply`; P8 stores native Today/Week tab selection in AppRouter | Approver |
| Stale week (F7) | Keep as is, RUN-11 scope | Approver |
| Container failure (F8) | Lazy container inside the actor, `PersistenceError` from load/save, unusable-URL test | Approver |
| Review r2 (F9, F10, F11) | `today-demo.yaml` launches with `-demoMode` and keeps fixture assertions; P2 adds the app build check; `LoadTodayRecommendation` is unchanged (async source feeds `inputs.plannedWorkout`) | Approver |
| Review r3 (F12) | AC-5 evidence is the automated checks; no Demo relaunch in Maestro; `onboarding-demo.yaml` asserts preview sessions and Week after save | Approver |
| Review r4 (F13-F16) | P5 builds only what compiles then (shared demo repository, Today factory, AC-8 test); onboarding factory and test extension in P6, Week factory, Week navigation and test extension in P8; P8 lists DemoDependencies, LiveDependencies and TodayView previews; a launch-gate load failure shows a failed state with retry and never routes to onboarding; row 9.3 keeps its checker-fixed title and the phase text (optional, non-gating) governs | Approver |
| Review r5 (F17) | P5 also updates WelcomeFlowTests:21 and TodayLiveStatesTests:90; the plan now carries a grep-based caller inventory per changed signature (P2-P8), and no-longer-needed P3 edits (LoadTodayRecommendationTests, DemoFixtureTests, TodayViewModel) were dropped | Approver |
| Review r6 (F18, F19) | P8 sets `plannedWorkoutSource` explicitly in the live helper, error factory and other Today setups; P4 declares public `LiveTrainingPlanRepository.init(storeURL:)`; plan has a dependency key audit and a public-reachability list | Approver |
| Review r7 (F20, F21) | P5-P8 run `xcodegen generate` first; `nextWorkout(after:)` and `hasPlan()` throw `PersistenceError`, `ResolveTodaySession` maps it to `DomainError.planLoadFailed`, Today shows `failed` never `noTrainingPlan`, tested | Approver |
| Review r8 (F22) | Main includes the approved design. P7 follows S-03–S-06 and S-28–S-30 with shared SwiftUI tokens. P8 uses S-12, S-14–S-15, S-25 and the read-only portions of S-18. Plan records launch, saving and Week frame gaps and checks light, dark and largest text sizes. | User, approved design |
| Ledger | No planning questions were needed (no Q-n) | Code |

## Scope

Allowed: Domain, Data persistence and dependencies, DemoData, package tests, `RunReady/**`, `RunReadyTests/**`, Maestro flows. Prohibited: Watch targets, Health and Decision code. `Package.swift`, `project.yml` need approval and are not expected to change.

## Phases at a Glance

- P1 tdd: PlanSketcher and templates.
- P2 tdd: TrainingPlanRepository, SaveOnboardingPlan.
- P3 tdd: async source, ResolveTodaySession (LoadTodayRecommendation unchanged).
- P4 tdd: SwiftData repository (lazy container, typed failures) and saved-plan source.
- P5 implement: Demo store, fixture workout source, Today factory wiring and AC-8 test.
- P6 implement: OnboardingViewModel.
- P7 implement: shared design tokens, onboarding frames, router, DeepLink and a retryable launch gate.
- P8 implement: Today plan states and the native read-only Week tab.
- P9 implement: Maestro flows, visual verification, format and lint.

## Open Risks & Assumptions

- Changing the source to async touches RUN-9 code and tests.
- After the saved week ends, Today shows no scheduled session until RUN-11.
- "Evenly" is a greedy reading, pinned by tests.
- Apple SDK 27 SwiftData container and transaction APIs must be checked against the pinned SDK when implementing.

## Success Criteria (Summary)

AC-3, AC-4 by sketch tests; AC-5 by `TodayViewModelTests` on a real saved-plan source (plus the P4 persistence round trip; an optional live relaunch check is non-gating); AC-1, AC-2, AC-7, AC-9 by OnboardingViewModel tests; AC-6 by Today tests; AC-8 by a test that saves via the demo repository and finds the live temp store empty. Full package tests, app tests, lint and format pass.
