# Plan brief: apply the approved design to Welcome, Health access and Today

> Full plan: `plan.md` (plan_revision 4, ticket linear:RUN-18, base `8bdd27e`)

## What & Why

Welcome, Health access and Today still use system styling. The design was approved (frames S-01, S-02, S-07 to S-14, S-20 to S-24, light and dark). This change makes those screens match it, using the one shared design set in `RunReady/Design/` that RUN-10 already created. It extends that set and creates no second one. Complexity: MEDIUM. The work is mostly SwiftUI and view-model copy in three screens, but it touches Today's state presentation and needs run-time paths so each state can be seen.

## Starting Point

- Already done by RUN-10: tokens for `go` and `neutral`, type, button, choice, notice, demo badge, and the neutral Today states (unscheduled, no plan, failed). The ticket text predates this.
- Missing: themes `easy` and `rest`, radius `pill`, card, chip, background shapes, the theme chosen from the suggestion, the restyle of Welcome, Health access and the ready, loading, incomplete and Health guidance Today states.
- Today's theme must follow `Suggestion`, never `ReadinessCategory`: the model can answer Rest while the category is High (`DecisionPolicy.swift:21-31`).

## Desired End State

Every listed state matches its frame in light and dark, with colours only from the shared tokens, category and suggestion as text, the recommendation and rationale fully visible at the largest text size, the existing accessibility identifiers unchanged, and the Demo badge and disclaimer still shown.

## Key Decisions Made

| Decision | Choice | Source |
| --- | --- | --- |
| Reuse the existing set | Extend `RunReady/Design/`; no second token or component set | Code |
| Theme mapping | One `DesignTheme.init(suggestion:)`; the view model sets it; every non-ready state is `neutral` | Code, README |
| Shapes | SwiftUI shapes transcribed from `context/design/screens/build.py:5-8` | Code |
| Layout | `QuietTodayContent` for unscheduled, no plan, failed, Health guidance; new `RecommendationTodayContent` for loading, incomplete, ready | Code |
| No pinned bars | Content and main button scroll together at least at screen height | Code, AC-6 |
| Reaching states | Two Demo fixtures (`healthGuidance`, `notEnoughHistory`) and one launch argument `-healthAccess`; S-14 only through its Xcode preview | Code (no ledger question needed) |
| Copy | Frame copy is applied, including the workout format "Easy run, 30 min", the live disclaimer "Experimental guidance, not medical advice." (Demo: "Experimental guidance from synthetic data, not medical advice.") and the S-23 typographic apostrophe. The only accepted difference is the suggestion line kept for AC-4. `RationaleTemplate` stays | Frames, README |
| Incomplete data | S-11 when a today input is missing, S-24 when only history is missing; never worded as poor recovery | NFR-2 |
| Size limit | `TodayViewModel` is near the SwiftLint type-body limit (217 of 250 lines), so P2 moves display structs and copy helpers into `TodayViewModel+Display.swift` (review F1) | Review r1 |
| Tests | New suites declare `@Suite struct X {}` so `-only-testing` can match them; each UI phase also runs the full app test command | Lesson of the repository |

No ledger question was asked (none was open for planning).

## Scope

Allowed: `RunReady/Design/**`, the Welcome, HealthAccess and Today feature folders, `A11yID.swift`, `LaunchConfiguration.swift`, `DemoDependencies.swift`, `RunReadyApp.swift`, `Packages/RunReadyKit/Sources/DemoData/**`, `Packages/RunReadyKit/Tests/DemoDataTests/**`, `RunReadyTests/**`, `.maestro/**`. Prohibited: Domain and Data sources, the Watch, Week, Onboarding, Launch, Navigation, `project.yml`, `context/design/**`. Nothing needs approval.

Not in scope: onboarding, Week, rating screens, logic or `RationaleTemplate` changes, the Watch, new navigation (S-14's "Plan my week" button), the app icon, motion other than the button press.

## Phases at a Glance

| Step | Skill | What it delivers |
| --- | --- | --- |
| P1 | implement | Welcome (S-01) and Health access (S-02, S-21 to S-23) restyle, the card, the synthetic Health access repository with `-healthAccess`, copy and identifier tests |
| P2 | implement | Themes `easy` and `rest`, chip, shapes, theme from the suggestion, Today ready, loading, incomplete and Health guidance restyle, two Demo fixtures, view-model and fixture tests |
| P3 | implement | Maestro regression flows with the new copy, capture flows (each waits for a state-specific element), and fixes for four defects the captures found: double load at launch, cut explanation text, over-wide chip, header date at accessibility sizes |

## Open Risks & Assumptions

- Frame gaps (listed in the plan): S-13 shows a retry button the app lacks (added, reload only); S-14's button is not built; the suggestion line is the one accepted copy difference; S-14 has no run-time path, so its evidence is an Xcode preview.
- Revision 4 (after a needs-replan from P3): P1 and P2 are unchanged and keep their checkpoints. The double load at launch is read from the code (task plus scenePhase refresh), and the implementer must confirm it at run time. Accepted under AC-6: a single long word wider than the card may break at the largest size; three Missing chips in S-24; suggestion line and Demo badge in dark captures.
- The native tab bar keeps the neutral tint over purple, orange and teal screens. P3 checks legibility; a change would be a follow-up.
- Display type at the largest size may need `minimumScaleFactor` on the headline; AC-6 is verified by screenshots, not by a test.
- Assumption to check in plan review: the new launch argument and fixtures are compiled in all configurations, like `-demoMode`. They use synthetic data only (NFR-1).

## Success Criteria (Summary)

- Automated: theme mapping including the Rest-answer-on-High-readiness case (AC-3), completeness states without a category (AC-5), the full app test command plus pinned identifiers and Maestro flows (AC-7), the colour guard, lint and format.
- Manual with screenshots from the capture flows, in light and dark: AC-1 (every state against its frame), AC-2 (colour guard and token values), AC-4 (category and suggestion are text), AC-6 (largest text size), AC-8 (Demo badge and disclaimer).
