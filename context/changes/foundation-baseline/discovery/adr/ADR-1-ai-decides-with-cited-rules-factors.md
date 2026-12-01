---
adr: 1
change_id: foundation-baseline
status: proposed
decided_in: Q-2
date: 2026-12-01
hard_to_reverse: "The decision contract shapes the Domain model, the recommendation data the Watch receives, and every test fixture; switching to rules-only or unbounded AI later rewrites the recommendation core."
surprising: "A reader of architecture.md D-7 (rules decide, AI adjusts one step) or of the original idea pitch (rules decide, AI narrates) will not expect the AI to be allowed to pick any of the three suggestions."
trade_off: "Rules decide with AI adjusting at most one step (more predictable, weaker AI role); rules only with AI narrating (simplest, drops the AI-decides goal); unbounded AI judgement (rationale cannot be guaranteed to match inputs). Chosen: AI decides any option, but only with a cited rules factor and a rules fallback."
---

# ADR-1: On-device AI makes the daily decision, bounded by cited rules factors

## Decision

Deterministic rules compute the readiness category, ranked factors and a suggested option against the user's own baseline. The on-device AI (Apple Foundation Models) makes the final keep/reduce/rest call and must cite at least one of those factors; an uncited or invalid answer is discarded and the rules suggestion is used, as it is when the AI is unavailable. No health data leaves the device. This keeps the user's 'AI decides' intent (Q-1) while making the rationale traceable to real inputs (PRD Open Question 3).

## Considered options

Rules decide, AI adjusts by one step; rules only, AI narrates; unbounded AI decision; cloud LLM (excluded by the privacy guardrail).

## Consequences

Non-deterministic final suggestion on Apple Intelligence devices; tests cover the rules, the citation check and the fallback deterministically and never call the real model. architecture.md D-7 and AGENTS.md must be updated to match. PRD v2 resolves Open Questions 2 and 3.
