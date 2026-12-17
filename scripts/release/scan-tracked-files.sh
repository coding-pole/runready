#!/bin/sh
# AC-9, NFR-1: scans tracked files (git ls-files) for credentials and real health data.
# Prints "<file>: <rule>" per hit, never the matched text. Exits non-zero on any hit.
# Usage: scan-tracked-files.sh [--self-test | --scan-only]. The default run does the self-test, then the scan.

# scan_repo <dir>: scans the tracked files of the git repository at <dir>. Returns 1 on any hit.
scan_repo() {
  (
    cd "$1" || exit 2
    hits=0
    files=$(git ls-files)
    [ -n "$files" ] || exit 0

    # Rules on file names.
    for f in $files; do
      case "$f" in
        Config/Secrets.xcconfig | */Secrets.xcconfig | Config/Signing.xcconfig | */Signing.xcconfig)
          echo "$f: tracked-local-config"; hits=1 ;;
        export.xml | */export.xml) echo "$f: health-export-file"; hits=1 ;;
        *.fit | *.gpx | *.tcx) echo "$f: workout-track-file"; hits=1 ;;
      esac
    done

    # Rules on content: "<rule>~<extended regex>~<path prefix or empty>".
    while IFS='~' read -r rule regex prefix; do
      [ -n "$rule" ] || continue
      git ls-files -z -- ${prefix:+"$prefix"} | xargs -0 -I{} sh -c '[ -f "$1" ] && printf "%s\n" "$1"' _ {} |
        while IFS= read -r file; do
          if grep -I -q -E -e "$regex" "$file" 2>/dev/null; then echo "$file: $rule"; fi
        done
    done >"$TMP_HITS" <<RULES
private-key-block~-----BEGIN [A-Z ]*PRIVATE KEY-----~
github-token~ghp_[A-Za-z0-9]{20,}~
aws-access-key~AKIA[0-9A-Z]{16}~
slack-token~xox[baprs]-[A-Za-z0-9-]{10,}~
bearer-token~[Bb]earer [A-Za-z0-9._-]{24,}~
strava-client-secret~STRAVA_CLIENT_SECRET[[:space:]]*=[[:space:]]*[0-9a-f]{30,}~
health-record-with-value-and-date~type="HKQuantityTypeIdentifier[A-Za-z]+".*(startDate|creationDate)="[0-9]{4}-[0-9]{2}-[0-9]{2}.*value="[0-9.]+"~
health-number-with-unit~[0-9]+[[:space:]]*(bpm|ms)([^A-Za-z]|$)~context/release
RULES
    if [ -s "$TMP_HITS" ]; then cat "$TMP_HITS"; hits=1; fi
    exit $hits
  )
}

self_test() {
  T=$(mktemp -d) || return 1
  trap 'rm -rf "$T"' EXIT
  mkdir "$T/bad" "$T/clean"
  # Samples are built from fragments here, so no literal sample exists in this file.
  A="-----BEGIN "; B="RSA PRIV"; C="ATE KEY-----"
  printf '%s%s%s\n' "$A" "$B" "$C" >"$T/bad/key.txt"
  printf 'id=%s%s\n' "AK" "IAABCDEFGHIJKLMNOP" >"$T/bad/aws.txt"
  printf 'STRAVA_CLIENT_%s = %s\n' "SECRET" "0123456789abcdef0123456789abcdef01234567" >"$T/bad/strava.txt"
  printf '<Record type="HKQuantity%s" startDate="2024-05-01 07:00:00 +0200" value="%s"/>\n' "TypeIdentifierHeartRate" "61" >"$T/bad/record.txt"
  printf '<HealthData/>\n' >"$T/bad/export.xml"
  mkdir -p "$T/bad/context/release"
  printf 'resting %s %s\n' "58" "bpm" >"$T/bad/context/release/notes.md"
  mkdir -p "$T/bad/Config"
  printf 'X = 1\n' >"$T/bad/Config/Signing.xcconfig"
  (cd "$T/bad" && git init -q && git add -A) || return 1
  out=$(scan_repo "$T/bad")
  status=0
  for expect in "key.txt: private-key-block" "aws.txt: aws-access-key" "strava.txt: strava-client-secret" \
    "record.txt: health-record-with-value-and-date" "export.xml: health-export-file" \
    "notes.md: health-number-with-unit" "Signing.xcconfig: tracked-local-config"; do
    if printf '%s\n' "$out" | grep -q -F -- "$expect"; then echo "self-test flagged: $expect"; else echo "self-test MISSED: $expect"; status=1; fi
  done
  # A clean tree with placeholders passes.
  mkdir -p "$T/clean/Config"
  printf 'STRAVA_CLIENT_SECRET = your-strava-client-secret\n' >"$T/clean/Config/Secrets.example.xcconfig"
  printf 'DEVELOPMENT_TEAM = YOUR_TEAM_ID\n' >"$T/clean/Config/Signing.example.xcconfig"
  printf 'let id = HKQuantityTypeIdentifier.heartRateVariabilitySDNN\n' >"$T/clean/code.swift"
  (cd "$T/clean" && git init -q && git add -A) || return 1
  if scan_repo "$T/clean" >/dev/null; then echo "self-test clean tree passes"; else echo "self-test clean tree FLAGGED"; status=1; fi
  return $status
}

TMP_HITS=$(mktemp)
trap 'rm -f "$TMP_HITS"' EXIT
mode=${1:-}
cd "$(dirname "$0")/../.." || exit 1

if [ "$mode" != "--scan-only" ]; then
  self_test || { echo "scan self-test FAILED"; exit 1; }
  [ "$mode" = "--self-test" ] && { echo "scan self-test passed"; exit 0; }
fi
if scan_repo "$(pwd)"; then
  echo "tracked-file scan passed"
else
  echo "tracked-file scan FOUND hits (file and rule above)"
  exit 1
fi
