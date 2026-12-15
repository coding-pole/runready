# Apply the approved design to Welcome, Health access and Today

## Outcome

Welcome, Health access and Today look like the approved design in light and dark appearance. The design tokens and shared components exist once in Swift, so later UI tickets reuse them.

## Scope

* One shared Swift set of the design tokens from `context/design/design-system/tokens.json`: colour with a light and a dark value, type, spacing and corner radius.
* The shared components these screens need: chunky button, card, chip, notice, badge and background shapes.
* Restyle Welcome (S-01), Health access (S-02, S-21, S-22, S-23) and the Today states that exist in code: loading, ready with Keep, Reduce and Rest, incomplete data, failed, check Health access and not enough history (S-07 to S-13, S-20, S-24).
* Restyle the Today no-plan state (S-14). Its "Plan my week" button needs the onboarding of RUN-10, so RUN-10 adds that button.
* Apply the copy the frames change for these screens, such as "Go run." for Keep. The readiness category stays visible as text.

## Exclusions

* Onboarding, Week, rating and completed-run screens (RUN-10, RUN-11, RUN-12).
* Any change to recommendation logic or to the RationaleTemplate text.
* The Watch app.
* A Week tab or any new navigation.
* The app icon.
* Motion, except the button press.

## Acceptance Criteria

* **AC-1** Each listed state matches its frame in light and dark appearance *(verify: manual)*
* **AC-2** Every colour in these views comes from the shared tokens, with no hard-coded colour values *(verify: manual)*
* **AC-3** The theme follows the suggestion (Keep, Reduce, Rest), not the readiness category *(verify: test)*
* **AC-4** The readiness category and the suggestion are each shown as text, never by colour alone *(verify: manual)*
* **AC-5** Incomplete data and not enough history show a data-completeness message and no readiness category *(verify: test)*
* **AC-6** At the largest accessibility text size, the recommendation and rationale show without truncation *(verify: manual)*
* **AC-7** The existing accessibility identifiers are unchanged, and the existing tests and Maestro flows pass, with test text updated only where the copy changed on purpose *(verify: test)*
* **AC-8** The Demo badge and the disclaimer are still shown *(verify: manual)*

## Technical Notes

Design reference: `context/design/README.md` and the frames in `context/design/screens/`. Take the theme and copy from `screens.json` and the values from `tokens.json`; do not sample colours from the images. Dependencies: RUN-8, RUN-9 and RUN-17. Release capability references: FR-008, FR-009 and FR-014. E-1. NFR-1 and NFR-2 apply. Existing views are in `RunReady/Features/Welcome`, `HealthAccess` and `Today`. Keep the existing `A11yID` identifiers.

## Open Questions

None.

```cp-meta
epic: E-1
dependencies: ["RUN-17","RUN-8","RUN-9"]
doc_refs: ["nfr.md#requirements","releases/mvp.md#e-1"]
design_refs: ["context/design/README.md","context/design/design-system/tokens.json","context/design/screens/SCREENS.md"]
light_candidate: false
```
