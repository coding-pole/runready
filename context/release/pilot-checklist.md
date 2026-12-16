# RunReady pilot checklist

For the owner, alone, with one iPhone. Record pass or fail only. Write no health values, and attach no screenshot or log that shows real data.

Agent-run checks (ACs 2, 3, 4, 9, 15) are commands in `scripts/release/`. Run them before each upload:
`sh scripts/release/verify-release-config.sh`, `sh scripts/release/run-pilot-journey.sh`, `sh scripts/release/run-profile-checks.sh`, `sh scripts/release/scan-tracked-files.sh`, `sh scripts/release/check-live-path.sh`.

Needs-first notes: Step 0 needs an app icon image, an Apple Developer account, a distribution certificate and App Store Connect. Nothing in Session 1 works until Step 0 is done. Steps marked (signed build) cannot be proven by an unsigned archive.

## Step 0. Prepare and upload (once)

| # | Do this | Expected | Pass | Fail |
| --- | --- | --- | --- | --- |
| 0.1 | Put your 1024 x 1024 app icon image in `RunReady/Assets.xcassets/AppIcon.appiconset` and name it in that folder's `Contents.json`. | `verify-release-config.sh` no longer prints PENDING-HUMAN for the icon. | [ ] | [ ] |
| 0.2 | Copy `Config/Signing.example.xcconfig` to `Config/Signing.xcconfig` and set your team ID. Never commit that file. | The file stays untracked. | [ ] | [ ] |
| 0.3 | In your Apple Developer account, register `dev.runready.app` with the HealthKit capability (including background delivery). Create the App Store Connect app record. | The app record exists. | [ ] | [ ] |
| 0.4 | Run `sh scripts/release/verify-release-config.sh`. | No FAIL line. | [ ] | [ ] |
| 0.5 | Archive and upload build 1 (distribution certificate needed). | Build 1 finishes processing in TestFlight. | [ ] | [ ] |
| 0.6 | Confirm the entitlements on the signed build: run `codesign -d --entitlements - <the exported or archived .app>` on the signed archive. | It lists the HealthKit entitlement and the background-delivery entitlement. An unsigned archive cannot show them. | [ ] | [ ] |
| 0.7 | Raise `CURRENT_PROJECT_VERSION` to 2 in `project.yml`, run `xcodegen generate`, archive and upload build 2. | Build 2 finishes processing. | [ ] | [ ] |
| 0.8 | Add yourself and the testers in TestFlight. Answer the export compliance question: no non-exempt encryption (matches `ITSAppUsesNonExemptEncryption`). | Build 1 is installable. | [ ] | [ ] |

## Session 1. One sitting on the physical iPhone

| # | Do this | Expected | Pass | Fail |
| --- | --- | --- | --- | --- |
| 1 | Install build 1 from TestFlight on a clean iPhone and launch it. | Welcome shows with no sign-in. No workout is needed to reach Today. The first install shows the Health permission prompt. | [ ] | [ ] |
| 2 | At the first Health prompt, deny access. Open Today. | Today names the missing inputs and says it is a gap, not a bad sign. No stale result, and no poor-recovery wording. | [ ] | [ ] |
| 3 | In Settings, Health, Data Access, grant RunReady read access. Return to the app and refresh. | The result appears. | [ ] | [ ] |
| 4 | With access granted, open Today. | A recommendation appears with its factors from your history. | [ ] | [ ] |
| 5 | Do a real run. After Health syncs, open the app. Leave a second run for step 11. | One rating card appears for that run. This is the first-detection check (known gap, not testable in a simulator). | [ ] | [ ] |
| 6 | Turn VoiceOver on. Go over Today, then the rating card. | Order read: the action, the reason, then the five rating labels. | [ ] | [ ] |
| 7 | Set the largest accessibility text size. Open Today and the rating card. | Every recommendation and rating control stays reachable. Then set size back to your normal one. | [ ] | [ ] |
| 8 | Turn airplane mode on. Open Today. Rate the card. Force-quit and reopen. Turn airplane mode off. | The recommendation loads, the rating saves and is still there after reopening. | [ ] | [ ] |
| 9 | Force-quit and relaunch. Then install build 2 over build 1 from TestFlight and relaunch. | Profile and plan are still there after both. | [ ] | [ ] |
| 10 | In Health, delete the run you rated in step 5, then open Today. | The deleted run no longer appears on Today. | [ ] | [ ] |
| 11 | Background workout detection: after the second run from step 5, do not open the app until the next time you open build 2. Open it. | A rating card for the second run is there. Note which of the two ingestion paths (background delivery or open-time check) delivered it. They cannot be told apart from the app, so record only pass or fail. (Background delivery needs the signed build.) | [ ] | [ ] |
| 12 | Demo Mode badge: on Welcome choose Try Demo, then tap the Demo badge on Today with one thumb. | The menu opens easily on the first or second tap. The target feels at least 44 pt. | [ ] | [ ] |
| 13 | Rotate the phone on Today. | Nothing breaks or hides a control. | [ ] | [ ] |
| 14 | Note which path produced the recommendation text. | Either the on-device model text or the template text is fine. Pass if either shows a reason. | [ ] | [ ] |

