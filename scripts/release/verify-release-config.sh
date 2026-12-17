#!/bin/sh
# AC-2: proves the unsigned Release archive of RunReady is upload-ready and carries no Watch app.
# Prints PASS, FAIL or PENDING-HUMAN per check. Exits non-zero on any FAIL. Never signs or uploads.
cd "$(dirname "$0")/../.." || exit 1
ROOT=$(pwd)
ARCHIVE="$ROOT/.build/Archive/RunReady.xcarchive"
DERIVED="$ROOT/.build/ArchiveDerived"
FAILED=0

pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; FAILED=1; }

xcodegen generate >/dev/null 2>&1 || { echo "FAIL xcodegen generate"; exit 1; }

rm -rf "$ROOT/.build/Archive" "$DERIVED"
if ! xcodebuild -project RunReady.xcodeproj -scheme RunReady -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO archive >"$ROOT/.build/archive.log" 2>&1; then
  echo "FAIL archive (see .build/archive.log)"
  exit 1
fi
APP=$(find "$ARCHIVE/Products/Applications" -maxdepth 1 -name '*.app' | head -n 1)
[ -n "$APP" ] || { echo "FAIL no app in the archive"; exit 1; }
PLIST="$APP/Info.plist"
read_key() { /usr/libexec/PlistBuddy -c "Print :$1" "$PLIST" 2>/dev/null; }

# AC-2: no Watch content in the built app.
if [ -d "$APP/Watch" ]; then fail "no Watch folder in the app"; else pass "no Watch folder in the app"; fi
if find "$APP" -iname '*watchkitapp*' | grep -q .; then fail "no watchkitapp bundle in the app"; else pass "no watchkitapp bundle in the app"; fi
if grep -rIl "watchkitapp" "$APP" 2>/dev/null | grep -q .; then fail "no watchkitapp reference in app text files"; else pass "no watchkitapp reference in app text files"; fi
# grep -I skips binary plists, so every plist is converted to XML on stdout and searched too.
plist_mentions_watch() {
  find "$1" -name '*.plist' -exec sh -c 'plutil -convert xml1 -o - "$0" 2>/dev/null | grep -qi watchkitapp && echo "$0"' {} \; | grep -q .
}
if plist_mentions_watch "$APP"; then fail "no watchkitapp reference in app plists"; else pass "no watchkitapp reference in app plists"; fi

# Device family: iPhone only.
FAMILY=$(/usr/libexec/PlistBuddy -c "Print :UIDeviceFamily" "$PLIST" 2>/dev/null | grep -E '^\s*[0-9]+' | tr -d ' ' | tr '\n' ',')
if [ "$FAMILY" = "1," ]; then pass "device family is iPhone only"; else fail "device family is iPhone only (got: $FAMILY)"; fi

# Export compliance.
if [ "$(read_key ITSAppUsesNonExemptEncryption)" = "false" ]; then pass "ITSAppUsesNonExemptEncryption is false"; else fail "ITSAppUsesNonExemptEncryption is false"; fi

# Usage descriptions: read-only app.
if [ -n "$(read_key NSHealthShareUsageDescription)" ]; then pass "NSHealthShareUsageDescription present"; else fail "NSHealthShareUsageDescription present"; fi
if read_key NSHealthUpdateUsageDescription >/dev/null; then fail "no NSHealthUpdateUsageDescription"; else pass "no NSHealthUpdateUsageDescription"; fi

# Privacy manifest in the bundle.
if [ -f "$APP/PrivacyInfo.xcprivacy" ] && plutil -lint "$APP/PrivacyInfo.xcprivacy" >/dev/null 2>&1; then pass "privacy manifest in the bundle"; else fail "privacy manifest in the bundle"; fi

# Versions.
if [ -n "$(read_key CFBundleShortVersionString)" ] && [ -n "$(read_key CFBundleVersion)" ]; then pass "CFBundleShortVersionString and CFBundleVersion set"; else fail "CFBundleShortVersionString and CFBundleVersion set"; fi

# Entitlements. An unsigned archive embeds none (no .xcent, no __entitlements section), so the archive cannot show them.
# This reads the file the Release configuration points at, and says so: it is a source-level check, not archive proof.
ENTFILE=$(xcodebuild -project RunReady.xcodeproj -scheme RunReady -configuration Release -showBuildSettings 2>/dev/null | sed -n 's/^ *CODE_SIGN_ENTITLEMENTS = //p' | head -n 1)
if [ -n "$ENTFILE" ] && [ -f "$ENTFILE" ]; then
  ENT=$(plutil -p "$ENTFILE" 2>/dev/null)
  echo "$ENT" | grep -q '"com.apple.developer.healthkit" => true' && pass "healthkit entitlement in the Release entitlements file (source check, not in the unsigned archive)" || fail "healthkit entitlement in the Release entitlements file"
  echo "$ENT" | grep -q '"com.apple.developer.healthkit.background-delivery" => true' && pass "background-delivery entitlement in the Release entitlements file (source check, not in the unsigned archive)" || fail "background-delivery entitlement in the Release entitlements file"
else
  fail "Release entitlements file found"
fi

# No signing team tracked.
if git ls-files -z | xargs -0 grep -nE '^[[:space:]]*DEVELOPMENT_TEAM[[:space:]]*[:=][[:space:]]*"?[A-Za-z0-9]{10}"?[[:space:]]*$' 2>/dev/null | grep -q .; then fail "no DEVELOPMENT_TEAM value tracked"; else pass "no DEVELOPMENT_TEAM value tracked"; fi

# App icon image (Q-1: the owner supplies it). With no PNG the check waits for the owner. With a PNG it passes only
# when the built Info.plist names the AppIcon icon, which happens only when Contents.json names the image.
ICONSET=RunReady/Assets.xcassets/AppIcon.appiconset
if ! ls "$ICONSET"/*.png >/dev/null 2>&1; then
  echo "PENDING-HUMAN AppIcon image missing (the owner supplies the 1024 image)"
else
  ICON=$(read_key CFBundleIconName)
  [ -n "$ICON" ] || ICON=$(read_key CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName)
  if [ "$ICON" = "AppIcon" ] && [ -f "$APP/Assets.car" ]; then pass "AppIcon is named in the built Info.plist"; else fail "AppIcon image is not used by the build (name it in $ICONSET/Contents.json)"; fi
fi

# Watch smoke test (AC-2, second half).
WATCH=$(xcrun simctl list devices available | grep 'Apple Watch Series 12 (46mm)' | head -n 1 | sed -E 's/^ *(.*) \(([0-9A-F-]{36})\).*/\2/')
[ -n "$WATCH" ] || WATCH=$(xcrun simctl list devices available | grep 'Apple Watch' | head -n 1 | sed -E 's/^ *(.*) \(([0-9A-F-]{36})\).*/\2/')
if [ -z "$WATCH" ]; then
  echo "NOT-RUN Watch smoke test: no watchOS simulator available"
elif xcodebuild -project RunReady.xcodeproj -scheme RunReadyWatch -destination "platform=watchOS Simulator,id=$WATCH" \
  -derivedDataPath "$ROOT/.build/DerivedData" test >"$ROOT/.build/watch-test.log" 2>&1; then
  pass "Watch smoke test ran and passed"
else
  fail "Watch smoke test (see .build/watch-test.log)"
fi

[ "$FAILED" -eq 0 ] || exit 1
echo "release configuration check complete"
