---
change_id: product-roadmap
source_ref: "Prepare the product roadmap (milestones and slices) from the approved PRD"
source_revision: null
prd_revision: "sha256:b26d31916f9dd95e05bd78a142746821a9f85f11230bac504fc5855fde9aed8f"
roadmap_revision: "sha256:9cfc6651a90f359b118eab05eb87b3bd25aa5be0b1ebb2ce5f8062392324843d"
milestone: "M-1"
slice: "M-1/S-2"
adrs: ["context/changes/foundation-baseline/discovery/adr/ADR-1-ai-decides-with-cited-rules-factors.md"]
design_refs: ["context/foundation/wireframes/wireframes.html"]
dependencies:
  - { ref: "M-1/S-1", kind: blocks, satisfied: false, evidence: null }
---

# Show today's recommendation on iPhone and Apple Watch in Demo Mode

## Outcome

A runner can try RunReady with synthetic data and see today's planned workout and an explained training recommendation on iPhone and Apple Watch. This delivers DL-2, selected in shape decision D-1 (Q-1).

## Scope

- As a runner trying RunReady, I want to open Demo Mode from Welcome without granting Apple Health access, so that I can see what the app does with synthetic data (FR-014).
- As a runner using the iPhone Today screen, I want to see my readiness category, planned workout and a keep, reduce or rest suggestion with its rationale, so that I know what to do today and why (FR-008, FR-009, US-01).
- As a runner wearing an Apple Watch, I want to see the same daily recommendation on my wrist, so that I can check today's workout without opening my phone (FR-013).
- As a runner with incomplete recovery inputs, I want to see what is missing, so that I can distinguish insufficient data from poor recovery (FR-008, PRD Non-Functional Requirements).

## Exclusions

- Apple Health permission and ingestion, live workouts and external activity imports.
- Goal and availability interviews, weekly plan generation and availability edits.
- Post-workout rating prompts and cross-device rating sync.
- The full Demo Mode Settings experience, factor detail charts and recording the portfolio demo.

## Acceptance Criteria

- **AC-1** From Welcome, choosing “Try with demo data” opens iPhone Today with a visible Demo Mode label and synthetic inputs, without requesting Apple Health access.
- **AC-2** With complete synthetic inputs, iPhone Today shows today's planned workout, a named readiness category and the keep, reduce or rest suggestion produced by the decision core.
- **AC-3** The iPhone rationale names at least one factor computed from the synthetic inputs.
- **AC-4** On a paired Apple Watch, opening Today after the iPhone demo recommendation is available shows the same readiness category, planned workout, suggestion and rationale.
- **AC-5** With an incomplete synthetic input set, Today on both devices reports what is missing and omits the readiness category and training suggestion.

## Open Questions

- None.

## Notes

The decision core merged in PR #1 (merge commit `5d1124a76ff328f6b2eb43583ec37b38e3e6867b`). Its run predates roadmap selection. The pinned roadmap still lists M-1/S-1 as planned, so the requirements handoff needs the harness's dependency override.
