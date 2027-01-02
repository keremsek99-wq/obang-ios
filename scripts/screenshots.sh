#!/bin/bash
# Screenshots every screen on an iOS simulator with the app's debug-only demo mode (-demoScreen).
# Usage: scripts/screenshots.sh <path to Obang.app> <output folder>
set -euo pipefail
APP="$1"
OUT="$2"
BUNDLE=com.keremsekerci.obang
mkdir -p "$OUT"

DEVICE_TYPE=$(xcrun simctl list devicetypes | grep -E "iPhone 1[6-9] Pro \(" | head -1 | sed -E 's/.*\((com\.apple[^)]*)\).*/\1/')
RUNTIME=$(xcrun simctl list runtimes | grep -E "^iOS" | tail -1 | sed -E 's/.* - (com\.apple[^ ]*).*/\1/')
echo "device type $DEVICE_TYPE, runtime $RUNTIME"
UDID=$(xcrun simctl create shots "$DEVICE_TYPE" "$RUNTIME")
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install "$UDID" "$APP"

shoot() {
  local lang="$1" screen="$2" days="$3" name="$4" ago="${5:-2}" who="${6:-Sofia}"
  local locale=en_US
  case "$lang" in
    es) locale=es_MX ;;
    ja) locale=ja_JP ;;
    pt) locale=pt_BR ;;
  esac
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE" \
    -AppleLanguages "($lang)" -AppleLocale "$locale" \
    -demoScreen "$screen" -demoDays "$days" -demoDaysAgo "$ago" -demoName "$who" >/dev/null
  sleep 4
  xcrun simctl io "$UDID" screenshot "$OUT/${name}.png" >/dev/null
  echo "$name"
}

for LANG in ${LANGS:-en es ja pt}; do
  shoot "$LANG" name 0 "${LANG}-01-name"
  shoot "$LANG" seal 0 "${LANG}-02-seal"
  shoot "$LANG" meet 0 "${LANG}-03-meet"
  shoot "$LANG" derive 0 "${LANG}-04-derive"
  shoot "$LANG" build 0 "${LANG}-05-build"
  shoot "$LANG" read 0 "${LANG}-06-read"
  shoot "$LANG" paywall 1 "${LANG}-07-paywall" 0
  shoot "$LANG" reminder 1 "${LANG}-08-reminder" 0
  shoot "$LANG" map 2 "${LANG}-09-map-day3"
  shoot "$LANG" gate 2 "${LANG}-10-gate"
  shoot "$LANG" meetchild 2 "${LANG}-11-meet-child"
  shoot "$LANG" write 2 "${LANG}-12-write"
  shoot "$LANG" recall 2 "${LANG}-13-recall"
  shoot "$LANG" info 6 "${LANG}-14-info"
  shoot "$LANG" buildfinal 6 "${LANG}-15-build-final"
  shoot "$LANG" map 7 "${LANG}-16-map-done" 0
done
shoot en seal 0 "en-17-seal-long-name" 2 Alejandro
shoot en seal 0 "en-18-seal-by-sound" 2 Kerem
xcrun simctl shutdown "$UDID" || true
