<!-- PLAN-REVIEW-REPORT -->
- **Plan**: context/changes/product-roadmap/plan.md
- **Plan sha256**: sha256:d99b3ac6dca1310adb1b1e9ec3a75a3ca4746a8cc5fdf7d32eec634c45594907
- **Plan revision**: 2
- **Review round**: r2
- **Requirements sha256**: sha256:f78e4fe9513056ce2c234b7bed23f089d228be99189825a4cba400489a1a18cd
- **Base**: 3a4cf337f424921a9c9ebb46f15bc70252050702
- **Previous review**: reviews/plan-review-r1.md
- **Attempt**: plan-review-plan-review-a2
- **Mode**: Deep
- **Date**: 2026-12-08
- **Verdict**: REVISE
- **Findings**: 0 critical 2 warnings 0 observations
- **Blocking**: F3, F7

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | PASS | P1 covers the Welcome action, Health access exclusion, complete recommendation and cited factor. P2 and P3 build the ready and incomplete Watch states. |
| Lean Execution | PASS | The phases reuse the decision core and stay within the frozen demo slice and its exclusions. |
| Architectural Fitness | PASS | P2 places the wire DTO in Data/Sync and gives the Watch cache and incoming application contexts one revision-ordered acceptance path. |
| Blind Spots | WARNING | The paired complete check lacks a starting state that proves a new phone publication reached the Watch (F3). |
| Plan Completeness | WARNING | The P2 entitlement change can pass verification against a stale generated project, and the entitlement output path is unspecified (F7). |

## Grounding

Grounding: 21/21 paths ✓, 14/14 symbols ✓, brief↔plan ✓

- Checked all 21 explicit file paths. Nine exist at the pinned base and 12 are planned additions. The iPhone constructor smoke test also calls `TodayView()` and is in scope if the initializer changes. The other existing callers are the iPhone app and its preview. `RunReadyTests/AppSmokeTests.swift:5`, `RunReady/RunReadyApp.swift:7`, `RunReady/Features/Today/TodayView.swift:11`.
- Grounded six decision symbols: `ComputeDailyRecommendation.callAsFunction`, `FixedClock`, `RecommendationInputs.plannedWorkout`, `DecisionPolicy.rulesDecision`, `RationaleTemplate.rules` and `CompletenessCheck.check`. The independent check confirmed that the iPhone can use the workout from the computation inputs because the result omits it. Removing only today's HRV produces the expected missing field when the baseline is sufficient. The rules fallback supplies the computed factors and cited text. `Packages/RunReadyKit/Sources/Domain/Recommendation/ComputeDailyRecommendation.swift:12`, `Packages/RunReadyKit/Sources/DemoData/FixedClock.swift:5`, `Packages/RunReadyKit/Sources/Domain/Recommendation/RecommendationInputs.swift:7`, `Packages/RunReadyKit/Sources/Domain/Recommendation/DailyRecommendation.swift:3`, `Packages/RunReadyKit/Sources/Domain/Recommendation/DecisionPolicy.swift:28`, `Packages/RunReadyKit/Sources/Domain/Recommendation/RationaleTemplate.swift:4`, `Packages/RunReadyKit/Sources/Domain/Readiness/CompletenessCheck.swift:23`.
- Grounded the other eight symbols and commands: the SDK's `WCSession.updateApplicationContext` and `WCSession.receivedApplicationContext`, the iOS and Watch `xcodebuild` schemes, `xcodegen`, `xcrun swift test`, the Java-configured `maestro test` command, and `simctl install`. Simulator inventory confirms the P1 iPhone and the P3 Pro Max and Series 12 pair. With the planned JDK, Maestro reaches the test command help. The planned flows still require implementation.
- Independent grounding confirmed the phone already embeds the Watch target and links all three products. The Watch currently links Domain only. The scoped target wiring can add Data. The base has no WatchConnectivity bridge, app-group cache, Swift Dependencies override or Health authorization seam. The current Maestro flow and Watch smoke test exercise title visibility. `project.yml:33`, `project.yml:41`, `project.yml:52`, `project.yml:75`, `Packages/RunReadyKit/Package.swift:12`, `.maestro/flows/launch.yaml:3`, `RunReadyWatchUITests/WatchSmokeUITests.swift:5`.
- The brief matches all three phases and the frozen scope. The M-1/S-1 override is recorded, and its merge commit is an ancestor of the pinned base. `context/changes/product-roadmap/plan-brief.md:25`, `context/changes/product-roadmap/approvals/001-requirements.json:26`.

## Mechanical Checks

