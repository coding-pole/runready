<!-- PLAN-REVIEW-REPORT -->
- **Plan**: context/changes/product-roadmap/plan.md
- **Plan sha256**: sha256:015e33b1cc55e4db395bec51a17d78d1d138163e2748d5645e32b528da689aa8
- **Plan revision**: 1
- **Review round**: r1
- **Requirements sha256**: sha256:f78e4fe9513056ce2c234b7bed23f089d228be99189825a4cba400489a1a18cd
- **Base**: 3a4cf337f424921a9c9ebb46f15bc70252050702
- **Previous review**: none
- **Attempt**: plan-review-plan-review-a1
- **Mode**: Deep
- **Date**: 2026-12-08
- **Verdict**: REVISE
- **Findings**: 0 critical 4 warnings 2 observations
- **Blocking**: F1, F2, F3, F4

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | WARNING | The decision core supports the mapped recommendation states. The P1 check can pass without proving the no-request part of AC-1 (F1). |
| Lean Execution | PASS | The phases stay within the frozen demo slice and reuse the decision core. Apple Health, ratings, plan generation and Settings remain outside the scope. |
| Architectural Fitness | WARNING | Data owns the transport and both app targets supply presentation. The DTO path and restore contract need to align with D-9 (F2). |
| Blind Spots | WARNING | The sole paired proof of AC-4 and AC-5 needs explicit installation, launch and expected-result steps (F3). |
| Plan Completeness | WARNING | AC-1 through AC-3 map to a Maestro command that fails to start in the current shell without a JDK setting (F4). The separate manifest scope approval is expected (F5). |

## Grounding

Grounding: 20/20 paths ✓, 11/12 symbols ✓, brief↔plan ✓

- Inspected all 20 distinct explicit file paths. Nine exist at the base, including both app entry points, both Today views, the package and project manifests, A11yID, the Maestro flow and the Watch smoke test. The other eleven are intended additions. `RunReadyTests/AppSmokeTests.swift:5` also constructs `TodayView()` directly. Its caller is inside the existing P1 scope if the initializer changes.
- The twelve symbol and command checks covered `ComputeDailyRecommendation.callAsFunction`, `FixedClock`, `DecisionPolicy.rulesDecision`, `RecommendationInputs.plannedWorkout`, `WCSession.updateApplicationContext`, `WCSession.receivedApplicationContext`, the `RunReady` and `RunReadyWatch` schemes, `xcodegen`, `xcrun swift test`, the paired simulator destination, and the planned `maestro test` invocation. The last check requires the environment setup in F4. The configured phone and Watch scheme destinations exist, and simulator inventory shows the specified Pro Max and Series 12 pair.
- The independent deep verification confirmed that the clock, decider and inputs enter the existing use case, incomplete data bypasses the decider, and an unavailable demo decider produces the rules rationale from computed factors. Both display surfaces can use the same workout from the computation inputs because the result omits the workout. `Packages/RunReadyKit/Sources/Domain/Recommendation/ComputeDailyRecommendation.swift:7`, `Packages/RunReadyKit/Sources/DemoData/FixedClock.swift:5`, `Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionPolicy.swift:28`, `Packages/RunReadyKit/Sources/Domain/Recommendation/RationaleTemplate.swift:4`, `Packages/RunReadyKit/Sources/Domain/Recommendation/RecommendationInputs.swift:7`, `Packages/RunReadyKit/Sources/Domain/Recommendation/DailyRecommendation.swift:3`.
- The dependency sweep found no existing Watch transport or dependency override pattern. Data and DemoData each depend on Domain, the phone links all three products, and the paired Watch currently links Domain only. The existing iPhone scheme embeds the Watch target and both apps' identifiers agree. `Packages/RunReadyKit/Package.swift:12`, `project.yml:33`, `project.yml:41`, `project.yml:75`. The current launch smoke checks assert Today title IDs. `.maestro/flows/launch.yaml:3`, `RunReadyWatchUITests/WatchSmokeUITests.swift:5`.
- The brief matches all three phases and the scope. The requirements approval records the override for M-1/S-1, and its merge commit is an ancestor of the pinned base. `context/changes/product-roadmap/approvals/001-requirements.json:26`, `context/changes/product-roadmap/plan-brief.md:29`.

## Mechanical Checks

| Check | Status | Evidence |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation passed. |
| M2 | pass | No AC is marked (UI) in the frozen requirements. |
| M3 | pass | Automated mapping commands occur in the corresponding step. |
| M4 | pass | Manual mappings occur in the corresponding step. |
| M5 | pass | Every explicit file path is covered by the scope. |
| M6 | skipped | First review round. |
| M7 | pass | Roadmap, milestone and slice pins match the handoff. |
| M8 | pass | The mechanical step check passed. The Maestro runtime prerequisite surfaced during command grounding (F4). |
| M9 | pass | The brief exists and matches the plan. |
| M10 | pass | All four snapshot exclusions are carried into the plan. |
| M11 | pass | Existing paths are at the base. Missing paths are intended additions. |

## UI QA States

No ui-qa rows.

## Prior Findings

None — first review round.

## Findings

### F1 — The Welcome check can pass after an Apple Health request

- **Severity**: WARNING
- **Impact**: MEDIUM — The proposed evidence can miss a regression in the entry flow.
- **Dimension**: End-State Alignment
- **Location**: P1, `context/changes/product-roadmap/plan.md:41` and `context/changes/product-roadmap/plan.md:54`
- **AC**: AC-1
- **Detail**: AC-1 prohibits an Apple Health access request when the runner chooses Demo Mode. The P1 contract only fails if the prompt obstructs entry. A request on a simulator with an earlier authorization decision or a request that surfaces after the Today assertions can satisfy that check. The existing flow establishes no permission precondition. `.maestro/flows/launch.yaml:3`.
- **Fix**: Specify that the Welcome demo action cannot invoke the Health authorization path. Require a simulator with no prior RunReady Health permission decision and explicitly check for absence of the system prompt during the transition and on arrival, alongside the existing label and fixture assertions.
- **Decision**: PENDING

