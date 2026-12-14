# Demo Mode implementation brief

> Full plan: [plan.md](plan.md)

## What & Why

A runner can open Demo Mode from Welcome and see a recommendation computed from synthetic inputs on iPhone and Apple Watch.

## Starting Point

Both Today screens are placeholders. The recommendation use case has already merged.

## Desired End State

The paired Watch displays the iPhone's synthetic recommendation and its missing-input state.

## Key Decisions Made

| Decision | Source |
| --- | --- |
| Deliver the Demo Mode walking skeleton first | Q-1 |
| Compute on iPhone and use a versioned Watch snapshot | Architecture D-9 |
| Keep Demo Mode deterministic by exercising the decision core's rules fallback | ADR-1 and the existing injected decider contract |

## Scope

Welcome, iPhone Today, the recommendation snapshot and Watch Today. Live data sources, rating sync and full Settings sit outside this slice.

## Phases at a Glance

1. Wire Demo Mode through Welcome and iPhone Today. Verify the complete fixture and visible rationale with Maestro.
2. Publish the phone result through a versioned transport. Verify encoding and rejection behavior with package tests.
3. Render the received result on Apple Watch. Run the Watch smoke test and compare complete and incomplete results on paired simulators.

## Open Risks & Assumptions

- The final paired check is manual because the Watch smoke test isolates the app from the companion.
- The project and package manifests need approval for dependency and target wiring.

## Review R1

- F1 adds an authorization spy and a clean-simulator prompt check.
- F2 specifies the app-group DTO cache, serialized restore and revision ordering, with codec and cache checks.
- F3 adds current-build installation, named fixtures, expected missing HRV and a cold Watch launch on the paired simulators.
- F4 uses the verified OpenJDK 21 setup in the mapped Maestro command.
- F5 records the separate checkpoint scope decision for manifests. F6 keeps the inline factor rows on both devices.

## Review R2

- F3 starts from a fresh disposable simulator pair and verifies Watch Today moves from waiting to the newly published complete recommendation.
- F7 moves entitlement generation and Data linkage into the Watch target phase and names the generated entitlement path in the approval scope. The same phase regenerates the project and builds and tests the Watch target.

## Success Criteria (Summary)

Maestro verifies Demo Mode entry, the recommendation and its rationale. A paired run verifies Watch parity and the missing-input state on both devices.
