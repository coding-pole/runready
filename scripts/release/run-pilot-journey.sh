#!/bin/sh
# AC-3: builds RunReady for the simulator, installs it and runs the synthetic pilot journey in Demo Mode.
# Usage: run-pilot-journey.sh [--record <file>]  (record writes a screen video of the run with simctl)
cd "$(dirname "$0")/../.." || exit 1
ROOT=$(pwd)
PATH="$HOME/.maestro/bin:$PATH"
if [ -z "${JAVA_HOME:-}" ] && [ -x /opt/homebrew/opt/openjdk@21 ]; then JAVA_HOME=/opt/homebrew/opt/openjdk@21; export JAVA_HOME; fi
command -v maestro >/dev/null 2>&1 || { echo "maestro not found (expected in ~/.maestro/bin)"; exit 1; }
RECORD=""
[ "${1:-}" = "--record" ] && RECORD=${2:-}

mkdir -p "$ROOT/.build"
xcodegen generate >/dev/null 2>&1 || { echo "xcodegen generate FAILED"; exit 1; }

# The profile's simulator when installed, else the first available iPhone.
SIM_NAME='iPhone 18 Pro'
LINE=$(xcrun simctl list devices available | grep "$SIM_NAME (" | head -n 1)
[ -n "$LINE" ] || { SIM_NAME=$(xcrun simctl list devices available | grep 'iPhone' | head -n 1 | sed -E 's/^ *(.*) \([0-9A-F-]{36}\).*/\1/'); LINE=$(xcrun simctl list devices available | grep "$SIM_NAME (" | head -n 1); }
[ -n "$LINE" ] || { echo "no iPhone simulator available"; exit 1; }
UDID=$(echo "$LINE" | sed -E 's/^.*\(([0-9A-F-]{36})\).*$/\1/')

xcodebuild -project RunReady.xcodeproj -scheme RunReady -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath "$ROOT/.build/DerivedData" build >"$ROOT/.build/journey-build.log" 2>&1 ||
  { echo "build FAILED (see .build/journey-build.log)"; exit 1; }
APP=$(find "$ROOT/.build/DerivedData/Build/Products" -path '*iphonesimulator*' -name 'RunReady.app' -maxdepth 4 | head -n 1)
[ -n "$APP" ] || { echo "RunReady.app not found after the build"; exit 1; }

xcrun simctl boot "$UDID" >/dev/null 2>&1 || true
xcrun simctl bootstatus "$UDID" -b >/dev/null 2>&1
xcrun simctl install "$UDID" "$APP" || { echo "install FAILED"; exit 1; }

VIDEO_PID=""
if [ -n "$RECORD" ]; then
  mkdir -p "$(dirname "$RECORD")"
  xcrun simctl io "$UDID" recordVideo --codec h264 --force "$RECORD" >/dev/null 2>&1 &
  VIDEO_PID=$!
  sleep 2
fi

maestro --device "$UDID" test .maestro/flows/pilot-journey.yaml
STATUS=$?

if [ -n "$VIDEO_PID" ]; then
  sleep 5  # let the last screen reach the file before the recorder stops
  kill -INT "$VIDEO_PID" 2>/dev/null
  wait "$VIDEO_PID" 2>/dev/null
  echo "walkthrough recording: $RECORD"
fi
[ "$STATUS" -eq 0 ] && echo "pilot journey passed" || echo "pilot journey FAILED"
exit "$STATUS"
