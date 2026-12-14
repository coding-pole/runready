---
requirements_sha256: "sha256:f78e4fe9513056ce2c234b7bed23f089d228be99189825a4cba400489a1a18cd"
base_sha: "3a4cf337f424921a9c9ebb46f15bc70252050702"
research_sha256: null
roadmap_sha256: "sha256:9cfc6651a90f359b118eab05eb87b3bd25aa5be0b1ebb2ce5f8062392324843d"
milestone: "M-1"
slice: "M-1/S-2"
plan_revision: 3
---

# Demo Mode walking skeleton

## Overview

Welcome opens a synthetic-data Today experience on iPhone. The iPhone computes the result and sends the same presentation values to the paired Watch.

## Current State Analysis

The current entry points instantiate placeholder Today views (RunReady/RunReadyApp.swift:4, RunReadyWatch/RunReadyWatchApp.swift:4). The existing decision use case takes explicit inputs, a clock and a decider (Packages/RunReadyKit/Sources/Domain/Recommendation/ComputeDailyRecommendation.swift:3).

## Desired End State

Both devices show the same recommendation or missing-input message from the iPhone's demo run.

## Implementation Approach

Build the phone flow first, then the transport and Watch receiver. Use the existing decision core throughout.

## Scope

```yaml
allowed: ["Packages/RunReadyKit/Sources/DemoData/**", "Packages/RunReadyKit/Sources/Data/DependencyKeys/**", "Packages/RunReadyKit/Sources/Data/Sync/**", "Packages/RunReadyKit/Sources/Domain/WatchSync/**", "Packages/RunReadyKit/Tests/DataTests/WatchSnapshotTests.swift", "RunReady/RunReadyApp.swift", "RunReady/Composition/**", "RunReady/Navigation/**", "RunReady/Features/Welcome/**", "RunReady/Features/Today/**", "RunReadyWatch/RunReadyWatchApp.swift", "RunReadyWatch/Composition/**", "RunReadyWatch/Features/Today/**", "RunReadyTests/**", "RunReadyWatchUITests/WatchSmokeUITests.swift", ".maestro/flows/launch.yaml"]
requires_approval: ["project.yml", "RunReadyWatch/RunReadyWatch.entitlements", "Packages/RunReadyKit/Package.swift", "Packages/RunReadyKit/Package.resolved"]
prohibited: ["Packages/RunReadyKit/Sources/Domain/Readiness/**", "Packages/RunReadyKit/Sources/Domain/Recommendation/**", "Packages/RunReadyKit/Sources/Data/Decision/**", "Config/**"]
```

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P1 | automated: `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | A Welcome-action test reaches demo configuration and records zero Health authorization requests. Maestro checks the visible entry separately. |
| AC-2 | P1 | automated: `JAVA_HOME="$(brew --prefix openjdk@21)/libexec/openjdk.jdk/Contents/Home" maestro test .maestro/flows/launch.yaml` | The complete fixture renders the expected workout, named category and suggestion |
| AC-3 | P1 | automated: `JAVA_HOME="$(brew --prefix openjdk@21)/libexec/openjdk.jdk/Contents/Home" maestro test .maestro/flows/launch.yaml` | The rationale includes the fixture's expected computed factor |
| AC-4 | P3 | manual: Compare phone and Watch after the phone publishes the complete demo recommendation | The paired Watch shows the same category, workout, suggestion and rationale |
| AC-5 | P3 | manual: Launch the paired demo with incomplete inputs and inspect both screens | Both list the missing inputs and omit the category and suggestion |

## Phase 1: Open Demo Mode and show the iPhone recommendation

Skill: implement

- **File** Packages/RunReadyKit/Package.swift and project.yml. **Intent** Wire the architecture's Swift Dependencies library into the Data and presentation edges. **Contract** Use a single compatible SPM version across both graphs and regenerate the project with XcodeGen. Domain stays Foundation-only.
- **File** Packages/RunReadyKit/Sources/DemoData/RecommendationFixtures.swift and Packages/RunReadyKit/Sources/Data/DependencyKeys/RecommendationClient.swift. **Intent** Inject deterministic synthetic inputs, a fixed clock and a demo decider into the existing use case. **Contract** Provide fixtures named `complete` and `missing-hrv`. Keep sufficient baseline HRV in the latter and remove only today’s HRV sample so the expected missing field is today’s HRV. The deterministic demo decider exercises the existing rules fallback and keeps live services out of Demo Mode.
- **File** RunReady/RunReadyApp.swift, RunReady/Navigation/AppRouter.swift, RunReady/Composition/A11yID.swift, RunReady/Features/Welcome/WelcomeView.swift and RunReady/Features/Today/TodayView.swift. **Intent** Replace the placeholder entry with Welcome and Today using feature-local observable ViewModels. **Contract** The root selects the Demo Mode dependencies before constructing Today. Interpret fixture launch arguments for repeatable test setup. Render semantic readiness, the planned workout from the computation inputs, the suggestion, cited rationale and up to three computed factor rows for complete data. Render a neutral missing-input state for incomplete data.
- **File** RunReadyTests/TodayViewModelTests.swift, RunReadyTests/WelcomeViewModelTests.swift and .maestro/flows/launch.yaml. **Intent** Verify decision-result mapping and the real Welcome action. **Contract** Test the production Welcome demo action through app composition with a recording Health authorization dependency and assert zero requests and transition to demo configuration. The demo action has no Health authorization path. Run Maestro on a fresh simulator or freshly reset disposable simulator with no prior RunReady Health permission decision. Assert no Apple Health access sheet during the transition and after Today appears, as well as the demo label and fixture output.

#### Automated Verification

- Generate and test the iPhone target via `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- Install the built iPhone app on the booted clean simulator and use Homebrew OpenJDK 21 to run `JAVA_HOME="$(brew --prefix openjdk@21)/libexec/openjdk.jdk/Contents/Home" maestro test .maestro/flows/launch.yaml`.

