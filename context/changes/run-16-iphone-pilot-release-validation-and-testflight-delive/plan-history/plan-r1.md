---
requirements_sha256: "sha256:d19def597577103a2b0fa524d19467bb923d188d313797a86c297c313ba50258"
base_sha: "a49512c9fb357d033d43294738a2c43e504e043a"
research_sha256: null
ticket: "linear:RUN-16"
docs: {"context/product/nfr.md": "sha256:815078d64f9dfef5ea07954f95a5d98be736136c859fbbf0b0627316422cba95", "context/product/prd.md": "sha256:84587991284c4d7989a1a04dc8b609085a354b3efa6959aa198b1ed7b35af97c", "context/product/releases/mvp.md": "sha256:813e32b403525b8e22165cae7e6bff30bf5b8dc964ecc48e88a6fad227fb4072"}
plan_revision: 1
---

# Plan for iPhone pilot release validation and TestFlight delivery

## Overview

RunReady's iPhone loop (E-1 to E-4) is built and merged. This change makes it releasable and proves it. Agents can do the repository half: make the Release configuration upload-ready, stop the iPhone app embedding the placeholder Watch app, prove the live path carries no sample session, scan the tracked files for credentials and real health data, and add one continuous synthetic Maestro journey with a recorded walkthrough. A human has to do the rest: signing, upload, the physical-iPhone sessions, the next-morning check and the three runner sessions. This plan never signs, uploads or installs on a device. It stops where an Apple account is needed and writes the exact steps in one checklist (`context/release/pilot-checklist.md`).

Three steps:

- **P1 (implement)** Release configuration: no Watch embed (AC-2), upload-readiness settings, privacy manifest, icon slot, signing from a git-ignored xcconfig, and a script that proves the unsigned Release archive.
- **P2 (implement)** Privacy and live-path checks: the tracked-file scan (AC-9) and the live-path guard with a test (AC-15).
- **P3 (implement)** The synthetic Maestro journey (AC-3), the walkthrough recorder (AC-12), the profile-check wrapper (AC-4) and the human checklist with the TestFlight steps.

Release capabilities E-4, FR-014; NFR-1 and NFR-2.

## Current State Analysis

- The iPhone target depends on the Watch target, so the iPhone app embeds the Watch app (`project.yml:53`). The Watch app is a placeholder: one title view (`RunReadyWatch/RunReadyWatchApp.swift`, `RunReadyWatchUITests/WatchSmokeUITests.swift:5-8`). The Watch release is excluded (release `mvp.md`, Out of Scope).
- Upload readiness, what exists: `MARKETING_VERSION 0.1.0` and `CURRENT_PROJECT_VERSION 1` (`project.yml:17-18`); display name and `UILaunchScreen` generation (`project.yml:34-35`); `NSHealthShareUsageDescription` (`project.yml:36`), read-only, accurate; entitlements for HealthKit and background delivery (`RunReady/RunReady.entitlements`, `project.yml:41-42`).
- What is missing and would block or fail an upload: no app icon and no asset catalog (no `Assets.xcassets`, none under `context/design`); no `ITSAppUsesNonExemptEncryption`; no `PrivacyInfo.xcprivacy`; no `DEVELOPMENT_TEAM` or signing setting; no `TARGETED_DEVICE_FAMILY`, so the build also claims iPad. The git-ignored `Config/Secrets.xcconfig` pattern exists (`Config/Base.xcconfig:2`), but the signing team has no such home.
- Privacy manifest: a search of `RunReady`, `RunReadyWatch` and the package sources finds no `UserDefaults`, file timestamp, disk space or boot time use, so no required-reason API is declared by RunReady's own code. The manifest still declares no tracking and no collected data. SwiftData and HealthKit need no entry.
- Demo Mode is a root override: `RunReadyApp` builds the Demo session only for `.demo` phases (`RunReadyApp.swift:70-84`); the live phase uses `LiveDependencies` (`RunReady/Composition/LiveDependencies.swift`). `LaunchConfiguration` reaches `.demo` only with `-demoMode` (`LaunchConfiguration.swift:21-22`). Welcome offers "Try Demo", a shipped feature (FR-014).
- Maestro flows exist per feature, each in Demo Mode with `clearState` (`.maestro/flows/*.yaml`). Onboarding, rating (finish run, Later, Heavy, Next day) and the incomplete-data fixtures are covered separately. No flow runs setup to week change in one session, and none runs on a Release build.
- Not testable in a simulator, and never tested on a device: background workout delivery, the first-install Health permission followed by detection, and the 44 pt hit area of the Demo badge (`RunReady/Design/DemoBadge.swift`).
- Tool facts: `xcodegen`, `maestro` (`~/.maestro/bin`) and `swiftlint` are installed. No CI exists (`ci: provider none`).

