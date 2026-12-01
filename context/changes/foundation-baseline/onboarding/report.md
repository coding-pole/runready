---
change_id: foundation-baseline
profile_sha256: "sha256:c7def8ad6708e847df63e7fc97171c86460fd89dc2307d208fe99fe4237a7d20"
---

# Onboarding report: RunReady (greenfield)

## Summary

Replaced the installed template profile (`template: true`, npm commands) with a profile for the scaffold that cp-bootstrapper committed: an XcodeGen iOS + watchOS project with the local Swift package `RunReadyKit`. The `.xcodeproj` is git-ignored, so `bootstrap` regenerates it with `xcodegen generate`.

- `full_check`: `xcrun swift test --package-path Packages/RunReadyKit`, the package tests (Domain and Data), where this run's decision core lands. It is one of the commands cp-bootstrapper verified, as the greenfield gate requires.
- `build`: `xcodebuild … -scheme RunReady … test` on iPhone 18 Pro (iOS 27.2). It builds the iOS app with the embedded Watch app and runs the ViewModel tests.
- `lint`: `swiftlint --strict` chained with `swift-format lint --strict`.
- `targeted_test`: runs the package test module that contains the target file (`--filter "^<Module>\."`, the module taken from the file's folder). It was run against `Packages/RunReadyKit/Tests/DomainTests/LocalDayTests.swift` and ran that module's test.
- `paths`: sources are the package `Sources`, the two app folders, `project.yml` and `Config/`. Tests are the package `Tests`, `RunReadyTests`, `RunReadyWatchUITests` and `.maestro`.
- `protected_paths`: `.cp/**` and the git-ignored `Config/Secrets.xcconfig`. There is no CI and no CODEOWNERS (`ci: { provider: none }`, per tech-stack.md). No `qa` block: the app is not served to a browser.
- Swift commands go through `xcrun` (Xcode 27.2, Swift 6.4.2), because the swiftly Swift 6.3 toolchain first on PATH fails against the macOS 28 SDK (`unknown argument: '-target-arch-variant'`).

All five commands exited 0, and no tracked file changed while they ran.

## Gaps

- none

## Known limits (not failures)

- `full_check` covers only the package tests. The iOS build and tests run as `build`, and the linters run as `lint`, both of which the runner re-runs at the gate. Neither the Watch UI smoke test nor the Maestro flows are part of any profile command (they need booted simulators). A later change could add one script that chains all checks and then re-onboard with it as `full_check`.
- `targeted_test` runs a whole test module, not one file, because Swift Testing filters by test identifier, not by file.
- The simulator name in `build` is pinned to an installed device (iPhone 18 Pro, iOS 27.2). Update it if that runtime is removed.
