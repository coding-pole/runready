---
change_id: foundation-baseline
prd_from: "sha256:735dff8e4943ff98364602d443405a3d3f92fe14a7ac946ad95f900a237a69bc"
prd_to_version: 2
adrs: ["discovery/adr/ADR-1-ai-decides-with-cited-rules-factors.md"]
---

# PRD change: the on-device AI decides, bounded by cited factors

## Summary

PRD v1 left open how the daily keep / reduce / rest suggestion is decided and how its rationale is kept honest (Open Questions 2 and 3). v2 records the shaped answer: rules compute the readiness category, factors and a suggested option; the on-device AI makes the final call and must name one of those factors; otherwise, or when the AI is unavailable, the rules' suggestion stands. Nothing leaves the device (D-1, D-2).

## Delta

- [modified] FR-009: the rationale must name at least one factor computed from the user's data (was: "a rationale"). (D-1)
- [modified] Business Logic: adds who decides: the on-device AI, from rules-computed factors, with a rules fallback (was: an open decision); the opening rule sentence is shortened to one sentence and now says the call names its factors, with the inputs moved to the next paragraph unchanged. (D-1, D-2)
- [modified] Open Questions 2 and 3: marked resolved by this revision. (D-1, D-2)
- [preserved] FR-008: readiness is a category with factors, not a 0-100 score. (D-1)
- [preserved] Non-Functional Requirements: health data stays on the device; missing data is never shown as poor recovery. (D-2)

## Decisions

- D-1 (Q-1, Q-2): the on-device AI makes the final call from rules-computed factors and must cite one; otherwise the rules' suggestion stands. Why: it keeps the operator's AI-decides intent while making every rationale traceable to real inputs.
- D-2 (Q-2): the decision runs on the device, so no health data leaves it and no consent flow is needed. Why: the privacy guardrail.

## ADR

- discovery/adr/ADR-1-ai-decides-with-cited-rules-factors.md
