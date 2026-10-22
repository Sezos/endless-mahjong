#!/bin/bash
# One-command TestFlight release: tools/release-ios.sh <version> "<what to test>" [--no-upload]
# EM_ADS=live tools/release-ios.sh ... builds with real ad units: only for the build that goes to App Store review.
# Builds the Flutter iOS app with the next build number from App Store Connect, archives, uploads,
# waits for processing and sets the TestFlight "What to Test" notes. iOS is the only platform that gets test builds.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
VERSION="${1:-}"; NOTES="${2:-}"; MODE="${3:-upload}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "version must be MAJOR.MINOR.PATCH"; exit 2; }
[ "$MODE" = upload ] || [ "$MODE" = --no-upload ] || { echo "unknown option '$MODE' (only --no-upload)"; exit 2; }
[ -n "$NOTES" ] || { echo "pass the TestFlight notes as the second argument"; exit 2; }
ENV="$HOME/.appstoreconnect/endlessmahjong.env"; [ -f "$ENV" ] || { echo "missing $ENV"; exit 2; }
set -a; . "$ENV"; set +a
[ -n "${ASC_APP_ID:-}" ] || { echo "ASC_APP_ID is empty: Badral must create the App Store Connect record first (then: tools/python.sh tools/asc.py find-app)"; exit 2; }
FREE_GB=$(df -g / | tail -1 | awk '{print $4}')
[ "$FREE_GB" -ge 5 ] || { echo "only ${FREE_GB} GB free; need 5 GB (delete Builds/DerivedData-iOS)"; exit 3; }
mkdir -p Builds/logs
flutter test >Builds/logs/release-tests.log 2>&1 || { echo "tests fail; see Builds/logs/release-tests.log"; exit 4; }
BUILD=$(tools/python.sh tools/asc.py next-build)
[[ "$BUILD" =~ ^[1-9][0-9]*$ ]] || { echo "unexpected next build number '$BUILD'"; exit 4; }
echo "== building $VERSION ($BUILD), ads: ${EM_ADS:-test}"
. tools/singular-defines.sh
flutter build ios --release --config-only --build-name "$VERSION" --build-number "$BUILD" ${EM_ADS:+--dart-define=EM_ADS=$EM_ADS} \
  ${SINGULAR_DEFINES[@]+"${SINGULAR_DEFINES[@]}"} >Builds/logs/flutter-ios.log 2>&1 || { echo "flutter build failed; see Builds/logs/flutter-ios.log"; exit 4; }
PLIST=ios/Runner/Info.plist
/usr/libexec/PlistBuddy -c 'Print :ITSAppUsesNonExemptEncryption' "$PLIST" | grep -q false || { echo "ITSAppUsesNonExemptEncryption=false missing from Info.plist"; exit 4; }
[ -f ios/Runner/PrivacyInfo.xcprivacy ] || { echo "no privacy manifest at ios/Runner/PrivacyInfo.xcprivacy"; exit 4; }
if [ "$MODE" = "--no-upload" ]; then
  tools/testflight-archive.sh "$ASC_KEY_ID" "$ASC_ISSUER_ID" archive
  echo "archived $VERSION ($BUILD); upload skipped"; exit 0
fi
tools/testflight-archive.sh "$ASC_KEY_ID" "$ASC_ISSUER_ID" upload
# If processing outlasts the wait, finish later with: tools/python.sh tools/asc.py wait-valid <build> && tools/python.sh tools/asc.py set-notes <build> "<notes>"
tools/python.sh tools/asc.py wait-valid "$BUILD" --timeout 3600 || { echo "uploaded $VERSION ($BUILD) but processing did not finish; do not re-run the upload, resume with wait-valid/set-notes"; exit 6; }
tools/python.sh tools/asc.py set-notes "$BUILD" "$NOTES"
rm -rf Builds/DerivedData-iOS Builds/EndlessMahjong-iOS.xcarchive Builds/ipa-upload
echo "RELEASED $VERSION ($BUILD)"
