# RunReady wireframes

Lo-fi wireframes for the iPhone and Apple Watch MVP screens, agreed on 2026-12-07. Open `wireframes.html` in a browser.

Based on PRD v2 (`context/foundation/prd.md`) and architecture D-13 (navigation) and D-19 (UI testability). Frames are annotated with routes, `A11yID`s and FR IDs.

## Decisions

| Topic | Decision |
| --- | --- |
| Onboarding | Welcome (with "Try with demo data") → Apple Health permission → Goal → Runs per week → Available days → "Your week" preview → Today. Strava is connected later, in Settings. |
| Goal | A single-choice radio list: "Stay fit" or "Train for a race". When race is picked, a "Your race" group appears with distance (5K / 10K / Half / Marathon), target time and race date. |
| Workout | Type + duration. A race goal adds a pace for each workout, and "Stay fit" uses effort words. Reduce shows a concrete smaller workout, with the planned one struck through. |
| Race date | A countdown header ("9 weeks to 10K · target 48:00") and a lighter taper week before the race. |
| Readiness category | Ready / Moderate / Recovering (Domain `high` / `moderate` / `low`), shown as a shape plus a word, never as a score. |
| Factors | The rationale plus the top 3 factors on Today. "All factors" pushes Factor detail, which shows every factor and a 28-day normal-band chart. |
| Attribution | The UI doesn't say whether the AI or the rules made the call. "Not medical advice" is always shown. |
| Incomplete data | The planned workout + "go by feel" + a checklist of what's missing. The card is dashed and neutral, with no category and no suggestion. |
| Weekly check-in | A "Plan your week" card on Today from Monday, which opens a sheet: runs this week, days, an "Unusual week" toggle. Skip keeps last week. |
| Mid-week edit | Availability toggles in the Week tab, and "Can't train today" on Today (confirm → rest day + Undo). The days left in the week are re-planned and a diff is shown. |
| Rating | 3 labelled faces: Hard / OK / Good, stored as 2 / 3 / 4 on the Domain 1–5 scale, so the decision core doesn't change. "Hard" (≤ 2) pushes toward rest, and "Good" (≥ 4) never pushes toward keep. One tap saves. The prompt appears as a notification with actions and a card on Today. Both clear once the run is rated on either device. |
| Demo Mode | "Try with demo data" on Welcome, a DEMO pill in the nav bar, and a scenario picker plus "Exit Demo Mode" in Settings. |
| Watch | One scrolling Today screen (+ an incomplete-data variant). When a run is waiting for a rating, the rating prompt sits on top, followed by a "Thanks" confirmation. No complication. |

## Follow-ups

- **PRD revision to v3 (`cp-prd`)**. Don't edit `prd.md` by hand. The revision should cover:
  1. **Race goal and paces (FR-001, FR-003, Non-Goals).** The goal is "Stay fit" or "Train for a race" (distance, target time, race date). The target time sets a pace for each workout, and the race date drives a countdown and a lighter taper week. This goes beyond the weekly sketch in FR-003 and the "no race periodization" non-goal, so either narrow that non-goal or record an ADR.
  2. **Three-option rating (FR-010, FR-011, US-01).** The one-tap rating has three options (Hard / OK / Good), stored as 2 / 3 / 4 on the 1–5 scale. The reasons: the rules only tell apart ≤ 2, 3 and ≥ 4, three options fit the Watch, and they fit the iOS notification actions. The PRD should state the options so the iPhone, the Watch and the notification stay consistent.
- **Planning (M-3/S-2)**: decide what the "Unusual week" toggle changes in the sketch.