| Check | Status | Evidence |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation passed. |
| M2 | pass | The frozen requirements mark no criterion (UI). |
| M3 | pass | Automated mapping commands occur in the corresponding step. |
| M4 | pass | Manual mappings occur in the corresponding step. |
| M5 | pass | Every explicit File path is inside scope. The unlisted entitlement output is covered in F7. |
| M6 | pass | Step IDs are stable against plan-history/plan-r1.md. |
| M7 | pass | Roadmap, milestone and slice pins match the snapshot. |
| M8 | pass | Automated verification and pending progress rows are present. F7 covers whether P2 builds its entitlement change. |
| M9 | pass | The brief exists and matches the plan. |
| M10 | pass | All four snapshot exclusions are carried into the plan. |
| M11 | pass | Existing paths are at the base. Missing paths are intended additions. |

## UI QA States

No ui-qa rows.

## Prior Findings

| ID | Source round | Status | Evidence |
| --- | --- | --- | --- |
| F1 | r1 | resolved | P1 requires the production Welcome demo action to transition with zero recorded Health requests and separately checks prompt absence on a clean simulator. `context/changes/product-roadmap/plan.md:41`, `context/changes/product-roadmap/plan.md:54`. |
| F2 | r1 | resolved | P2 places the DTO in Data/Sync, defines app-group restore and revision ordering, and tests both arrival orders and cache reopen. P3 covers Watch relaunch without a new phone publication. F7 covers verification of the new entitlement wiring. `context/changes/product-roadmap/plan.md:65`, `context/changes/product-roadmap/plan.md:87`. |
| F3 | r1 | persists | P3 adds current-build installation, named fixtures and expected missing HRV. It still needs a defined clean start to prove the complete snapshot was delivered in the current run. `context/changes/product-roadmap/plan.md:87`. |
| F4 | r1 | resolved | The mapped command and P1 check set Homebrew OpenJDK 21 through JAVA_HOME, and the Maestro test command starts with that setting. `context/changes/product-roadmap/plan.md:42`, `context/changes/product-roadmap/plan.md:59`. |
| F5 | r1 | resolved | The plan names the separate scope decision at the first affected checkpoint for the manifest paths actually changed. `context/changes/product-roadmap/plan.md:33`, `context/changes/product-roadmap/plan.md:97`. |
| F6 | r1 | resolved | P1 renders up to three computed factor rows, P2 carries them, and P3 compares them. `context/changes/product-roadmap/plan.md:53`, `context/changes/product-roadmap/plan.md:65`, `context/changes/product-roadmap/plan.md:87`. |

## Findings

### F3 — A saved complete snapshot can satisfy the paired delivery check

- **Severity**: WARNING
- **Impact**: MEDIUM — The sole AC-4 delivery check can pass with a recommendation from an earlier run.
- **Dimension**: Blind Spots
- **Location**: P3, `context/changes/product-roadmap/plan.md:87`
- **AC**: AC-4
- **Carried from**: r1 F3
- **Detail**: P3 installs over an existing pair and opens the Watch after the phone launches the deterministic complete fixture. If the Watch has already accepted the same fixture, its restored values match the comparison even when this launch fails to send the complete snapshot. A subsequent successful incomplete publication can still pass AC-5. The cold Watch relaunch confirms retained content, so it cannot distinguish the two AC-4 cases.
- **Fix**: Start the paired proof with a fresh pair or explicitly reset both simulator apps' sync state together. Open Watch Today and check its waiting state before launching the phone's complete fixture. Observe the transition to the complete recommendation in this run and then keep both apps' data for the cold Watch and incomplete checks.
- **Decision**: PENDING

### F7 — P2 can checkpoint without building the new Watch entitlement

- **Severity**: WARNING
- **Impact**: MEDIUM — The checkpoint can pass before the Watch target is compiled and configured with the cache capability.
- **Dimension**: Plan Completeness
- **Location**: P2, `context/changes/product-roadmap/plan.md:66` and `context/changes/product-roadmap/plan.md:72`
- **AC**: AC-4, AC-5
- **Detail**: P2 changes the Watch app-group entitlement in project.yml, but its package check runs on macOS and its lone Xcode check uses the generated iPhone project from P1. The generated project is ignored and needs regeneration to see the entitlement. The base Watch target links Domain only, and the Watch Data link and regeneration are deferred to P3. The P2 checks can therefore pass without building the new Watch code as part of the target or including the entitlement. The plan also omits a path for the entitlement file generated by XcodeGen, so the checkpoint scope depends on an implementer choice. `.gitignore:3`, `project.yml:41`, `project.yml:52`, `project.yml:82`.
- **Fix**: Put the entitlement and Watch Data link in the same phase. Name project.yml and the exact entitlement output path in that phase, classify the output where needed, and regenerate and build the Watch target in its automated verification. P2 can keep the portable codec and cache checks if project wiring moves to P3.
- **Decision**: PENDING
