# RunReady design

The visual design for the iPhone app. Read this before you build or change any UI.

**Status: approved.** The user approved all 39 frames (S-01 to S-39) on 2026-12-15, for AC-9 in `context/readiness/RUN-17.md`. Tickets can cite them in `design_refs`. A new or changed frame is a draft until the user approves it. Mark it as a draft here.

## Find what you need

| You need | Open |
| --- | --- |
| The screen or state you are building | `screens/SCREENS.md`: find its ID (`S-nn`), then view `screens/png/S-nn-light.png` and `-dark.png` |
| A screen's theme, components and copy | `screens/screens.json` |
| Exact colour, type, spacing and radius values | `design-system/tokens.json` |
| How a component looks and behaves | `design-system/components.css`, or `design-system/index.html` in a browser |
| Style rules | `design-system/README.md` |
| Contrast ratios | `design-system/contrast.md` |
| How the screens move | `motion/README.md`, with the approved prototype `motion/motion-batch-1.html` |

## Build a screen

1. Find the `S-nn` frames for every state in your ticket. If a state has no frame, build it from existing components and report the gap in your handoff.
2. Take the theme from `screens.json` and the values from `tokens.json`. Don't sample colours from the images. If you need a value that isn't there, use the closest existing role and report it in your handoff.
3. No Swift version of the tokens exists yet. The first ticket that applies this design adds one shared set, and later tickets reuse it. Never hard-code the values in a view.
4. Build native SwiftUI. The HTML and CSS are a visual reference, not code to port.
5. Check light mode, dark mode and the largest accessibility text size.

## Which theme

| State in code | Theme | Headline | Shape |
| --- | --- | --- | --- |
| `Suggestion.keep` | `go` | Go run. | Arrow |
| `Suggestion.reduce` | `easy` | Go easy. | Wave |
| `Suggestion.rest` | `rest` | Rest up. | Circle |
| Incomplete data, loading | `neutral` | Your call. / One sec. | Dotted ring |
| Failed, no access, no plan, no run planned, Week, Edit week | `neutral` | Plain title | None |
| Welcome, Health access, onboarding, finished run | `go` | Plain title or short headline | None |

Follow the system light or dark setting. The theme follows the suggestion, never `ReadinessCategory`, because the two can differ.

## Run ratings

| Label | Score |
| --- | --- |
| Flying | 5 |
| Good | 4 |
| Okay | 3 |
| Heavy | 2 |
| Wrecked | 1 |

Show them best first. The accessibility label is the label plus the score: "Flying, 5 of 5", "Good, 4 of 5" and so on.

## What the frames don't decide

- **One story.** Each frame is its own scenario with made-up data. Don't derive a schedule by comparing frames.
- **Behaviour.** The PRD, the release document and your ticket win over a frame. If they disagree, report it.
- **Rationale text.** The sentences in the cards are examples. The real text comes from `RationaleTemplate`, and changing it needs its own ticket.
- **Font.** The frames use Nunito as a stand-in. The app uses the system rounded design (SF Pro Rounded).
- **Tab bar.** The frames use a stand-in. Use the native one.
- **Demo badge.** In Demo Mode, show it at the top right of every screen after Welcome. Only some frames include it.
- **Disclaimer.** Today always shows one when it has a recommendation or a missing-data message.

**Tickets marked "restyle not ticketed":** RUN-8 and RUN-9 built those screens with system styling. Applying this design to them needs a new ticket.

## Change the design

Edit `design-system/tokens.json`, `design-system/components.css` or `screens/build.py`, then run from this folder:

```bash
python3 design-system/build.py
python3 screens/build.py --png   # needs Google Chrome on macOS
```

Don't edit generated files: `index.html`, `tokens.css`, `contrast.md`, `SCREENS.md`, `screens.json` and `png/`. Screen IDs are stable: never renumber them. Use synthetic data only.
