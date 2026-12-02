---
change_id: foundation-baseline
starter_id: custom
result: verified
tech_stack_sha256: sha256:fa4386018d5dfc13d0c8beb85d94029e92271e7c4eec4f6a05f0447f5d742990
---

# Bootstrap verification

## Hand-off

- Starter: custom (SwiftUI (Xcode iOS App + watchOS App, generated with XcodeGen), https://developer.apple.com/documentation/swiftui)
- Project name: runready
- Package manager: spm
- Bootstrapper confidence: best-effort · path taken: custom

## Scaffold

- Command: `bash /private/tmp/claude-501/-Users-polszacki-Developer-CodingPole-RunReady/a8ef15eb-c192-4d16-b935-b6b146ac5b8f/scratchpad/gen-runready.sh {name}` (strategy directory-argument), exit 0
- Files placed: 21; dropped (context/, .cp/, .git): 0; conflict siblings: none
- Log: bootstrap/logs/scaffold.log

## Verification commands

| Name | Command | Exit | Log |
| --- | --- | --- | --- |
| generate | `xcodegen generate` | 0 | bootstrap/logs/generate.log |
| package-test | `xcrun swift test --package-path Packages/RunReadyKit` | 0 | bootstrap/logs/package-test.log |
| ios-test | `xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test` | 0 | bootstrap/logs/ios-test.log |
| watch-build | `xcodebuild -project RunReady.xcodeproj -scheme RunReadyWatch -destination 'platform=watchOS Simulator,name=Apple Watch Series 12 (46mm),OS=27.2' -derivedDataPath .build/DerivedData build-for-testing` | 0 | bootstrap/logs/watch-build.log |
| swiftlint | `swiftlint --strict --quiet` | 0 | bootstrap/logs/swiftlint.log |
| swift-format | `xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests` | 0 | bootstrap/logs/swift-format.log |

## Audit

not run

## Hints recorded but not acted on

- deployment_target: testflight · ci_provider: none · ci_default_flow: none · team_size: solo
- quality_override: false · best-effort scaffolding: expect manual steps
- feature flags: has_auth, has_ai, has_background_jobs

## Next steps

The runner commits the scaffold at the bootstrap gate; cp-onboard then proposes the repository profile from these commands. bootstrap/verification.md is rewritten from verification.json by every scaffold and verify run.
