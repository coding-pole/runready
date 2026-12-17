# RunReady motion

One motion style for the iPhone app: the owner-approved A variants of the working prototype.

Owner decision, 2026-12-17 (recorded in the ticket, RUN-21): "Go with A - cheerful and energetic are good directions".

| Area | Variant |
| --- | --- |
| Go run | Launch |
| Go easy | Roll in |
| Rest up | Settle |
| Rated run | Hop into place |

The approved prototype is `motion-batch-1.html` in this folder. Its `MOTION` constant holds every number.

## Where the numbers live

`RunReady/Design/DesignMotion.swift` is the one place that holds timing. Views never hold a literal spring, delay or duration. Every animation is a `.spring(duration:bounce:)`, so an interrupted animation keeps its velocity.

## Rules

- Continuity first: one state flows into the next, shared elements travel.
- Rating energy: Flying and Good as given, Okay bounce at most 0.15, Heavy and Wrecked bounce 0 and 1.3x duration.
- Reduce Motion: a short opacity fade from 0.6, with no offset, scale or path change.
- Missing data is never celebrated.

## Screens

Each screen bounces once as it arrives and then stays still.

- Go run, Go easy and Rest up each have their own entrance (Launch, Roll in, Settle). Headline and card title are on screen from the first frame, and buttons take taps at once.
- Today is one persistent scene. Loading, the decision, the rating and the finished run overlap, with no blank frame. The ring shows only on the first load. Missing data, failed and access states only fade.
- A finished run: the chosen row travels into the "Felt good" chip and the title grows into the headline.
- Welcome flows into setup, and setup steps move in the direction of travel. Chosen numbers and days pop once. The plan reveal arrives day by day.
- Week rows keep their day. A run moves with its card to its new day, and a run that has just been done draws its check mark once. Loading and failed states fade.

## Reduce Motion

A short opacity fade from 0.6. No element slides, bounces or scales, the loading ring is still, and presses only dim.

## Haptics

Light impact on main buttons, selection on chips and ratings, and success once when a Flying or Good rating is saved. Heavy and Wrecked never get success.
