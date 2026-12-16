# Plan brief: iPhone pilot release validation and TestFlight delivery

> Full plan: `plan.md` (plan_revision 3, ticket linear:RUN-16, base `a49512c`)

## What & Why

The iPhone loop is built. This change makes it releasable and proves it, within what an agent can do without an Apple account or a device. Agents make the Release configuration upload-ready, stop embedding the placeholder Watch app, add a tracked-file privacy scan, a live-path guard, one continuous synthetic Maestro journey and a recorder. A human checklist covers signing, upload, the physical-iPhone session, the next-morning check and the runner sessions. E-4, FR-014, NFR-1, NFR-2. Complexity: MEDIUM. The code change is small, but release readiness touches build settings, a privacy manifest and an upload path no one has run yet.

## Starting Point

- The iPhone target embeds the Watch app (`project.yml:53`).
- No app icon, asset catalog, `ITSAppUsesNonExemptEncryption`, privacy manifest, signing team or device family. Version, usage string and entitlements exist.
- Demo Mode is a root override; per-feature Maestro flows exist, but no continuous journey.
- Never tested on a device: background workout delivery, first-install Health permission then detection, the 44 pt Demo badge target.

## Desired End State

Unsigned Release archive without a Watch folder, with the upload keys and a privacy manifest; signing team only in a git-ignored xcconfig; repeatable scan and live-path guard; one journey flow and a recorder; one pass/fail checklist ordered for one device session.

## Key Decisions Made

| Decision | Choice | Source |
| --- | --- | --- |
| Watch embed | Remove the one dependency; keep the Watch target, scheme and smoke test; prove from the archive | Code (`project.yml:53`), AC-2 |
| Signing | `Config/Signing.xcconfig` git-ignored, example committed; nothing signs or uploads | Guidance, AGENTS.md |
| Icon | Catalog slot and a `PENDING-HUMAN` readiness line; no design invented | Q-1 |
| Launch arguments | Kept in all builds; AC-15 proved by guard and test | Q-2 |
| Checklist location | `context/release/pilot-checklist.md` | Q-3 |
| Privacy manifest | Empty declarations; no required-reason API found in RunReady code | Code |
| Journey | One flow in one Demo session: Tue start, 3 runs on Tue/Wed/Sat; Wed edit moves Wed to Thu; asserts Today \"Easy run, 30 min\" before and \"No run planned today\" / \"Next up is your easy run on Thursday, 30 min.\" after (F3); second launch for the incomplete-data branch | Code (`DemoClock`, `PlanSketcher`, `RemainingWeekPlanner`) |
| Live path (F1) | Swift test is the main proof (launch gate, live deps are `Data` types, companion test shows it can fail); static guard scopes Data and live composition with previews stripped, preview import in `LaunchGateView` accepted, self-test shows it can fail | Code, rejection note |
| Checklist order (F2) | Step 0 uploads builds 1 and 2; deny Health, grant, history, real run and card, VoiceOver and large text on that card, airplane, update to build 2; next morning and runner sessions separate; AC-to-step table | Rejection note |
| Scan samples (F4) | Built at run time in a temp repo from split strings | Rejection note |
| Watch smoke (F5) | Run `test`, report not run when no watch simulator can | Rejection note |
| Live path, launch arguments (F6) | The live-path test covers a plain launch with no arguments, which is how TestFlight starts the app; `-route` without `-demoMode` is not asserted to reach the launch gate (it reaches Demo, as `DeepLinkTests` expects); existing `-route` behaviour and `DeepLinkTests` unchanged | Review r2 F6, rejection note |

## Phases at a Glance

| Step | Skill | Delivers |
| --- | --- | --- |
| P1 | implement | No Watch embed, upload keys, manifest, icon slot, signing include, release-config script (AC-2) |
| P2 | implement | Tracked-file scan, live-path guard and test (AC-9, AC-15) |
| P3 | implement | Journey flow, recorder, profile-check wrapper, human checklist (AC-3, AC-4, AC-12; manual ACs mapped) |

## Scope

Allowed: `project.yml`, `Config/Base.xcconfig`, `Config/Signing.example.xcconfig`, `.gitignore`, `RunReady/**`, `RunReadyTests/**`, `Packages/RunReadyKit/Sources/DemoData/**` (small fixes for defects a phase's checks expose), `scripts/release/**`, `.maestro/flows/pilot-journey.yaml`, `context/release/**`. Requires approval: none. Prohibited: Domain and Data sources, the Watch targets and tests, `Config/Secrets.xcconfig`, product, tech and design documents.

## Open Risks & Assumptions

- Q-1, Q-2 and Q-3 are open, non-blocking; the plan adopts the recommended answers.
- The upload cannot be tried here: signing, the App ID and the App Store Connect record are human steps, so a rejection can still appear then.
- `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption` may not be honoured; P1 reads the archive and falls back to an XcodeGen `info:` entry.
- Background delivery and the first-install permission cannot be told apart from foreground ingestion by a simple check; the checklist says so.
- Review revision 1 findings F1 to F5 are resolved as in Key Decisions. The Thursday wording depends on the simulator locale being English; P3 uses the plan's text and adjusts only if the run shows otherwise.

## Success Criteria (Summary)

- Automated: release-config, scan, live-path, journey and profile-check scripts, plus the package, app and lint checks.
- Manual: the recording confirmation, and the human checklist after the signed upload.
