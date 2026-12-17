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