### F2 — Watch startup lacks a defined source of truth for the last valid snapshot

- **Severity**: WARNING
- **Impact**: HIGH — An incompatible storage choice or an ordering race would require transport and receiver rework.
- **Dimension**: Architectural Fitness
- **Location**: P2 and P3, `context/changes/product-roadmap/plan.md:65` and `context/changes/product-roadmap/plan.md:78`
- **AC**: AC-4, AC-5
- **Detail**: D-9 specifies a Codable Watch cache in the app group and DTOs under Data/Sync. The plan scopes the DTO to Data/WatchSync, leaves the restore source open and does not specify how startup restore is ordered against live updates. The base Watch target has no app-group configuration. A stale complete value can overwrite the newer incomplete state if startup restore and delivery are applied independently. Codec tests and a fixture-injected launch smoke test can pass with that race. `context/foundation/architecture.md:77`, `project.yml:41`.
- **Fix**: Put the DTO in the architecture's Data/Sync path and align the scope. Specify the concrete restore source, where it is wired, and how the receiver serializes restore and live delivery so only a valid newer value replaces the current one. Record any deliberate cache design change explicitly. Verify that a cold Watch launch restores the last valid value without a new phone publication and that a valid incomplete snapshot supersedes a complete snapshot.
- **Decision**: PENDING

### F3 — The paired check lacks a repeatable installation and fixture sequence

- **Severity**: WARNING
- **Impact**: MEDIUM — The only real-delivery proof can use stale builds or fail before reaching the incomplete state.
- **Dimension**: Blind Spots
- **Location**: P3, `context/changes/product-roadmap/plan.md:83` and `context/changes/product-roadmap/plan.md:87`
- **AC**: AC-4, AC-5
- **Detail**: P1 installs on iPhone 18 Pro but the selected Watch is paired with iPhone 18 Pro Max. P3 runs a Watch-only test. The manual steps omit installation of the current companion build on the paired phone and the exact way to switch fixtures while keeping Watch state. The incomplete fixture's expected missing inputs are unspecified, so generic missing-data copy could be accepted. The architecture and P1 already supply a launch-argument convention that can make this deterministic. `context/changes/product-roadmap/plan.md:53`, `context/changes/product-roadmap/plan.md:58`, `context/foundation/architecture.md:27`.
- **Fix**: Identify how to install the current phone and Watch builds on the verified pair, name the complete and incomplete fixture arguments, and specify the phone relaunch sequence and expected missing fields. Preserve Watch state across the two runs and inspect the full Watch screen for the absence of the old category and suggestion.
- **Decision**: PENDING

### F4 — The planned Maestro command lacks the local Java runtime setup

- **Severity**: WARNING
- **Impact**: MEDIUM — The three mapped automated checks cannot start in the current runner shell as written.
- **Dimension**: Plan Completeness
- **Location**: P1, `context/changes/product-roadmap/plan.md:41` and `context/changes/product-roadmap/plan.md:59`
- **AC**: AC-1, AC-2, AC-3
- **Detail**: In the pinned worktree, `maestro test --help` exited 1 with “Unable to locate a Java Runtime.” With the installed Homebrew OpenJDK 21 selected through `JAVA_HOME`, the same subcommand reached its help output. The current plan assumes that finding Maestro on PATH is enough. Simulator execution still requires the implementation and installation in P1.
- **Fix**: Add the JDK prerequisite and a repeatable shell setup to the P1 check. Use the same runnable command in the mapping and the step.
- **Decision**: PENDING

### F5 — Manifest changes have a separate checkpoint approval

- **Severity**: OBSERVATION
- **Impact**: LOW — The plan already anticipates the approval. Naming the checkpoint boundary would make it easier to coordinate.
- **Dimension**: Plan Completeness
- **Location**: P1 and P3, `context/changes/product-roadmap/plan.md:33` and `context/changes/product-roadmap/plan.md:97`
- **Detail**: The manifests are intentionally under `requires_approval`. That classification pauses the implementation checkpoint for a separate, plan-bound scope extension even after plan approval. `.cp/harness/lib/commands/common.mjs:138`, `.cp/harness/lib/commands/steps.mjs:614`.
- **Fix**: Keep the chosen scope policy and state that the first affected checkpoint needs the separate runner decision for the manifest paths actually changed.
- **Decision**: PENDING

### F6 — The approved layouts show factor rows beyond the cited rationale

- **Severity**: OBSERVATION
- **Impact**: LOW — The explicit ACs can pass while the planned ready screens omit rows from the pinned design reference.
- **Dimension**: End-State Alignment
- **Location**: P1–P3, `context/changes/product-roadmap/plan.md:53`, `context/changes/product-roadmap/plan.md:65` and `context/changes/product-roadmap/plan.md:96`
- **Detail**: The plan says to use the agreed layouts and describes a snapshot with only the fields needed to reproduce the iPhone display. It names the rationale but leaves the top-ranked factor rows open. The phone and Watch layouts show those rows, and the excluded factor detail charts are a separate screen. `context/foundation/wireframes/wireframes.html:438`, `context/foundation/wireframes/wireframes.html:469`, `context/foundation/wireframes/wireframes.html:1001`.
- **Fix**: State whether this slice keeps the ready screens' inline factor rows. If kept, identify them in the P1 display and P2 snapshot contracts.
- **Decision**: PENDING
