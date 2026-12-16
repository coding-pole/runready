# RunReady pilot checklist

For the owner, alone, with one iPhone. Record pass or fail only. Write no health values, and attach no screenshot or log that shows real data.

Agent-run checks (ACs 2, 3, 4, 9, 15) are commands in `scripts/release/`. Run them before each upload:
`sh scripts/release/verify-release-config.sh`, `sh scripts/release/run-pilot-journey.sh`, `sh scripts/release/run-profile-checks.sh`, `sh scripts/release/scan-tracked-files.sh`, `sh scripts/release/check-live-path.sh`.

Needs-first notes: Step 0 needs an app icon image, an Apple Developer account, a distribution certificate and App Store Connect. Nothing in Parts A and B works until Step 0 is done. Steps marked (signed build) cannot be proven by an unsigned archive.

Before Part B you need all of these:
- An Apple Watch you wear at night, with at least 14 days of heart rate variability, resting heart rate and sleep in Health, including today's and last night's. Without that history Today shows "Not enough data for a recommendation." or "Still learning your normal." instead of a recommendation, and steps 5, 6, 7, 8 and N1 cannot pass. Wait until the history exists.
- A day to do it that is not the last day of your week. Today and tomorrow must both be in the same week, because the week's plan only covers the days left in it and the new week's check-in opens the next morning.
- Two real runs on that day, recorded on the Watch as running workouts, one in step 9 and one in step 12. Another running workout from the last 7 days must stay in Health for step N2. Run 2 must be opened in the app no later than the end of tomorrow, or no card appears for it.

Do not delete the app between steps. Deleting it erases the plan and ratings, and Part B would need a new day.

## Step 0. Prepare and upload build 1 (once)

| # | Do this | Expected | Pass | Fail |
| --- | --- | --- | --- | --- |
| 0.1 | Put your 1024 x 1024 PNG app icon, with no transparency, in `RunReady/Assets.xcassets/AppIcon.appiconset` and add `"filename" : "<its file name>"` to the image entry in that folder's `Contents.json`. | `verify-release-config.sh` prints PASS for the icon, not PENDING-HUMAN or FAIL. | [ ] | [ ] |
| 0.2 | Copy `Config/Signing.example.xcconfig` to `Config/Signing.xcconfig` and set your team ID. Never commit that file. | The file stays untracked. | [ ] | [ ] |
| 0.3 | In your Apple Developer account, register `dev.runready.app` with the HealthKit capability (including background delivery). Create the App Store Connect app record. | The app record exists. | [ ] | [ ] |
| 0.4 | Run `sh scripts/release/verify-release-config.sh`. | No FAIL line. | [ ] | [ ] |
| 0.5 | Archive and upload build 1 only (distribution certificate needed). Do not upload build 2 yet. | Build 1 finishes processing in TestFlight. | [ ] | [ ] |
| 0.6 | Confirm the entitlements on the signed build: run `codesign -d --entitlements - <the exported or archived .app>` on the signed archive. | It lists the HealthKit entitlement and the background-delivery entitlement. An unsigned archive cannot show them. | [ ] | [ ] |
| 0.7 | Add yourself and the testers in TestFlight. Answer the export compliance question: no non-exempt encryption (matches `ITSAppUsesNonExemptEncryption`). | Build 1 is installable. | [ ] | [ ] |

## Part A. Demo, on a fresh install (before any live setup)

The demo keeps nothing: force-quit the app and reopen it and you are back at Welcome.

| # | Do this | Expected | Pass | Fail |
| --- | --- | --- | --- | --- |
| 1 | Install build 1 from TestFlight on a clean iPhone and launch it. | Welcome shows "Run Ready", "Use my Health data" and "Try the demo", with no sign-in. No workout is needed. | [ ] | [ ] |
| 2 | Tap "Try the demo", answer the questions (goal, number of runs, days; include Tuesday), tap "See my plan", then "Save my plan". On Today, tap the "Demo" badge with one thumb. | Today shows the Demo badge. The menu ("Finish a run", "Next day") opens easily on the first or second tap. The target feels at least 44 pt. | [ ] | [ ] |
| 3 | Rotate the phone on Today. | Nothing breaks or hides a control. | [ ] | [ ] |

## Walkthrough recording

Run `sh scripts/release/record-walkthrough.sh`, then watch `.build/walkthrough/pilot-journey.mov`. It must show the whole journey and the incomplete-data branch. Never commit the file.

Confirmed: [ ] pass [ ] fail

## Runner sessions (three target runners, in the demo)

Do these now, before Part B. Each runner starts from Welcome: force-quit and reopen, then "Try the demo", with no coaching from you. In Today, "Finish a run" in the Demo badge menu gives a run to rate, and the "Edit week" link changes an available day. The demo's today is always a Tuesday, so ask each runner to include Tuesday in the days they pick; otherwise Today has no action to name. Time them with a stopwatch.

The demo has no missing-data screen. At the end of each session, show the runner the last screen of the walkthrough recording ("Your call.", "Not enough data for a recommendation.") and ask: "What does this say about your recovery?" The right answer is that it says nothing, because last night's sleep is missing. If they say they recovered badly, tick yes in the mix-up column.

To do the sessions after Part B, delete the app and reinstall build 1 from TestFlight first, once N2 is done.

| Runner | Names the Today action and its reason within 15 seconds | Rates a run | Changes an available day | Mixes up missing data with poor recovery? | Pass | Fail |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | [ ] | [ ] | [ ] | [ ] yes [ ] no | [ ] | [ ] |
| 2 | [ ] | [ ] | [ ] | [ ] yes [ ] no | [ ] | [ ] |
| 3 | [ ] | [ ] | [ ] | [ ] yes [ ] no | [ ] | [ ] |

