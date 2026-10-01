#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

OUT="${ADBLOCK_HARNESS_DIR:-$PWD/build/adblock-harness}"
mkdir -p "$OUT"
FILTER="$OUT/easylist.txt"
JSON="$OUT/parsed-filters.json"

echo "== Fetch maintained filter source =="
curl -L --fail --silent --show-error --max-time 45 \
  https://filters.adtidy.org/extension/ublock/filters/2.txt -o "$FILTER"
printf 'source_sha256='; shasum -a 256 "$FILTER" | awk '{print $1}'
printf 'source_bytes='; wc -c < "$FILTER" | tr -d ' '

echo "== Parse source and run core assertions =="
scripts/test-core.sh "$FILTER" "$JSON"

echo "== Run deterministic WebKit ad corpus =="
scripts/test-webkit.sh "$FILTER"

echo "== Build/install/launch simulator app =="
xcodebuild -project PinterestClean.xcodeproj -scheme PinterestClean \
  -configuration Debug -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,id=A82CABFB-0D1C-4764-9ADF-7334445BBFAD' \
  -derivedDataPath build/CLI CODE_SIGNING_ALLOWED=NO build \
  > "$OUT/xcodebuild.log"
xcrun simctl install booted build/CLI/Build/Products/Debug-iphonesimulator/PinterestClean.app
xcrun simctl launch booted com.kleja.PinterestClean
grep -q '\*\* BUILD SUCCEEDED \*\*' "$OUT/xcodebuild.log"

if [[ "${1:-}" == "--live" ]]; then
  echo "== Live adblock-tester reachability probe =="
  curl -L --fail --silent --show-error --max-time 30 \
    https://adblock-tester.com/ -o "$OUT/adblock-tester.html"
  grep -qi 'adblock' "$OUT/adblock-tester.html"
  echo "Live page downloaded. DOM scoring remains a manual simulator check."
fi

echo "ADBLOCK HARNESS PASS"
