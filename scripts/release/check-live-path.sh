#!/bin/sh
# AC-15: the live path never resolves Demo Mode. A static guard with its own self-test, then the Swift test.
# Usage: check-live-path.sh [--self-test | --static-only]. The default run: self-test, static guard, app test.

WORDS='DemoData|DemoSession|DemoFixture|DemoRoot|DemoDependencies'
LIVE_FILE=RunReady/Composition/LiveDependencies.swift
DATA_DIR=Packages/RunReadyKit/Sources/Data
PACKAGE=Packages/RunReadyKit/Package.swift
APP_FILE=RunReady/RunReadyApp.swift

# Drops #Preview blocks: a one-line block, or everything up to the closing brace in column 0.
strip_previews() {
  awk '
    skipping { if ($0 == "}") skipping = 0; next }
    /^#Preview/ { if ($0 !~ /\}[[:space:]]*$/) skipping = 1; next }
    { print }
  ' "$1"
}

# The launch gate and live cases of RunReadyApp: the .healthAccess and .onboarding cases are left out.
live_cases() {
  awk '
    /case \.launchGate:/ { on = 1 }
    /case \.healthAccess:/ { on = 0 }
    /case \.live:/ { on = 1 }
    /case let \.demo/ { if (on) { exit } }
    on { print }
  ' "$1"
}

# guard <root>: prints one line per violation and returns 1 when there is any.
guard() {
  root=$1
  bad=0
  [ -f "$root/$LIVE_FILE" ] || { echo "missing: $LIVE_FILE"; return 1; }
  [ -d "$root/$DATA_DIR" ] || { echo "missing: $DATA_DIR"; return 1; }
  if strip_previews "$root/$LIVE_FILE" | grep -q -E "$WORDS"; then echo "$LIVE_FILE: names a Demo type"; bad=1; fi
  for f in $(find "$root/$DATA_DIR" -name '*.swift' | sort); do
    if strip_previews "$f" | grep -q -E "$WORDS"; then echo "${f#"$root"/}: names a Demo type"; bad=1; fi
  done
  if awk '/^ *name: "Data",/ { on = 1 } on { print } on && /\]\)/ { exit }' "$root/$PACKAGE" | grep -q 'DemoData'; then
    echo "$PACKAGE: the Data target depends on DemoData"; bad=1
  fi
  if live_cases "$root/$APP_FILE" | grep -q -E "$WORDS"; then echo "$APP_FILE: a live or launch-gate case names a Demo type"; bad=1; fi
  if [ -z "$(live_cases "$root/$APP_FILE")" ]; then echo "$APP_FILE: no live cases found, the guard cannot read it"; bad=1; fi
  return $bad
}

self_test() {
  T=$(mktemp -d) || return 1
  trap 'rm -rf "$T"' EXIT
  status=0
  fresh() {
    rm -rf "$T/copy"; mkdir -p "$T/copy/$(dirname "$LIVE_FILE")" "$T/copy/$(dirname "$APP_FILE")" "$T/copy/$(dirname "$PACKAGE")" "$T/copy/$(dirname "$DATA_DIR")"
    cp "$LIVE_FILE" "$T/copy/$LIVE_FILE"; cp "$APP_FILE" "$T/copy/$APP_FILE"; cp "$PACKAGE" "$T/copy/$PACKAGE"
    cp -R "$DATA_DIR" "$T/copy/$(dirname "$DATA_DIR")/"
  }
  fresh
  if guard "$T/copy" >/dev/null; then echo "self-test clean copy passes"; else echo "self-test clean copy FLAGGED"; status=1; fi
  expect_fail() { # <label>
    if guard "$T/copy" >/dev/null; then echo "self-test MISSED: $1"; status=1; else echo "self-test flagged: $1"; fi
  }
  fresh; printf '\nlet planted = Demo%s()\n' "Session" >>"$T/copy/$LIVE_FILE"; expect_fail "Demo type in the live composition"
  fresh; printf '\nlet planted = Demo%s()\n' "Fixture" >>"$T/copy/$DATA_DIR/DataModule.swift"; expect_fail "Demo type in Data"
  fresh; sed -i '' 's/dependencies: \["Domain", /dependencies: ["Domain", "DemoData", /' "$T/copy/$PACKAGE"; expect_fail "Data target depends on DemoData"
  fresh; sed -i '' 's/^\( *\)case \.live:/\1case .live:\n\1    _ = Demo'"Root"'()/' "$T/copy/$APP_FILE"; expect_fail "Demo type in the live case of RunReadyApp"
  fresh; printf '\n#Preview { Demo%s() }\n' "Session" >>"$T/copy/$LIVE_FILE"
  if guard "$T/copy" >/dev/null; then echo "self-test preview-only use is accepted"; else echo "self-test preview-only use FLAGGED"; status=1; fi
  return $status
}

mode=${1:-}
cd "$(dirname "$0")/../.." || exit 1

if [ "$mode" != "--static-only" ]; then
  self_test || { echo "live-path guard self-test FAILED"; exit 1; }
  [ "$mode" = "--self-test" ] && { echo "live-path guard self-test passed"; exit 0; }
fi
guard . || { echo "live-path guard FAILED"; exit 1; }
echo "live-path guard passed"
[ "$mode" = "--static-only" ] && exit 0

xcodegen generate >/dev/null 2>&1 || { echo "xcodegen generate FAILED"; exit 1; }
SIM='iPhone 18 Pro'
xcrun simctl list devices available | grep -q "$SIM (" ||
  SIM=$(xcrun simctl list devices available | grep 'iPhone' | head -n 1 | sed -E 's/^ *(.*) \([0-9A-F-]{36}\).*/\1/')
xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination "platform=iOS Simulator,name=$SIM" \
  -derivedDataPath .build/DerivedData -only-testing:RunReadyTests/ReleaseLivePathTests test >.build/live-path-test.log 2>&1 ||
  { echo "ReleaseLivePathTests FAILED (see .build/live-path-test.log)"; exit 1; }
echo "ReleaseLivePathTests passed"
