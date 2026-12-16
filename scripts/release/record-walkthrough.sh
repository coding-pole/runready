#!/bin/sh
# AC-12: runs the synthetic pilot journey under a simulator screen recording.
# Writes .build/walkthrough/pilot-journey.mov (git-ignored). The recording is never committed or uploaded.
cd "$(dirname "$0")/../.." || exit 1
OUT="$(pwd)/.build/walkthrough/pilot-journey.mov"
sh scripts/release/run-pilot-journey.sh --record "$OUT"
STATUS=$?
echo "walkthrough file: $OUT"
exit "$STATUS"
