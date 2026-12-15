<h1 align="center">RunReady</h1>

<p align="center"><strong>Keep the run, go easier, or take a rest day.</strong></p>

<p align="center">A native iPhone app that uses Apple Health and on-device AI to explain how to adapt today’s workout.</p>

<p align="center"><code>Swift 6</code> · <code>SwiftUI</code> · <code>HealthKit</code> · <code>Apple Foundation Models</code></p>

## Keep, reduce, or rest

| Keep the plan | Reduce the effort | Rest today |
| :---: | :---: | :---: |
| <img src="context/design/screens/png/S-07-light.png" width="230" alt="Purple design preview with Go run headline and an easy run recommendation"> | <img src="context/design/screens/png/S-08-dark.png" width="230" alt="Dark terracotta design preview with Go easy headline and a shorter run recommendation"> | <img src="context/design/screens/png/S-09-light.png" width="230" alt="Teal design preview with Rest up headline and a recommendation to skip the planned run"> |

*Approved design previews for the Today screen.*

## Screenshots from the prototype

| Today’s recommendation | Plan preview | Weekly schedule |
| :---: | :---: | :---: |
| <img src="context/portfolio/screenshots/today.png" width="195" alt="Demo Today screen recommending that the runner keep the planned workout, with an explanation"> | <img src="context/portfolio/screenshots/plan-preview.png" width="195" alt="Demo onboarding preview of a weekly schedule before saving"> | <img src="context/portfolio/screenshots/week.png" width="195" alt="Demo Week screen showing the saved running schedule"> |

*Captured on an iPhone 18 Pro simulator in Demo Mode using synthetic data.*

## How it works

1. **Start with a plan.** Choose a goal, how often you want to run, and which days you have available. RunReady previews the week and saves the plan locally with SwiftData.
2. **Compare recovery with your own baseline.** With permission, HealthKit supplies heart rate variability, resting heart rate, sleep, and workouts. When there’s too little history, Today explains which data is missing.
3. **Make a decision on the device.** Rules produce a readiness category, contributing factors, and a suggested action. Apple Foundation Models can choose **keep**, **reduce**, or **rest**. The app accepts its decision only when it cites a factor from the rules. If the model is unavailable or its output fails validation, the app uses the rules’ suggestion and a template explanation.

Health data stays on the device. RunReady requires no account or backend. Demo Mode uses a fixed clock, synthetic health inputs, and a deterministic decision provider.

## Built with cp-harness

RunReady is a solo portfolio project intended for open-source release. It tests **cp-harness**, an agentic delivery workflow that turns approved requirements into scoped changes with recorded plans, reviews, and verification evidence. Integrating HealthKit and Apple Foundation Models gave the harness two native Apple frameworks to work with. [cp-harness](https://github.com/coding-pole/cp-agentic-harness) · [Example delivery record](context/changes/run-10-onboarding-creates-a-saved-weekly-plan/)

The iPhone prototype includes the daily recommendation, Apple Health access, onboarding, and a read-only weekly plan. Weekly availability edits and post-run ratings are in the MVP scope. The Apple Watch companion and external activity imports are planned for later releases. [MVP scope](context/product/releases/mvp.md) · [Design gallery](context/design/screens/SCREENS.md)

## Run locally

Use Xcode 27.2 with an iOS 27 simulator runtime and install XcodeGen.

```bash
brew install xcodegen
xcodegen generate
open RunReady.xcodeproj
```

Run the **RunReady** scheme on an iPhone simulator. Choose **Try Demo** to walk through onboarding, or add `-demoMode` as a scheme launch argument to go straight to Today. Add `-fixture reduce`, `-fixture rest`, or `-fixture missingSleep` to try other states.

```bash
xcrun swift test --package-path Packages/RunReadyKit
```

The local `RunReadyKit` Swift package keeps the recommendation and planning rules separate from Apple framework adapters and Demo Mode fixtures. Swift Testing covers the package, and Maestro exercises the iPhone flows. [Architecture](context/tech/architecture.md) · [AI decision policy](context/changes/foundation-baseline/discovery/adr/ADR-1-ai-decides-with-cited-rules-factors.md) · [Maestro flows](.maestro/flows/)
