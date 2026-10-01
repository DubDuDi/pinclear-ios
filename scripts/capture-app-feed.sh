#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
DEVICE="A82CABFB-0D1C-4764-9ADF-7334445BBFAD"
BUNDLE="com.kleja.PinterestClean"
OUT="${1:-build/live-feed.json}"
HTML_OUT="${OUT%.json}.html"

xcodebuild -project PinterestClean.xcodeproj -scheme PinterestClean -configuration Debug \
  -sdk iphonesimulator -destination "platform=iOS Simulator,id=$DEVICE" \
  -derivedDataPath build/CLI CODE_SIGNING_ALLOWED=NO build >/tmp/PinterestClean-live-feed-build.log
grep -q '\*\* BUILD SUCCEEDED \*\*' /tmp/PinterestClean-live-feed-build.log
xcrun simctl terminate "$DEVICE" "$BUNDLE" >/dev/null 2>&1 || true
xcrun simctl install "$DEVICE" build/CLI/Build/Products/Debug-iphonesimulator/PinterestClean.app
CONTAINER=$(xcrun simctl get_app_container "$DEVICE" "$BUNDLE" data)
SOURCE="$CONTAINER/Library/Application Support/PinterestClean/live-feed.json"
rm -f "$SOURCE" "${SOURCE%.json}.html"
xcrun simctl launch "$DEVICE" "$BUNDLE" -PinterestFeedDump >/dev/null
for _ in $(seq 1 30); do
  if [[ -s "$SOURCE" ]] && jq -e '(.cardCount > 0) and (.url | test("/login") | not)' "$SOURCE" >/dev/null 2>&1; then break; fi
  sleep 1
done
if [[ ! -s "$SOURCE" ]]; then
  echo "Timed out waiting for the embedded app feed dump: $SOURCE" >&2
  exit 1
fi
mkdir -p "$(dirname "$OUT")"
cp "$SOURCE" "$OUT"
cp "${CONTAINER}/Library/Application Support/PinterestClean/live-feed.html" "$HTML_OUT" 2>/dev/null || true
jq '{url,title,cardCount,hiddenCards:([.cards[]|select(.hidden)]|length),debug}' "$OUT"
if jq -e '.url | test("/login")' "$OUT" >/dev/null; then
  echo "LIVE FEED NOT AVAILABLE: embedded app is on Pinterest Login; Chrome cookies are not shared." >&2
  exit 2
fi
if [[ "$(jq -r '.cardCount' "$OUT")" == "0" ]]; then
  echo "LIVE FEED NOT AVAILABLE: embedded app reported zero cards." >&2
  exit 3
fi