## Desired End State

- `project.yml` no longer makes the iPhone app depend on the Watch target. The unsigned Release archive of `RunReady` contains no `Watch` folder and no `watchkitapp` bundle. `RunReadyWatch` and its smoke test still build.
- The Release archive carries: an iPhone-only device family, `ITSAppUsesNonExemptEncryption = NO`, the Health usage description, a privacy manifest, the HealthKit entitlements, and a bundle version. A readiness script reports each as pass or fail.
- Signing team and App Store Connect details live only in git-ignored `Config/Signing.xcconfig`; `Config/Signing.example.xcconfig` is committed with placeholders.
- A repeatable scan of tracked files finds no credentials and no real health data; a guard proves the live path never resolves Demo Mode.
- One Maestro flow runs the synthetic journey from setup to week change, then the incomplete-data branch. A script records it in the simulator for the human to confirm.
- One checklist gives the human every manual check, ordered for one device session, with the next-morning check and the three-runner sessions separate. It records pass or fail only.

## What We're NOT Doing

- Watch rating or Watch companion delivery (FR-011 and FR-013), Strava or Garmin connections, and any change to the accepted release scope.
- Public App Store release, marketing materials, analytics, or production support operations.
- Real health data in recordings, screenshots, logs or repository evidence.
- Signing, uploading, or installing on a device. The plan stops where an account is needed.
- Designing an app icon (Q-1). Removing the Watch target or its smoke test.
- Changing recommendation behaviour, Domain, Data or any view.

## Implementation Approach

**Watch embed (D1).** Remove the one dependency line `- target: RunReadyWatch` from the `RunReady` target. Keep the `RunReadyWatch` target, scheme and `RunReadyWatchUITests` untouched, so AC-2's second half holds. AC-2 is proved from the built artefact, not the spec: the script archives `RunReady` with `CODE_SIGNING_ALLOWED=NO` and asserts the app folder holds no `Watch` directory and no `.app` containing `watchkitapp`, then runs `build-for-testing` on the `RunReadyWatch` scheme.

**Upload readiness (D2).** All keys go through `project.yml` (never the generated project): `TARGETED_DEVICE_FAMILY: "1"`, `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption: NO`, `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon`, `CODE_SIGN_STYLE: Automatic`. `RunReady/PrivacyInfo.xcprivacy` is a resource of the app target (XcodeGen sources `RunReady` pick it up). `scripts/release/verify-release-config.sh` reads the archived `Info.plist`, the privacy manifest and the signed-entitlements source, and prints one line per check. The missing icon image prints `PENDING-HUMAN` and does not fail the script (Q-1); every other check fails the script when it is wrong.

**Signing (D3).** `Config/Base.xcconfig` gains `#include? "Signing.xcconfig"`, the same pattern as `Secrets.xcconfig`. `Config/Signing.example.xcconfig` holds `DEVELOPMENT_TEAM = YOUR_TEAM_ID`; `.gitignore` lists `Config/Signing.xcconfig`. No team ID, certificate name or App Store Connect value is committed.

**Evidence of privacy (D4).** `scripts/release/scan-tracked-files.sh` scans `git ls-files` only: credential shapes (private key blocks, `ghp_`, `AKIA`, `xox`, bearer tokens, a non-placeholder `STRAVA_CLIENT_SECRET`), tracked `Secrets.xcconfig` or `Signing.xcconfig`, and real-health-data shapes (Health export `export.xml`, `.fit`, `.gpx`, `.tcx` files, `HKQuantityTypeIdentifier` records with a value and date, and any file under `context/release` containing a number followed by `bpm` or `ms`). It prints file and rule, never the matched text. A self-test mode feeds it planted samples in a temporary repository and asserts it flags them.

