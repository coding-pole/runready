# RunReady design system

Start with `../README.md`. This file covers the tokens, components and style rules. Open `index.html` to see everything.

## Files

| File | Purpose |
| --- | --- |
| `tokens.json` | Source of truth: colour (light and dark), type, spacing, corner radius, sizes |
| `components.css` | Component styles, used by the page and by the screens |
| `build.py` | Run `python3 build.py` after a token or component change |
| `index.html`, `tokens.css`, `contrast.md` | Generated. Do not edit |
| `nunito-standin.woff2` | Mockup stand-in for SF Pro Rounded. Do not ship it in the app |

## Two modes

- **Signal** is for Today's decision. The `go`, `easy` or `rest` theme fills the screen, with one big headline and one background shape.
- **Quiet** is for Week, editing, loading, errors and missing data. It uses the `neutral` theme. Decision colours appear only on today's card.
- Onboarding and other brand moments use the `go` theme without the arrow.

## Rules

1. Colour and shape follow the decision. Readiness is always a text chip, because it can differ from the decision.
2. Arrow means Go, wave means Go easy, circle means Rest. The dotted ring means no decision. Shapes stay behind content.
3. A screen has at most one main button. Today has none while it shows a decision.
4. Text uses only the pairs in `contrast.md`. Don't fade text with opacity. Chips and cards use `text` on `panel`, disabled buttons `textSoft` on `panel`, notices and links `text` on `bg`, selected choices `onButton` on `button`, and the badge `bg` on `text`.
5. Missing data uses `neutral` and lists only what is missing. It never shows a readiness category.
6. Copy uses only what the app knows. Rest doesn't promise a new date for the run.
7. Touch targets are at least 44 pt.

## Corner radius

| Token | Use for |
| --- | --- |
| `control` (20) | Buttons and choices |
| `card` (22) | Day slots in Week, and notices |
| `panel` (28) | The large cards: workout, rating and lists |
| `pill` | Chips and badges |

The seven-across number and day choices use 15, because they are smaller.

## For SwiftUI

- Use the system rounded design. Scale each size with `@ScaledMetric(relativeTo:)` and the text style named in `scalesWith`.
- `display` stays at 112 and doesn't grow. It may shrink to fit a narrow screen, but it must never truncate. Body text grows and the screen scrolls.
- Use the native iOS tab bar. The one in the mockups is a stand-in.