## Phase 2: Publish a versioned Today snapshot

Skill: implement

- **File** Packages/RunReadyKit/Sources/Domain/WatchSync/WatchSnapshotTransport.swift and Packages/RunReadyKit/Sources/Data/Sync/WatchSnapshotDTO.swift. **Intent** Define the recommendation transport boundary and its versioned wire representation. **Contract** Represent ready and incomplete states explicitly. Carry the planned workout from the computation inputs, the cited rationale, up to three inline factors and the other fields needed to reproduce the phone display. Include a monotonic publication revision persisted on iPhone across app launches, including fixture changes. Gate unsupported or malformed payloads.
- **File** Packages/RunReadyKit/Sources/Data/Sync/LiveWatchSnapshotTransport.swift and RunReady/Features/Today/TodayViewModel.swift. **Intent** Send the iPhone result through WatchConnectivity application context. **Contract** Publish the latest successful calculation after activation, including when a newer incomplete result supersedes a complete result. Bridge the framework delegate at the Data boundary and expose async updates. Connection failures leave the local iPhone recommendation available. The Watch transport actor loads the last valid Codable DTO from that container before merging received application context and live events through the same acceptance method. Compare publication revisions and atomically cache only accepted newer valid DTOs before emitting them. Older, duplicate, malformed and unsupported contexts preserve the current value.
- **File** Packages/RunReadyKit/Tests/DataTests/WatchSnapshotTests.swift. **Intent** Verify encoding and decoding with synthetic ready and incomplete states. **Contract** Test both round trips and unsupported-version rejection. Feed cached complete and newer incomplete contexts in both arrival orders and assert that the newer incomplete result wins and survives reopening the cache.

#### Automated Verification

- Run `xcrun swift test --package-path Packages/RunReadyKit`.
- Run `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` to compile the iOS transport and presentation wiring.

## Phase 3: Show the received recommendation on Apple Watch

Skill: implement

