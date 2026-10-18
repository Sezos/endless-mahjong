#!/bin/bash
# Archive the Flutter iOS app and upload it to TestFlight with an App Store Connect API key.
# Usage: tools/testflight-archive.sh <KeyId> <IssuerId> [archive|upload]
# Run `flutter build ios --config-only --build-name X --build-number N` first (release-ios.sh does).
# The .p8 must live in ~/.appstoreconnect/private_keys/AuthKey_<KeyId>.p8. Nothing here prints the key.
set -euo pipefail
KEY_ID="${1:?App Store Connect key id}"
ISSUER_ID="${2:?App Store Connect issuer id}"
STEP="${3:-upload}"
TEAM_ID="M3GU752FHV"
KEY_PATH="$HOME/.appstoreconnect/private_keys/AuthKey_${KEY_ID}.p8"
[ -f "$KEY_PATH" ] || { echo "missing $KEY_PATH" >&2; exit 2; }
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARCHIVE="$ROOT/Builds/EndlessMahjong-iOS.xcarchive"
DERIVED="$ROOT/Builds/DerivedData-iOS"
PLIST="$ROOT/tools/ExportOptions.plist"
LOG_DIR="$ROOT/Builds/logs"; mkdir -p "$LOG_DIR"
AUTH=(-allowProvisioningUpdates -authenticationKeyPath "$KEY_PATH" -authenticationKeyID "$KEY_ID" -authenticationKeyIssuerID "$ISSUER_ID")

echo "== archive =="
xcodebuild -workspace "$ROOT/ios/Runner.xcworkspace" -scheme Runner -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" -derivedDataPath "$DERIVED" \
  DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Automatic "${AUTH[@]}" archive \
  2>&1 | tee "$LOG_DIR/archive.log" | grep -E "^\*\* |error:|warning: .*(sign|provision)|Signing Identity|Provisioning Profile|BUILD|ARCHIVE" || true
grep -q "ARCHIVE SUCCEEDED" "$LOG_DIR/archive.log" || { echo "archive failed, see $LOG_DIR/archive.log" >&2; exit 3; }
[ "$STEP" = "archive" ] && exit 0

echo "== export + upload =="
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$PLIST" -exportPath "$ROOT/Builds/ipa-upload" "${AUTH[@]}" \
  2>&1 | tee "$LOG_DIR/upload.log" | grep -E "^\*\* |error:|Upload|upload|EXPORT" || true
grep -q "EXPORT SUCCEEDED" "$LOG_DIR/upload.log" || { echo "upload failed, see $LOG_DIR/upload.log" >&2; exit 4; }
echo "uploaded"
