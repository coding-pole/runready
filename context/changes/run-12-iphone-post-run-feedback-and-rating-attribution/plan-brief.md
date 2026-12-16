# Plan brief: iPhone post-run feedback and rating attribution

> Full plan: `plan.md` (plan_revision 2, ticket linear:RUN-12, base `9d10394`)

## What & Why

After a new run reaches Apple Health, Today asks once how it felt (Flying 5 to Wrecked 1), saves the score on the device with the Health workout ID and local completion day, and the next recommendation uses it through the rating rule `ReadinessEvaluator` already has. A completed scheduled run replaces the pre-run decision on Today and shows as done in Week. FR-010, FR-012, E-4; frames S-16, S-17, S-27, S-36 to S-39. Complexity: HIGH. It touches Domain, persistence, HealthKit background delivery, two view models, new views and Demo Mode.

## Starting Point

- The rating rule exists and is tested (`ReadinessEvaluator.swift:66-111`), but every input path passes `wellbeingRatings: []`.
- RUN-10's store (`RunReady.store`) holds only `TrainingPlanRecord`, unversioned. No TestFlight build exists.
- Today loads once at launch and again only after background, with a generation guard (`TodayViewModel.swift:79-115`).
- No background delivery or entitlement; Demo Mode runs on a fixed clock.

## Desired End State

One pending card per new run (today or yesterday, after the first sync), never for backfilled history; a saved score with ID and day; a failed save keeps the run pending (S-38); Later hides it until the next load; no prompt after rating, even after a relaunch; "Run done." states S-16, S-17, S-37; yesterday's card beside today's decision (S-36); the wellbeing chip names the rating used (S-27); Week marks done sessions; Demo can finish a run and advance a day.

## Key Decisions Made

| Decision | Choice | Source |
| --- | --- | --- |
| One ingestion path | `IngestCompletedRuns` runs first inside Today's existing `load()` (launch, foreground) and from the background observer; no new load trigger | Code (`TodayViewModel.swift:79-115`), lesson from RUN-18 |
| Dedup | The ledger inserts unknown IDs only, in one actor call, keyed by the Health workout ID | Requirements, code |
| Eligibility | First ingestion sets `detectionStart` and backfills 28 days as not ratable; later runs are ratable when they end after it and on today or yesterday | Requirements |
| Schema | New `@Model`s added to the existing store, no `VersionedSchema` yet (none required before TestFlight per AGENTS.md); a test opens a RUN-10-schema store | AGENTS.md, code |
| Ratings into the decision | New `AttachRecentRatings` adds ratings since yesterday to the assembled inputs (live and Demo); a read failure means no ratings (NFR-2); evaluator rule unchanged | Code, NFR-2 |
| Visible rating | `ReadinessFactor` gains an optional `wellbeing` rating; the chip reads "Yesterday felt heavy" | S-27, AC-9 |
| Completed state | New `FindCompletedRun`; on a scheduled day with a run completed today Today shows "Run done." and skips the recommendation | AC-11 |
| Every step builds | Each step lists all files it needs, including every exhaustive switch over a changed enum: `DomainError` (`TodayViewModel+Display.swift:78`) in P1, `DemoFixture` in P2, `TodayViewModel.State` (five switches, two views with a minimal arm) in P3; P1 also runs the app tests (F1, F10) | Code, rejection note |
| Card placement | The pending card shows on every loaded Today state; the completed state only replaces the decision on a scheduled day; a run completed before the first sync shows completed with no card (F2) | Rejection note |
| Overlapping recordings | One shared `RunOverlap` rule (same as training load) drops a second recording of one run at ingestion, also after the first was rated (F3) | Rejection note, code |
| Failures | Ingestion before the recommendation is accepted; any ledger, ingestion or pending-read failure gives no card and no factor, never an error (F5) | Rejection note, NFR-2 |
| "This week" | The plan week of the Week tab, shared through `WeekProgress`; Demo fixtures seed a three-session week and a next session so S-17 and S-37 are reachable (F4) | Rejection note |
| Completion day | The local day of the run's end when ingested; never recomputed (F9) | Rejection note |
| Review findings | F6: AC-12 uses two ledger instances on one file, overlapping, plus the sequential case; F7: AC-8 (Demo pair), AC-9, AC-10 run through `AttachRecentRatings`; F8: `LedgerStateRecord` has a unique key | Rejection note |
| RUN-11 seam | `CompletedRunSource` (completed runs between two days), used by Today and Week; Week editing not built | Ticket order |
| RUN-16 seam | Synthetic completion and date advance only in DemoData and `DemoDependencies`; the live composition imports no DemoData (checked in P3) | Ticket order |
| Background delivery | `HKObserverQuery` plus the background-delivery entitlement behind `WorkoutChangeMonitor`; the use case is tested with a fake, the device check is RUN-16 | Simulator limit |
| Rating card | Its own `RatingCardViewModel`, recreated on each load, so Later lasts until the next load | AGENTS.md, AC-4 |
| Demo controls | The Today Demo badge becomes a menu with "Finish a run" and "Next day" (no frame; reported) | Requirements |

No ledger question was needed: the code and the accepted documents settle each choice.

## Scope

Allowed: Domain, Data, DemoData sources and all package tests; Today and Week features; `RunReady/Design/**`; `RunReady/Composition/**`; `RunReadyApp.swift`; the entitlements file; `project.yml`; `RunReadyTests/**`; `.maestro/**`. Requires approval: `Package.swift` (not expected to change). Prohibited: the Watch, Onboarding, Welcome, Health access, Launch, Navigation, `Config/**`, `context/design/**`. No existing test may be removed or weakened; new tests go in new files with their own `@Suite struct`.

## Phases at a Glance

| Step | Skill | What it delivers |
| --- | --- | --- |
| P1 | tdd | Domain ledger types, ingestion with backfill and eligibility, rating save, ratings into inputs, wellbeing rating on the factor, completed session, week progress (AC-1, AC-2, AC-8, AC-10) |
| P2 | implement | SwiftData records in the existing store, live ledger, Health workout read, background observer, dependency keys, entitlement, Demo session and fixtures, store migration and concurrency tests (AC-5, AC-12) |
| P3 | implement | Ingestion in Today's load, completed state, rating card view model, wellbeing chip, Week done marks, Demo and live composition, view-model tests (AC-3, AC-4, AC-6, AC-7, AC-9, AC-11) |
| P4 | implement | Rating and completed views, Demo menu, previews, identifiers, Maestro Demo loop and captures compared with S-16, S-17, S-27, S-36 to S-39 in light, dark and the largest size; fixes what the run exposes |

## Open Risks & Assumptions

- Automatic migration of the unversioned RUN-10 store when entities are added is assumed; P2's test proves it, with a versioned-schema fallback in the same files.
- Two `ModelContainer`s on one store file (plan and ledger actors), as the code already does for the plan; P2 tests both, and two ledger instances, on one URL.
- Background delivery cannot be exercised in the simulator. Only its Domain contract is tested here; RUN-16 checks it on a device.
- No frame for the Demo menu; it reuses existing components.
- A pending run older than yesterday is no longer shown (eligibility rule), and ingestion errors are not logged (no `Logging` boundary yet).

## Success Criteria (Summary)

- Automated: Domain, Data and Demo package tests, the app test target with the new `TodayRatingTests`, `TodayIngestionTests` and `WeekCompletionTests`, Maestro flows, identifier, live-composition and no-deleted-test guards, lint and format in every phase.
- Manual: captures of S-16, S-17, S-27, S-36, S-37, S-38 in light and dark and S-39 at the largest size match their frames.