**Live path (D5).** A new Swift Testing file asserts that `LaunchConfiguration` with no arguments reaches the launch gate, that `-fixture` alone does not reach Demo, and that the live Today view model has no Demo actions and `isDemo == false`. `scripts/release/check-live-path.sh` also fails when `LiveDependencies.swift`, `LaunchGate*` or any file under `Packages/RunReadyKit/Sources/Data` mentions `DemoData`, `DemoSession` or `DemoFixture`, and when the `Data` target in `Package.swift` depends on `DemoData`. Q-2 decides whether launch arguments are also compiled out.

**Journey (D6).** `.maestro/flows/pilot-journey.yaml` is one flow with `clearState`, built from the identifiers the existing flows already use: Welcome, Try Demo, onboarding to save, Today, Finish a run, rate (Later, then rate Heavy), Next day with the rating factor, Week change (edit week days and save), then a second `launchApp` with `-fixture missingSleep` that asserts the completeness message and no category. `scripts/release/run-pilot-journey.sh` builds, boots an installed iPhone simulator, installs, and runs it. `record-walkthrough.sh` wraps the same run in `simctl io recordVideo` and writes the file under git-ignored `.build/walkthrough/`.

**Checklist (D7).** One human document, ordered by device session (Q-3). It contains no health values: each row is a procedure, an expected result and a pass or fail box.

## Technical Assumptions

- Q-1 (icon): the plan creates `RunReady/Assets.xcassets/AppIcon.appiconset/Contents.json` with the single 1024 slot and no image, and adds the readiness check. The image comes from the owner (recommended answer). No icon is designed. Until it exists the archive builds but App Store Connect will reject the upload; the checklist makes it step 0.
- Q-2 (launch arguments): the plan adopts the recommended answer. The arguments stay in every build, and AC-15 is proved by the live-path guard and test. If the owner answers otherwise, the change is a small `#if DEBUG` in `LaunchConfiguration.swift`, which Maestro runs would then need a Debug build for.
- Q-3 (checklist location): `context/release/pilot-checklist.md`, outside the runner-owned change folder.
- `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption` is honoured by the generated Info.plist. P1's script reads the archived plist to prove it. If it is not, P1 switches to an XcodeGen `info:` properties entry in the same file.
- `UIRequiredDeviceCapabilities` cannot be set through `INFOPLIST_KEY_` (array value). The HealthKit entitlement and the iPhone-only family are enough for TestFlight; the checklist records the install on a real iPhone. Orientations stay at the Xcode default; the checklist includes a rotation glance.
- Automatic signing with a team from `Config/Signing.xcconfig`. The first archive needs a human with an Apple Developer account, a registered App ID with the HealthKit capability, and an App Store Connect app record for `dev.runready.app`. The checklist lists these steps; nothing in this plan performs them.
- The simulator names in the profile (`iPhone 18 Pro`, `OS=27.2`) are used by the scripts, which fall back to the first available iPhone simulator when that one is missing.
- Foundation Models availability on the pilot iPhone is unknown; the live decision falls back to the rules decision with a template rationale (AGENTS.md), so no check depends on it. The checklist records which path ran as pass or fail only.

## Rollout and Rollback

Nothing ships from this change by itself. The repository changes are build configuration, scripts, one test, one flow and one document. The pause signal is any failed readiness line or a failed live-path guard. Rollback is reverting the PR: the Watch embed returns and nothing else depends on it. The first signed upload is a human action after merge and is described in the checklist; if TestFlight processing fails, fix the reported key in `project.yml` and re-archive.

## Scope

