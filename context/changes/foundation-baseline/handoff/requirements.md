---
change_id: foundation-baseline
source_ref: "Bring the pre-harness PRD and tech stack under the cp harness and apply the architecture Q&A follow-ups"
source_revision: null
prd_revision: "sha256:b26d31916f9dd95e05bd78a142746821a9f85f11230bac504fc5855fde9aed8f"
roadmap_revision: null
milestone: null
slice: null
adrs: ["discovery/adr/ADR-1-ai-decides-with-cited-rules-factors.md"]
design_refs: []
dependencies: []
---

# Decision core: daily keep / reduce / rest recommendation

## Outcome

Given a runner's recovery signals, recent wellbeing ratings, availability and today's planned workout, the app can produce a daily recommendation: a readiness category, a keep / reduce / rest suggestion and a rationale that names the factors behind it. The on-device AI makes the final call within the PRD v2 rules, and the rules carry the decision whenever the AI is unavailable or answers without a valid factor (D-1, D-2, ADR-1). This change delivers the decision logic and its automated tests only (D-3).

## Scope

- As a runner, I want my recovery compared against my own baseline, so that the readiness category reflects what is normal for me, not a population average (PRD FR-008, Business Logic).
- As a runner, I want a keep / reduce / rest suggestion for today's planned workout with a rationale naming the factors behind it, so that I can trust and understand the call (PRD FR-009, D-1).
- As a runner, I want my recent wellbeing ratings and declared availability to influence the suggestion, so that subjective fatigue and life constraints count (PRD FR-012, FR-004).
- As a runner, I want a data-completeness message instead of a verdict when my data is insufficient, so that missing data is never mistaken for poor recovery (PRD NFR).
- As a runner without Apple Intelligence, I want a recommendation anyway, so that the app works on my device (D-1).

## Exclusions

- Any user interface: Today screen, Watch app and Demo Mode screens are later deliverables (D-3; shape DL-2).
- Reading real data from Apple Health, Strava or Garmin; this change works from supplied inputs (shape DL-3, DL-6).
- Capturing wellbeing ratings and syncing them between iPhone and Watch (shape DL-4).
- The onboarding and weekly interviews and the weekly plan sketch (shape DL-5).
- Persisting recommendations.
- Tuning the rules' thresholds against real-world data; this change uses documented, synthetic-tested thresholds.

## Acceptance Criteria

- **AC-1** For the same inputs and the same day, the rules produce the same readiness category, the same ranked factors and the same suggested option every time.
- **AC-2** Each readiness factor is computed from the deviation of a signal (HRV, resting heart rate, sleep, training load) from the user's own baseline over a recent window, and a signal inside the user's normal range is not reported as a negative factor.
- **AC-3** When the inputs are insufficient to establish a baseline or today's values, the result is a data-completeness outcome that lists what is missing, contains no readiness category and no rest/reduce suggestion, and the AI is not consulted.
- **AC-4** A low recent wellbeing rating moves the rules' suggestion toward reduce or rest compared with the same inputs without that rating, and appears as a named factor.
- **AC-5** When today is not an available training day under the declared availability, the suggestion is rest and the rationale says so.
- **AC-6** When the AI returns a suggestion that cites at least one factor the rules computed, that suggestion is the final one (any of keep / reduce / rest) and its rationale names the cited factor(s).
- **AC-7** When the AI returns a suggestion that cites no factor, or only factors the rules did not compute, the AI answer is discarded and the rules' suggestion is the final one, with a standard rationale naming the rules' top factors.
- **AC-8** When the AI is unavailable (unsupported device, Apple Intelligence off, model not ready) or fails, the rules' suggestion is the final one with a standard rationale, and no error reaches the user.
- **AC-9** Every final recommendation records whether it was decided by the rules or by the AI, and which factors it cites.
- **AC-10** The decision runs entirely on the device: producing a recommendation makes no network request.
- **AC-11** Every criterion above is covered by automated tests that use synthetic, deterministic inputs and a fixed date, and none of these tests calls the real on-device model.

## Open Questions

- None.

## Notes

- PRD v2 (this change) resolves PRD Open Questions 2 and 3; the PRD and this ticket are approved together.
- Shape deliverables DL-2 … DL-6 are candidates for later changes started with cp-new.
- The tech-stack revision (swift-dependencies, iOS/watchOS 27, Maestro, SwiftLint), the scaffold and onboarding follow on the greenfield entry route of this run.
