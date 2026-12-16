<!-- PLAN-REVIEW-REPORT -->
# Plan review r1: iPhone pilot release validation and TestFlight delivery

- **Plan**: context/changes/run-16-iphone-pilot-release-validation-and-testflight-delive/plan.md
- **Plan sha256**: sha256:498d26bbea3d1c18cb2a944dd2c60d4dc141fe335213552f6457fc4ba3fe6b8b
- **Plan revision**: 1
- **Review round**: r1
- **Requirements sha256**: sha256:d19def597577103a2b0fa524d19467bb923d188d313797a86c297c313ba50258
- **Base**: a49512c9fb357d033d43294738a2c43e504e043a
- **Previous review**: none
- **Attempt**: plan-review-plan-review-a1
- **Mode**: Deep
- **Date**: 2026-12-16
- **Verdict**: REVISE
- **Findings**: 0 critical 3 warnings 2 observations
- **Blocking**: F1, F2, F3

## Verdicts

| Dimension | Verdict | Evidence |
| --- | --- | --- |
| End-State Alignment | WARNING | AC-3 week change has no concrete Today assertion (F3); AC-13 and AC-14 rating controls checked before a rating card exists (F2). |
| Lean Execution | PASS | Three phases, all tied to ACs; no Domain, Data or view change. |
| Architectural Fitness | PASS | Watch dependency removal is one line at `project.yml:53`; signing follows the `Secrets.xcconfig` include pattern at `Config/Base.xcconfig:2`. |
| Blind Spots | WARNING | Live-path guard fails on today's code (F1); checklist order (F2); scan self-match risk (F4); Watch smoke test not run (F5). |
| Plan Completeness | WARNING | P2 cannot pass as written without editing prohibited `RunReady/Features/**` (F1). |

## Grounding

Grounding: 8/8 paths ✓, 7/7 symbols ✓, brief↔plan ✓

Checked: `project.yml:53` (Watch dependency), `project.yml:17-18,36,41-42`, `RunReady/Composition/LaunchConfiguration.swift:21-22` (`-demoMode` is the only route to `.demo`), `RunReady/Composition/LiveDependencies.swift:8` (`isDemo: false`), `RunReady/Composition/DemoRoot.swift` (one session per fixture), `RunReady/Navigation/AppRouter.swift:89` (`beginDemoOnboarding` uses `.defaultFixture`, `DemoFixture.swift:33` is `.keep`), `RunReadyWatchUITests/WatchSmokeUITests.swift`, `.maestro/flows/*.yaml`, `Packages/RunReadyKit/Package.swift` (`Data` does not depend on `DemoData`). The plan's new files do not exist at base (M11, expected).

## Mechanical Checks

| Check | Status | Note |
| --- | --- | --- |
| M1 | pass | Runner I2 plan validation |
| M2 | pass | No (UI) criteria |
| M3 | pass | Automated mappings run in their step |
| M4 | pass | Manual mappings named in their step |
| M5 | pass | Every File path is inside scope |
| M6 | skipped | First review round |
| M7 | pass | Pins match the snapshot |
| M8 | pass | Every step has a runnable check and pending Progress |
| M9 | pass | plan-brief.md exists |
| M10 | pass | Exclusions carried |
| M11 | advisory | All listed paths are new files the plan creates on purpose; none is a wrong path to existing code |
| M12 | pass | NFR-1 and NFR-2 cited |

## UI QA States

No ui-qa rows.

## Prior Findings

First round. No earlier findings.

## Findings

### F1 — Live-path guard fails on the repository as it stands
- **Severity**: WARNING
- **Impact**: HIGH — P2 cannot pass without a prohibited edit, or the guard is weakened at implementation time
- **Dimension**: Plan Completeness
- **Location**: Phase 2, P2, `scripts/release/check-live-path.sh`
- **AC**: AC-15
- **Detail**: The guard must fail when `RunReady/Features/Launch/**` "(excluding previews)" contains `DemoData`. `RunReady/Features/Launch/LaunchGateView.swift:1` has `import DemoData`, and its only use is the `#Preview("Failed")` at line 76 in the same file. "Excluding previews" cannot be done by file, and removing the import means editing `RunReady/Features/**`, which the scope prohibits. The implementer must either weaken the rule or break scope. The rule also never looks at `RunReady/Composition/LaunchConfiguration.swift` or `RunReadyApp.swift`, where the Demo path is decided. These are the files that decide AC-15 (`-demoMode` is the only route to `.demo`, `LaunchConfiguration.swift:21-22`), and they are covered only by the Swift test.
- **Fix**: Name the rule precisely: scan `LiveDependencies.swift` and `Packages/RunReadyKit/Sources/Data/**` for the three Demo identifiers, check the `Package.swift` dependency, and for the launch gate check the `live` branch (for example that `LiveDependencies` and the `.live` case of `RunReadyApp.swift` never reference `DemoSession`, `DemoRoot` or `DemoDependencies`), with the `#Preview` block stripped before matching. State that `import DemoData` in `LaunchGateView.swift` is an accepted preview-only use.
- **Decision**: PENDING

