#!/bin/sh
# AC-4: runs the repository profile's full_check, build (iOS test) and lint commands, in order, stopping at the first failure.
# The commands are copied verbatim from .cp/repository-profile.yaml.
cd "$(dirname "$0")/../.." || exit 1
run() { echo "== $1"; sh -c "$1" || { echo "FAILED: $1"; exit 1; }; }
run "xcrun swift test --package-path Packages/RunReadyKit"
run "xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath .build/DerivedData test"
run "swiftlint --strict --quiet && xcrun swift-format lint -r --strict Packages/RunReadyKit/Sources Packages/RunReadyKit/Tests Packages/RunReadyKit/Package.swift RunReady RunReadyWatch RunReadyTests RunReadyWatchUITests"
echo "profile checks passed"