If a runner mixed up missing data with poor recovery, fix the copy, then retest that same runner and record whether they now explain the difference. Mark not applicable if nobody did.

## Part B. Live, on the same install (build 1 first)

Do steps 4 to 14 on one day, in order.

| # | Do this | Expected | Pass | Fail |
| --- | --- | --- | --- | --- |
| 4 | Force-quit the app and reopen it, so you leave the demo. On Welcome tap "Use my Health data", read "Read your Health data", tap "Continue", and at the Apple Health prompt turn nothing on. Then answer the setup: a goal, 2 runs, and only today and tomorrow as the days. Tap "See my plan", then "Save my plan". | Today opens on "Check Health access" and says it found no heart rate variability, resting heart rate, sleep or running data, and to check in the Health app that RunReady can read them. No old result, no recovery verdict and no poor-recovery wording. | [ ] | [ ] |
| 5 | In Settings, Health, Data Access and Devices, RunReady, turn on all four categories. Return to the app and tap "Try again". | Today shows a recommendation: "Go run.", "Go easy." or "Rest up." with a reason and factor chips from your history. Either the on-device model's reason or the plain template one passes. | [ ] | [ ] |
| 6 | Turn VoiceOver on. Swipe over Today from the top. | Order read: the action ("Keep today's session", "Reduce: run easy instead" or "Rest: skip today's run"), the reason, then the factor chips. | [ ] | [ ] |
| 7 | Set the largest accessibility text size. Open Today. Scroll all of it. Then set the size back to your normal one. | Every recommendation element and "Edit week" stay reachable. | [ ] | [ ] |
| 8 | Turn airplane mode on. Force-quit the app and reopen it. Turn airplane mode off. | Today loads the recommendation with no network. | [ ] | [ ] |
| 9 | Do a real run with your Watch, as a running workout. After Health syncs, open the app. | Today says "Run done." and shows one card, "How did it feel?", with Flying, Good, Okay, Heavy, Wrecked and "Later". This is the first-detection check (known gap, not testable in a simulator). | [ ] | [ ] |
| 10 | With VoiceOver on, swipe over the card. Then set the largest text size, look at the card, and set it back. | Read order: the question, then the five choices ("Flying, 5 of 5" down to "Wrecked, 1 of 5"). With the large text every choice and "Later" stay reachable. | [ ] | [ ] |
| 11 | Turn airplane mode on. Tap "Good" on the card. Force-quit and reopen the app. Turn airplane mode off. Press Home, and do not swipe the app away again (a force-quit app is not woken for new runs). | After the reopen Today says "You said it felt good." and shows "Felt good". | [ ] | [ ] |
| 12 | Later the same day, do a second real run, as a running workout. Do not open RunReady until step 13. | No check yet. | [ ] | [ ] |
| 13 | Raise `CURRENT_PROJECT_VERSION` to 2 in `project.yml`, run `xcodegen generate`, archive and upload build 2. When TestFlight shows it, update RunReady to build 2 and open it. Tap "Later" on the card. Open the Week tab. | Today shows a card for the second run (background delivery needs the signed build; the app's open-time check also finds it, so either way it passes). The Week tab still shows your plan. | [ ] | [ ] |
| 14 | Force-quit and relaunch. | Today and the Week tab still show your plan. | [ ] | [ ] |

## Next morning (not the last day of your week)

| # | Do this | Expected | Pass | Fail |
| --- | --- | --- | --- | --- |
| N1 | Open Today. | A recommendation appears and one of its factor chips reads "Yesterday felt good". A small card for the second, unrated run may also show; leave it. | [ ] | [ ] |
| N2 | In Health, delete the run you rated in step 9 (the second run stays). Open RunReady. | The chip "Yesterday felt good" is gone. | [ ] | [ ] |

## AC-to-step table

| AC | Where | Pass | Fail | Date |
| --- | --- | --- | --- | --- |
| AC-1 | Part A step 1 and Part B step 5 | [ ] | [ ] | |
| AC-2 | Command: `verify-release-config.sh` (entitlements on the signed build: step 0.6) | [ ] | [ ] | |
| AC-3 | Command: `run-pilot-journey.sh` | [ ] | [ ] | |
| AC-4 | Command: `run-profile-checks.sh` | [ ] | [ ] | |
| AC-5 | Part B steps 9 and 11, and Next morning N1 (N2 checks a deleted run) | [ ] | [ ] | |
| AC-6 | Part B steps 4 and 5 | [ ] | [ ] | |
| AC-7 | Part B steps 8 and 11 | [ ] | [ ] | |
| AC-8 | Part B steps 13 and 14 | [ ] | [ ] | |
| AC-9 | Command: `scan-tracked-files.sh` | [ ] | [ ] | |
| AC-10 | Runner sessions | [ ] | [ ] | |
| AC-11 | Runner sessions, confusion check and retest | [ ] | [ ] | |
| AC-12 | Walkthrough recording | [ ] | [ ] | |
| AC-13 | Part B steps 6 and 10 | [ ] | [ ] | |
| AC-14 | Part B steps 7 and 10 (and the Demo badge target in Part A step 2) | [ ] | [ ] | |
| AC-15 | Command: `check-live-path.sh` | [ ] | [ ] | |

Known gaps no simulator can close: background workout detection (step 13), first-install permission then detection (steps 4 to 9), the signed entitlements (step 0.6), and the Demo badge hit area (Part A step 2).
