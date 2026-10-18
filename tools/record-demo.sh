#!/bin/bash
# Records ad-video footage: tools/record-demo.sh <start> <seconds> <out.mov> [device name]
# Runs a muted debug build with the self-playing harness start (demo:N or demo-hint:N) on a clean 9:41
# status bar and records the simulator screen. Used by docs/ua/creatives.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
START="${1:?start}"; SECS="${2:?seconds}"; OUT="${3:?out}"; NAME="${4:-iPhone 17}"
UDID=$(xcrun simctl list devices available | grep -F "    $NAME (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
[ -n "$UDID" ] || { echo "no simulator named $NAME"; exit 2; }
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 2>/dev/null || true
xcrun simctl uninstall "$UDID" dev.badral.endlessmahjong 2>/dev/null || true
mkdir -p Builds/logs "$(dirname "$OUT")"
LOG=Builds/logs/record-demo.log
flutter run -d "$UDID" --dart-define=MUTED=true --dart-define=EM_START="$START" ${EM_THEME:+--dart-define=EM_THEME=$EM_THEME} > "$LOG" 2>&1 &
RUN=$!
for i in $(seq 1 150); do sleep 2; grep -q "Flutter run key commands" "$LOG" && break; kill -0 $RUN 2>/dev/null || { echo "flutter run exited (see $LOG)"; exit 3; }; done
sleep 1
xcrun simctl io "$UDID" recordVideo --codec=h264 --force "$OUT" > /dev/null 2>&1 &
REC=$!
sleep "$SECS"
kill -INT $REC; wait $REC 2>/dev/null || true
kill $RUN 2>/dev/null || true; wait $RUN 2>/dev/null || true
echo "recorded $OUT"