### F2 — Checklist order cannot satisfy AC-6, AC-13, AC-14 and AC-8 in one sitting
- **Severity**: WARNING
- **Impact**: MEDIUM — the human gets stuck mid-session or records a pass for the wrong thing
- **Dimension**: Blind Spots
- **Location**: Phase 3, P3, `context/release/pilot-checklist.md`
- **AC**: AC-13
- **Detail**: (a) Step 2 grants Health access at the first prompt, then step 3 needs access denied. iOS shows the prompt once, so denial now needs Settings. Deny at the prompt in step 2 instead, then grant in step 4. (b) Step 5 reads "all five rating labels" and checks rating controls at the largest text size (AC-13, AC-14), but a live rating card exists only after a detected run (step 7). On a physical iPhone, step 5 can reach only Demo Mode. Move the rating-card part after step 7, or say it is done on the Demo rating card on the device. (c) Step 6 installs "the next build over the first" (AC-8) but step 0 uploads one build. A second build, and TestFlight processing, is a gap of up to hours inside a "one sitting" session. State that two builds are uploaded in step 0, or move AC-8's upgrade half to a separate session. (d) AC-5 spans steps 7 and 8 and the next morning, so "steps and ACs map one to one" is wrong as written.
- **Fix**: Reorder to: install, deny at the prompt, Today explains, grant in Settings and refresh, relaunch, run, rating card, VoiceOver and largest text on the live card, background run, airplane mode; upgrade-over-install as its own later session with two builds from step 0. Reword the mapping sentence.
- **Decision**: PENDING

### F3 — AC-3 week-change step has no assertion and the Tuesday start is unproven
- **Severity**: WARNING
- **Impact**: MEDIUM — the flow can pass without showing the week change, or fail on its first run
- **Dimension**: End-State Alignment
- **Location**: Phase 3, P3, `.maestro/flows/pilot-journey.yaml`
- **AC**: AC-3
- **Detail**: AC-3 needs a week change. The contract says only "edit week days and save, Week shows the change", with no identifier or text. The editor is opened from `today.editWeek` (`.maestro/flows/week-edit-demo.yaml`), not from the Week tab. The flow starts with onboarding on the default `keep` fixture; `onboarding-demo.yaml` notes the Demo clock is a Tuesday and the saved plan runs Wed to Fri, so Today may be unscheduled and offer no usable "Finish a run" and rating card. The plan answers this with "the step adjusts the order", which leaves a possible P3 failure to the implementer. The session is continuous (`DemoRoot.resolve` keeps one session per fixture, `AppRouter.beginDemoOnboarding` and `.demo(.keep)` share it), which is good.
- **Fix**: Specify the sequence and assertions: save onboarding with a plan that includes the Demo day, assert `today.headline`, finish run, Later, rate Heavy, Next day, assert `today.factors` and "Yesterday felt heavy.*"; then `today.editWeek`, change days, save, assert the Today result and the `week.session.*` ids for the new week. State the chosen weekdays.
- **Decision**: PENDING

### F4 — Scan script can match itself or tracked files
- **Severity**: OBSERVATION
- **Impact**: LOW — fixable at implementation
- **Dimension**: Blind Spots
- **Location**: Phase 2, P2, `scripts/release/scan-tracked-files.sh`
- **AC**: AC-9
- **Detail**: Today's tracked files give zero hits for the listed credential shapes (checked: `AKIA`, `ghp_`, `xox`, bearer, private-key, health file types; `Config/Secrets.example.xcconfig` holds placeholders only; `cp-qa.mjs` holds the patterns as regex source, which do not match themselves). The new script and its self-test are tracked, so planted sample literals in the script would trip the scan. The plan does not say the samples are built at run time or that the script excludes itself.
- **Fix**: Build samples at run time from split strings, and keep a test that proves a planted sample fails. The scan does fail on a hit and on a tracked `Secrets.xcconfig`.
- **Decision**: PENDING

### F5 — The Watch smoke test is built but not run
- **Severity**: OBSERVATION
- **Impact**: LOW — no wrong behaviour expected
- **Dimension**: Blind Spots
- **Location**: Phase 1, P1, `scripts/release/verify-release-config.sh`
- **AC**: AC-2
- **Detail**: AC-2 says the Watch target still builds, and `build-for-testing` proves that. `WKCompanionAppBundleIdentifier` (`project.yml`, Watch target) only matters at install or App Store validation of an embedded watch app. Building the standalone Watch scheme and running its UI test never needed the iPhone dependency. The smoke test would still run if the owner wants it.
- **Fix**: Optional: run `test` instead of `build-for-testing` for the Watch scheme.
- **Decision**: PENDING