```yaml
allowed:
  - "project.yml"
  - "Config/Base.xcconfig"
  - "Config/Signing.example.xcconfig"
  - ".gitignore"
  - "RunReady/PrivacyInfo.xcprivacy"
  - "RunReady/Assets.xcassets/**"
  - "RunReadyTests/ReleaseLivePathTests.swift"
  - "scripts/release/**"
  - ".maestro/flows/pilot-journey.yaml"
  - "context/release/**"
requires_approval: []
prohibited:
  - "Packages/RunReadyKit/Sources/**"
  - "RunReady/Features/**"
  - "RunReady/Design/**"
  - "RunReady/Navigation/**"
  - "RunReadyWatch/**"
  - "RunReadyWatchUITests/**"
  - "Config/Secrets.xcconfig"
  - "context/design/**"
  - "context/product/**"
  - "context/tech/**"
```

Test rules for every phase: no existing test or Maestro flow may be removed, skipped or weakened. Run `xcodegen generate` before an app build in any phase that changes `project.yml`.

## Acceptance Mapping

| AC ID | Step | Verification | Evidence expected |
| --- | --- | --- | --- |
| AC-1 | P3 | manual: Session 1 step 1 of `context/release/pilot-checklist.md`: install the TestFlight build on a clean iPhone and launch it | Welcome shows with no sign-in, and no workout is needed to reach Today. Record pass or fail |
| AC-2 | P1 | automated: `sh scripts/release/verify-release-config.sh` | The unsigned Release archive has no `Watch` folder and no `watchkitapp` bundle, and the `RunReadyWatch` scheme builds for testing |
| AC-3 | P3 | automated: `sh scripts/release/run-pilot-journey.sh` | `pilot-journey.yaml` passes: setup, Today, finish a run, rating, next day with the factor, week change, then the incomplete-data branch |
| AC-4 | P3 | automated: `sh scripts/release/run-profile-checks.sh` | Package tests, the iOS test run and strict lint and format all pass, run with the repository profile's commands |
| AC-5 | P3 | manual: Session 1 steps 7 and 8, then the next-morning check, in the checklist | One saved rating after a real run, and its factor shown in the next morning's recommendation. Pass or fail only |
| AC-6 | P3 | manual: Session 1 steps 3 and 4: with Health read access denied open Today, then grant access in Settings and refresh | Today names the missing inputs with no stale assessment, then shows the new result after refresh |
| AC-7 | P3 | manual: Session 1 step 9: switch on airplane mode after install, then open Today and rate a run | The recommendation loads and the rating saves with no network |
| AC-8 | P3 | manual: Session 1 step 6: force-quit and relaunch, then install the next build over the first | The profile and plan are still there after both |
| AC-9 | P2 | automated: `sh scripts/release/scan-tracked-files.sh` | The scan of tracked files exits 0 and its self-test flags every planted credential and health-data sample |
| AC-10 | P3 | manual: Runner sessions in the checklist, one per runner on the synthetic Demo journey with no coaching | Each runner names the Today action and its reason within 15 seconds, rates a run and changes an available day. Pass or fail per runner |
| AC-11 | P3 | manual: Runner sessions, confusion check, then retest the same runner after any copy fix | The runner who confused missing data with poor recovery now explains the difference. Not applicable when none did |
| AC-12 | P3 | manual: run `sh scripts/release/record-walkthrough.sh` and watch the recording it writes | The recording shows the whole journey and the incomplete-data branch. The human confirms |
| AC-13 | P3 | manual: Session 1 step 5: VoiceOver on the physical iPhone over Today and the rating card | The action, rationale and all five rating labels are read in that order |
| AC-14 | P3 | manual: Session 1 step 5: set the largest accessibility text size and scroll Today and the rating card | Every recommendation and rating control stays reachable |
| AC-15 | P2 | automated: `sh scripts/release/check-live-path.sh` | The live path never references Demo Mode, and the new test proves a plain launch reaches the launch gate with a live Today view model |

NFR-1: the scan (P2) and the checklist rule (pass or fail only, no health values) enforce it, and all fixtures stay synthetic. NFR-2: the journey's incomplete-data branch asserts the completeness message and no readiness category (P3), and Session 1 step 3 checks it on a device.

## Phase 1: Release configuration and Watch embed

Skill: implement

Make the Release build upload-ready, remove the Watch embed and prove both from the unsigned archive.