## Next morning

| # | Do this | Expected | Pass | Fail |
| --- | --- | --- | --- | --- |
| N1 | Open Today the morning after step 8. | The saved rating's factor appears in the recommendation. | [ ] | [ ] |

## Runner sessions (three target runners)

Each runner uses the synthetic Demo journey (Try Demo) with no coaching from you. Time them with a stopwatch.

| Runner | Names the Today action and its reason within 15 seconds | Rates a run | Changes an available day | Mixes up missing data with poor recovery? | Pass | Fail |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | [ ] | [ ] | [ ] | [ ] yes [ ] no | [ ] | [ ] |
| 2 | [ ] | [ ] | [ ] | [ ] yes [ ] no | [ ] | [ ] |
| 3 | [ ] | [ ] | [ ] | [ ] yes [ ] no | [ ] | [ ] |

If a runner mixed up missing data with poor recovery, fix the copy, then retest that same runner and record whether they now explain the difference. Mark not applicable if nobody did.

## Walkthrough recording

Run `sh scripts/release/record-walkthrough.sh`, then watch `.build/walkthrough/pilot-journey.mov`. It must show the whole journey and the incomplete-data branch. Never commit the file.

Confirmed: [ ] pass [ ] fail

## AC-to-step table

| AC | Where | Pass | Fail | Date |
| --- | --- | --- | --- | --- |
| AC-1 | Session 1 steps 1 and 4 | [ ] | [ ] | |
| AC-2 | Command: `verify-release-config.sh` (entitlements on the signed build: step 0.6) | [ ] | [ ] | |
| AC-3 | Command: `run-pilot-journey.sh` | [ ] | [ ] | |
| AC-4 | Command: `run-profile-checks.sh` | [ ] | [ ] | |
| AC-5 | Session 1 steps 5 and 8, and Next morning N1 | [ ] | [ ] | |
| AC-6 | Session 1 steps 2 and 3 | [ ] | [ ] | |
| AC-7 | Session 1 step 8 | [ ] | [ ] | |
| AC-8 | Session 1 step 9 | [ ] | [ ] | |
| AC-9 | Command: `scan-tracked-files.sh` | [ ] | [ ] | |
| AC-10 | Runner sessions | [ ] | [ ] | |
| AC-11 | Runner sessions, confusion check and retest | [ ] | [ ] | |
| AC-12 | Walkthrough recording | [ ] | [ ] | |
| AC-13 | Session 1 step 6 | [ ] | [ ] | |
| AC-14 | Session 1 step 7 (and the Demo badge target in step 12) | [ ] | [ ] | |
| AC-15 | Command: `check-live-path.sh` | [ ] | [ ] | |

Known gaps no simulator can close: background workout detection (step 11), first-install permission then detection (steps 1 to 5), the signed entitlements (step 0.6), and the Demo badge hit area (step 12).
