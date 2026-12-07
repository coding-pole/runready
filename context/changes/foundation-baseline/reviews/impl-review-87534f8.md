<!-- IMPL-REVIEW-REPORT -->
- **Plan**: context/changes/foundation-baseline/plan.md
- **Plan sha256**: sha256:012a953fd66eb23874dfacb30a0cc9a1f17b71a662ed3a39148e90fa4e48f861
- **Head**: 87534f8ced7a1d7801221323789abdf898983369
- **Base**: 6146c22f8039317ed91e683e526394f1b83c55aa
- **Code tree**: sha256:2a6c5c71c0fc17ae34acd3a84d86edc38fd2efdfa022e2330a33972ba99be5c7
- **Snapshot**: sha256:89dbd4188aef5f619741f037254f756629b76739783a67149c173f9009f9513f
- **PR**: #1
- **Scope**: Full plan
- **Reviewed phases**: 1, 2, 3, 4, 5, 6, 7
- **Previous review**: reviews/impl-review-416726e.md
- **Attempt**: impl-review-impl-review-a2
- **Date**: 2026-12-03
- **Verdict**: NEEDS ATTENTION
- **Findings**: 0 critical 1 warnings 0 observations
- **Blocking**: F2

## Verdicts

| Dimension | Verdict | Basis |
| --- | --- | --- |
| Spec Conformance | PASS | AC-1–9 are implemented and have direct Domain assertions. AC-10 is structurally on-device with no network path in the decision implementation; AC-11 is covered with fixed-clock synthetic tests and no real model call. |
| Plan Adherence | PASS | P1–P7 planned files and intents are present; reviewed behaviors match the plan, including the live Foundation Models guard and timeout. |
| Scope Discipline | PASS | All 55 changed files are in the approved scope; no exclusions or unplanned paths were found. |
| Safety & Quality | WARNING | The generated explanation is passed through as recommendation rationale without enforcing the PRD's no-medical-advice guardrail; see F2. |
| Architecture | PASS | Domain logic remains Foundation-only; Foundation Models is isolated in Data and excluded on watchOS. |
| Standards & Patterns | PASS | No documented standards breach, sibling-pattern mismatch, or baseline smell requiring an observation was found. |
| Success Criteria | PASS | M1–M6 and M8–M9 pass. M7's advisory commands prove their rows; M8 now recognizes the repaired targeted evidence. |

## Evidence

- Reviewed diff: 55 files, 1,919 insertions and 5 deletions from base `6146c22` to head `87534f8`; code tree `sha256:2a6c5c71c0fc17ae34acd3a84d86edc38fd2efdfa022e2330a33972ba99be5c7`.
- CI at review: passed.
- AC-1 determinism and AC-2 baseline deviations are asserted in `Packages/RunReadyKit/Tests/DomainTests/ReadinessEvaluatorTests.swift` and `BaselineDeviationTests.swift`; AC-3 completeness and no model call are asserted in `DataCompletenessTests.swift` and `ComputeDailyRecommendationTests.swift`; AC-4/5 wellbeing and availability are asserted in `WellbeingAvailabilityTests.swift` and `ComputeDailyRecommendationTests.swift`.
- AC-6/7/9 valid and invalid citations, final suggestion, source and rationale are asserted in `Packages/RunReadyKit/Tests/DomainTests/DecisionPolicyTests.swift`. AC-8 fallback cases are asserted in `ComputeDailyRecommendationTests.swift` and the Foundation Models mapping is covered by Data tests.
- AC-10 source review: `Packages/RunReadyKit/Sources/Data/Decision/LiveFoundationModelsDecider.swift:28-46` uses `SystemLanguageModel.default`, checks availability before the call, and returns a mapped decision or fallback; no network client or request is introduced in the diff. The manual plan check 7.5 is complete by this review.
- AC-11 uses `Packages/RunReadyKit/Tests/DomainTests/TestClock.swift` and synthetic `RecoveryFixtures.swift`; the tests use fakes and do not call the live model.
- Local full package check passed at `6294907`, whose verified code tree matches this head. CI at review passed with no required checks configured. Targeted phase checks and linters passed; repair evidence includes `xcrun swift test --package-path Packages/RunReadyKit --filter '^DomainTests\.'` at `evidence/targeted/R1-a1.json:18-23`, which binds the affected automated rows under M8.
- Safety risk: `Packages/RunReadyKit/Sources/Data/Decision/AIDecisionOutput.swift:16` accepts arbitrary generated explanation text and `Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionPolicy.swift:30-34` passes it into the final rationale. The prompt's instruction not to give medical advice (`DecisionPromptBuilder.swift:9-11`) is not enforced on output. This conflicts with `context/changes/foundation-baseline/handoff/prd.md:121`.

## Mechanical Checks

| Check | Status | Notes |
| --- | --- | --- |
| M1 | pass | Verified code tree at `6294907` matches PR head `87534f8`. |
| M2 | pass | `evidence/local-check-6294907.json` records a passing full check on the matching tree. |
| M3 | pass | Checkpoints P1–P7 bind to the approved plan. |
| M4 | pass | Every changed path is inside approved scope. |
| M5 | pass | Every planned file path changed. |
| M6 | pass | No changed path is absent from the plan. |
| M7 | advisory | Agent-chosen test, lint, formatting and watchOS build commands prove their rows; the recorded logs show DomainTests/DataTests executing and passing. |
| M8 | pass | The repair's exact Domain test command is recognized for the automated AC-to-phase rows. |
| M9 | pass | Behavior changes include tests. |

## Prior Findings

| ID | Source review | Status | Evidence |
| --- | --- | --- | --- |
| F1 | reviews/impl-review-416726e.md | resolved | `evidence/targeted/R1-a1.json:18-23` records the exact Domain test command as passed; current inspection reports M8 pass. |

## Findings

### F2 — Generated explanation can violate the no-medical-advice guardrail
- **Severity**: WARNING
- **Impact**: HIGH — a model-generated health explanation can reach the recommendation rationale without being checked against the PRD guardrail.
- **Dimension**: Safety & Quality
- **Location**: Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionPolicy.swift:30-34
- **Detail**: `AIDecisionOutput.explanation` is an unconstrained `String` (`Packages/RunReadyKit/Sources/Data/Decision/AIDecisionOutput.swift:16`) and is passed directly to `RationaleTemplate.ai`. The prompt requests no medical advice (`Packages/RunReadyKit/Sources/Data/Decision/DecisionPromptBuilder.swift:9-11`), but the generated output is not validated or replaced if it contains medical advice. The PRD says recommendations are experimental and not medical advice (`context/changes/foundation-baseline/handoff/prd.md:121`).
- **Fix**: Validate or replace model-generated explanation text with a safe template before adding it to the final rationale, while retaining the validated cited-factor names.
- **Decision**: PENDING