#### Changes Required

**File**: `project.yml`
**Intent**: Stop embedding the Watch app, and set the upload-readiness keys.
**Contract**: Remove `- target: RunReadyWatch` from the `RunReady` dependencies (line 53). Add to the `RunReady` target: `TARGETED_DEVICE_FAMILY: "1"`, `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption: NO`, `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon`, `CODE_SIGN_STYLE: Automatic`. Leave the Watch targets, schemes, the usage description, entitlements and versions as they are.

**File**: `Config/Base.xcconfig`, `Config/Signing.example.xcconfig`, `.gitignore`
**Intent**: Keep the signing team out of the repository.
**Contract**: `Base.xcconfig` adds `#include? "Signing.xcconfig"` after the Secrets include. The example file holds `DEVELOPMENT_TEAM = YOUR_TEAM_ID` with a comment to copy it. `.gitignore` adds `Config/Signing.xcconfig`.

**File**: `RunReady/PrivacyInfo.xcprivacy`
**Intent**: Declare the privacy posture.
**Contract**: `NSPrivacyTracking` false, empty `NSPrivacyTrackingDomains`, empty `NSPrivacyCollectedDataTypes`, and `NSPrivacyAccessedAPITypes` empty, because RunReady's own code uses no required-reason API (checked in P1 by the script's source search). If the archive step later reports a missing reason for a package, add it here.

**File**: `RunReady/Assets.xcassets/Contents.json`, `RunReady/Assets.xcassets/AppIcon.appiconset/Contents.json`
**Intent**: Give the owner's icon a slot (Q-1). No image is added.
**Contract**: A catalog with an `AppIcon` set holding the single universal 1024 slot for iOS.

**File**: `scripts/release/verify-release-config.sh`
**Intent**: Prove AC-2 and report release readiness from the built artefact.
**Contract**: Runs `xcodegen generate`, archives the `RunReady` scheme in Release to `.build/Archive` with `CODE_SIGNING_ALLOWED=NO`, then prints `PASS`, `FAIL` or `PENDING-HUMAN` per check and exits non-zero on any `FAIL`: no `Watch` folder or `watchkitapp` bundle in the app; `TARGETED_DEVICE_FAMILY` is iPhone only; `ITSAppUsesNonExemptEncryption` is false; `NSHealthShareUsageDescription` is present and no `NSHealthUpdateUsageDescription` is (read-only app); the privacy manifest is in the bundle; `CFBundleShortVersionString` and `CFBundleVersion` are set; `com.apple.developer.healthkit` and the background-delivery entitlement are in the entitlements file; no `DEVELOPMENT_TEAM` value is tracked; the AppIcon image is present (`PENDING-HUMAN` when not). Last, builds the Watch scheme with `xcodebuild build-for-testing` for a watchOS simulator and fails if it fails.

#### Automated Verification

- The project regenerates with `xcodegen generate`.
- The release configuration check passes with `sh scripts/release/verify-release-config.sh`.
- The package tests pass with `xcrun swift test --package-path Packages/RunReadyKit`.
- No test file or flow was deleted: `sh -c '! git diff --diff-filter=D --name-only a49512c9fb357d033d43294738a2c43e504e043a -- Packages/RunReadyKit/Tests RunReadyTests RunReadyWatchUITests .maestro | grep .'`.

## Phase 2: Privacy scan and live-path guard

Skill: implement

Make the privacy evidence and the live-path claim repeatable commands.

#### Changes Required

**File**: `scripts/release/scan-tracked-files.sh`
**Intent**: AC-9, NFR-1. A repeatable scan of tracked files.
**Contract**: Reads only `git ls-files`, prints the file path and rule name for each hit and never the matched text, and exits non-zero on any hit. A `--self-test` mode builds a temporary git repository with planted samples (a private key block, an AWS-style key, a real-looking Strava secret, an `export.xml`, a heart-rate record with a value and a date) and asserts every one is flagged, then asserts a clean tree passes. The default run does the self-test first, then the real scan. Placeholder values (`your-strava-client-id`, `YOUR_TEAM_ID`) and `Config/*.example.xcconfig` pass.

