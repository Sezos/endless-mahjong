#!/bin/bash
# Creates the Endless Mahjong Play upload key once. Google keeps the app signing key (Play App Signing);
# a lost upload key can be reset through Play support, but back these two files up anyway.
set -euo pipefail
DIR="${EM_CONFIG:-$HOME/.config/endless-mahjong}"
KS="$DIR/upload.keystore"; ENV_FILE="$DIR/android-upload.env"
if [ -e "$KS" ] || [ -e "$ENV_FILE" ]; then echo "upload key already exists in $DIR; not overwriting"; exit 1; fi
command -v keytool >/dev/null || { echo "keytool not found"; exit 2; }
umask 077; mkdir -p "$DIR"; chmod 700 "$DIR"
GD_PASS=$(openssl rand -hex 24); export GD_PASS
if ! OUTPUT=$(keytool -genkeypair -keystore "$KS" -storetype PKCS12 -alias upload -keyalg RSA -keysize 4096 -validity 10000 \
  -storepass:env GD_PASS -keypass:env GD_PASS -dname "CN=Endless Mahjong upload, O=Badral Erdenebulgan, C=MN" 2>&1); then
  rm -f "$KS"   # never leave a half-made keystore that blocks the next run
  echo "keytool failed: $OUTPUT"; exit 3
fi
printf 'KEYSTORE_PATH=%s\nKEYSTORE_PASS=%s\nKEY_ALIAS=upload\nKEY_PASS=%s\n' "$KS" "$GD_PASS" "$GD_PASS" > "$ENV_FILE"
chmod 600 "$KS" "$ENV_FILE"
echo "created the upload key in $DIR (keystore + android-upload.env); back both files up somewhere safe"
