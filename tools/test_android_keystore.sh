#!/bin/bash
# Runs the keystore script against a temporary config folder.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
export EM_CONFIG="$TMP/cfg"
"$ROOT/tools/android-keystore.sh" > "$TMP/out.txt" 2> "$TMP/err.txt"
ENV_FILE="$EM_CONFIG/android-upload.env"; KS="$EM_CONFIG/upload.keystore"
[ "$(stat -f %Lp "$KS")" = 600 ] && [ "$(stat -f %Lp "$ENV_FILE")" = 600 ] && [ "$(stat -f %Lp "$EM_CONFIG")" = 700 ] || { echo "FAIL permissions"; exit 1; }
for key in KEYSTORE_PATH KEYSTORE_PASS KEY_ALIAS KEY_PASS; do grep -q "^$key=." "$ENV_FILE" || { echo "FAIL $key"; exit 1; }; done
# Keep the password off command lines: patterns and passwords go through files and the environment.
grep '^KEYSTORE_PASS=' "$ENV_FILE" | cut -d= -f2- > "$TMP/pass"
if grep -qF -f "$TMP/pass" "$TMP/out.txt" "$TMP/err.txt"; then echo "FAIL password printed"; exit 1; fi
export GD_TEST_PASS; GD_TEST_PASS=$(cat "$TMP/pass")
keytool -list -keystore "$KS" -storepass:env GD_TEST_PASS | grep -q '^upload,' || { echo "FAIL alias"; exit 1; }
BEFORE=$(shasum -a 256 "$KS" "$ENV_FILE")
if "$ROOT/tools/android-keystore.sh" >/dev/null 2>&1; then echo "FAIL overwrote an existing key"; exit 1; fi
[ "$(shasum -a 256 "$KS" "$ENV_FILE")" = "$BEFORE" ] || { echo "FAIL the refused run changed the key"; exit 1; }
echo "PASS android-keystore"