**File**: `RunReadyTests/ReleaseLivePathTests.swift`
**Intent**: AC-15, proved in the app test bundle.
**Contract**: A new `@Suite struct`. `LaunchConfiguration(arguments: [])` has `initialPhase == .launchGate`; `-fixture rest` without `-demoMode` is still `.launchGate`; `LiveDependencies.todayViewModel()` has `isDemo == false` and no demo actions. Follows the existing style of `RunReadyTests/LaunchConfigurationTests.swift`. Under the 400-line limit.

**File**: `scripts/release/check-live-path.sh`
**Intent**: AC-15, the static half.
**Contract**: Fails when `RunReady/Composition/LiveDependencies.swift`, `RunReady/Features/Launch/**` (excluding previews) or `Packages/RunReadyKit/Sources/Data/**` contains `DemoData`, `DemoSession` or `DemoFixture`, or when the `Data` target in `Package.swift` depends on `DemoData`. Then runs the new test with `xcodebuild … -only-testing:RunReadyTests/ReleaseLivePathTests test`.

#### Automated Verification

- The scan and its self-test pass with `sh scripts/release/scan-tracked-files.sh`.
- The live-path guard and test pass with `sh scripts/release/check-live-path.sh`.
- The whole app test target passes with `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test`.
- Lint and format pass with `swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests`.

## Phase 3: Synthetic journey, walkthrough and the human checklist

Skill: implement

#### Changes Required

**File**: `.maestro/flows/pilot-journey.yaml`
**Intent**: AC-3. One continuous synthetic journey.
**Contract**: `launchApp` with `clearState`, then Welcome, Try Demo, onboarding to save, Today with the Demo badge, Finish a run, Later then rate Heavy, Next day with the "Yesterday felt heavy" factor, Week tab, edit week days and save, Week shows the change. Then a second `launchApp` with `-demoMode` and `-fixture missingSleep`, asserting the completeness message and `today.category` not visible. Uses only existing accessibility identifiers (`.maestro/flows/onboarding-demo.yaml`, `rating-demo.yaml`, `week-edit-demo.yaml`, `today-fixtures.yaml`). Existing flows stay unchanged. If the Demo clock after onboarding does not allow a Today run, the step adjusts the order, not the existing flows.