- **File** project.yml and RunReadyWatch/RunReadyWatch.entitlements. **Intent** Link the Data product into the Watch target and configure the Watch app group together. **Contract** Declare the entitlement in the Watch target’s XcodeGen spec and generate its file at the stated path. Regenerate and build the Watch target in this phase, and verify that the generated target points to the entitlement containing the app-group identifier used by the cache.
- **File** RunReadyWatch/RunReadyWatchApp.swift, RunReadyWatch/Composition/A11yID.swift and RunReadyWatch/Features/Today/WatchTodayView.swift. **Intent** Connect the Watch transport and render Today with an observable Watch ViewModel. **Contract** Restore the latest valid received snapshot on launch and observe updates while open. Display a waiting state before the first snapshot. Use the same values the iPhone supplied for ready and incomplete content, with no second calculation.
- **File** RunReadyWatchUITests/WatchSmokeUITests.swift. **Intent** Keep one deterministic launch smoke test for the Watch Today screen. **Contract** Inject a synthetic snapshot for this smoke check, and verify real paired delivery separately.

#### Automated Verification

- Regenerate and run the Watch smoke test via `xcodegen generate && xcodebuild -project RunReady.xcodeproj -scheme RunReadyWatch -destination 'platform=watchOS Simulator,name=Apple Watch Series 12 (46mm),OS=27.2' -derivedDataPath .build/DerivedData test`.

#### Manual Verification

- AC-4 create and boot a fresh disposable iOS 27.2 iPhone 18 Pro Max and watchOS 27.2 Apple Watch Series 12 (46mm) simulator pair. Build both schemes from the current checkpoint using the paired simulator IDs as destinations, then install the resulting iPhone and Watch apps on their respective simulators with `xcrun simctl install`. Keep the phone app closed and open Watch Today first. Record its waiting state with no recommendation, which establishes that neither the app-group cache nor received application context has a usable snapshot. Launch iPhone with `-demoMode -fixture complete` and observe Watch Today change from waiting to ready. Compare category, workout, suggestion, rationale and inline factors. Terminate the iPhone app, cold-launch the Watch alone and verify the last accepted snapshot still renders without a new phone publication.
- AC-5 keep the Watch data and pair in place. Terminate and relaunch the same iPhone build with `-demoMode -fixture missing-hrv` without resetting its publication revision. After delivery, inspect both full Today screens for today’s HRV as the missing input and confirm the earlier category and suggestion have disappeared.

## Testing Strategy

Use Swift Testing for presentation and codec checks, Maestro for the iPhone entry flow, and a Watch XCUITest for launch. Verify real application-context delivery on a paired simulator.

## Technical Assumptions

- Q-1 selected the iPhone and Watch demo slice. Use the agreed Welcome entry and Today layouts within that slice.
- The package currently exposes Domain, Data and DemoData but has no external package dependency (Packages/RunReadyKit/Package.swift:8). The manifest and project wiring are called out for approval. The first checkpoint touching these paths needs the runner’s separate scope decision for the actual files changed.
- The paired simulator test exercises real delivery. The isolated Watch smoke test uses a fixture so a disconnected companion cannot make it flaky.

## Rollout and Rollback

This prototype enters the new flow from Welcome. If release verification fails, hold the TestFlight build and revert the slice as one change. The slice introduces no persistence migration.

## What We're NOT Doing

- Apple Health permission and ingestion, live workouts and external activity imports.
- Goal and availability interviews, weekly plan generation and availability edits.
- Post-workout rating prompts and cross-device rating sync.
- The full Demo Mode Settings experience, factor detail charts and recording the portfolio demo.

## References

- [Frozen requirements](handoff/requirements.md)
- [RunReady architecture](../../foundation/architecture.md)
- [Approved MVP wireframes](../../foundation/wireframes/README.md)

## Progress

### Phase 1: Open Demo Mode and show the iPhone recommendation

#### Automated

- [ ] 1.1 Generate and test the iPhone target
- [ ] 1.2 Verify Demo Mode entry and recommendation in Maestro

### Phase 2: Publish a versioned Today snapshot

#### Automated

- [ ] 2.1 Verify the snapshot codec in package tests
- [ ] 2.2 Verify iPhone transport compilation and wiring

### Phase 3: Show the received recommendation on Apple Watch

#### Automated

- [ ] 3.1 Generate and run the Watch smoke test

#### Manual

- [ ] 3.2 Compare the complete recommendation on the paired devices
- [ ] 3.3 Verify the incomplete snapshot replaces complete content on both devices