**File**: `scripts/release/run-pilot-journey.sh`, `scripts/release/record-walkthrough.sh`
**Intent**: AC-3 and AC-12 as commands.
**Contract**: The first builds into `.build/DerivedData`, selects an available iPhone simulator (the profile's, else the first iPhone), boots and installs, then runs `maestro test .maestro/flows/pilot-journey.yaml`. The second does the same under `xcrun simctl io <udid> recordVideo`, writes `.build/walkthrough/pilot-journey.mov` (git-ignored), and prints its path. Neither commits or uploads the recording.

**File**: `scripts/release/run-profile-checks.sh`
**Intent**: AC-4 as one command.
**Contract**: Runs, in order and stopping at the first failure, the profile's `full_check`, its iOS `build` (test) command and its `lint` command, copied verbatim from `.cp/repository-profile.yaml`. Changes no check.

**File**: `context/release/pilot-checklist.md`
**Intent**: The one human document (Q-3). Pass or fail only; no health values, screenshots or logs of real data.
**Contract**: Sections in this order. Step 0, once, needs an Apple account: put the owner's 1024 icon in `RunReady/Assets.xcassets/AppIcon.appiconset`; copy `Config/Signing.example.xcconfig` to `Config/Signing.xcconfig` with the team ID; register `dev.runready.app` with the HealthKit capability and create the App Store Connect app; run `sh scripts/release/verify-release-config.sh`; archive and upload in Xcode; add the testers; answer the export compliance question (none, matching `ITSAppUsesNonExemptEncryption`). Session 1, one sitting on a physical iPhone (AC-1, AC-6, AC-8, AC-13, AC-14, AC-7, AC-5 part one): 1 clean install and launch (AC-1); 2 first-install Health permission prompt, grant (known gap); 3 deny read access, Today explains the missing inputs with no stale result (AC-6, NFR-2); 4 grant in Settings and refresh, the result appears (AC-6); 5 VoiceOver order and all five rating labels, then the largest text size, and the 44 pt Demo badge target in Demo Mode (AC-13, AC-14, known gap); 6 force-quit, relaunch, then install the next build over it, profile and plan remain (AC-8); 7 do a real run, then open the app after Health syncs and confirm one rating card (AC-5, first detection, known gap); 8 leave the app in the background through a second run and confirm the card is present on first open (background delivery, known gap, state which of the two ingestion paths cannot be told apart); 9 airplane mode on, open Today and rate (AC-7); 10 airplane mode off. Next morning, separate: open Today and confirm the saved rating's factor appears in the recommendation (AC-5). Runner sessions, separate: three target runners, each on the synthetic Demo journey with no coaching, timed for the Today action and its reason within 15 seconds, then rating a run and changing an available day (AC-10); record any runner who confuses missing data with poor recovery, fix the copy, retest that runner (AC-11). Last, the AC-12 recording confirmation and a table of AC, pass or fail, date. States that Session 1 steps and AC numbers map one to one, and that the agent-run ACs (2, 3, 4, 9, 15) are commands in `scripts/release/`.

#### Automated Verification

- The synthetic journey passes with `sh scripts/release/run-pilot-journey.sh`.
- The profile checks pass with `sh scripts/release/run-profile-checks.sh`.
- The release configuration check still passes with `sh scripts/release/verify-release-config.sh`.
- The scan still passes with `sh scripts/release/scan-tracked-files.sh`, so the checklist holds no health values.
- No test file or flow was deleted: `sh -c '! git diff --diff-filter=D --name-only a49512c9fb357d033d43294738a2c43e504e043a -- Packages/RunReadyKit/Tests RunReadyTests RunReadyWatchUITests .maestro | grep .'`.

#### Manual Verification

- AC-12: record the walkthrough with `sh scripts/release/record-walkthrough.sh` and confirm it shows the whole journey and the incomplete-data branch.
- AC-1, AC-5, AC-6, AC-7, AC-8, AC-10, AC-11, AC-13 and AC-14: the human completes the checklist after the signed upload, one pass or fail per AC. Not part of the run's checks.

## Testing Strategy

Configuration and privacy claims are checked against built artefacts and tracked files by scripts, so they are repeatable before every upload (NFR-1). The live-path claim has a static guard and a Swift Testing test. The journey is one Maestro flow in Demo Mode with a fixed clock and synthetic data. Everything that needs a device, an account or a person is a manual row with a precise procedure.

## References

- `context/changes/run-16-iphone-pilot-release-validation-and-testflight-delive/handoff/requirements.md`
- `context/product/releases/mvp.md` (E-4, Exit Criteria), `context/product/nfr.md` (NFR-1, NFR-2), `context/tech/architecture.md`
- `project.yml:17-18,34-42,53`, `RunReady/RunReady.entitlements`, `RunReady/Composition/LaunchConfiguration.swift:21-22`, `RunReady/RunReadyApp.swift`, `.maestro/flows/`

## Progress

### Phase 1: Release configuration and Watch embed

#### Automated

- [ ] 1.1 Regenerate the project
- [ ] 1.2 Pass the release configuration check
- [ ] 1.3 Pass the package tests
- [ ] 1.4 Delete no test file or flow

### Phase 2: Privacy scan and live-path guard

#### Automated

- [ ] 2.1 Pass the tracked-file scan
- [ ] 2.2 Pass the live-path guard
- [ ] 2.3 Pass the whole app test target
- [ ] 2.4 Pass lint and format

### Phase 3: Synthetic journey, walkthrough and the human checklist

#### Automated

- [ ] 3.1 Pass the synthetic journey
- [ ] 3.2 Pass the profile checks
- [ ] 3.3 Keep the release configuration check passing
- [ ] 3.4 Keep the tracked-file scan passing
- [ ] 3.5 Delete no test file or flow

#### Manual

- [ ] 3.6 Confirm the recorded walkthrough
- [ ] 3.7 Complete the checklist after the signed upload
