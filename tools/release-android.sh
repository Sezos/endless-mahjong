#!/bin/bash
# One-command Android release: tools/release-android.sh <version> "<release notes>" [draft|--no-upload|--completed] [--track <name>] [--public]
# Release notes "@docs/store/play" send each language's release_notes.txt instead of one English text.
# Builds an AAB with the next version code (Gradle signs it with the debug key and never sees the upload key),
# re-signs it here with the upload key via jarsigner, checks it, and uploads it to the internal track, or to
# --track internal|alpha|beta|production (status draft until the app has been published once; pass --completed after that).
# Android builds are for store releases only; test builds go to TestFlight.
# The FIRST upload of a new Play app must be done by hand in Play Console (the API refuses it): use --no-upload and
# follow docs/launch/play-first-upload.md. A completed production release needs --public, passed only on Badral's word.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
VERSION="${1:-}"; NOTES="${2:-}"; MODE="${3:-draft}"; TRACK=internal
PUBLIC=""
if [ "${4:-}" = --track ]; then TRACK="${5:-}"; [ "${6:-}" = --public ] && PUBLIC=--public; [ -z "${6:-}" ] || [ -n "$PUBLIC" ] || { echo "unknown option '${6}'"; exit 2; }
elif [ -n "${4:-}" ]; then echo "unknown option '${4}'"; exit 2; fi
[ "$TRACK" = production ] && [ "$MODE" = --completed ] && [ -z "$PUBLIC" ] && { echo "a completed production release publishes to everyone; add --public only on Badral's word"; exit 2; }
case "$TRACK" in internal|alpha|beta|production) ;; *) echo "unknown track '$TRACK'"; exit 2 ;; esac
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "version must be MAJOR.MINOR.PATCH"; exit 2; }
case "$MODE" in draft|--no-upload|--completed) ;; *) echo "unknown option '$MODE'"; exit 2 ;; esac
[ -n "$NOTES" ] || { echo "pass the release notes as the second argument"; exit 2; }
CONFIG="${EM_CONFIG:-$HOME/.config/endless-mahjong}"
SIGNING="$CONFIG/android-upload.env"
[ -f "$SIGNING" ] || { echo "no upload key; run tools/android-keystore.sh first"; exit 2; }
value() { grep "^$1=" "$2" | head -1 | cut -d= -f2-; }   # read KEY=VALUE without sourcing the file
JDK="${EM_JDK:-/Applications/Android Studio.app/Contents/jbr/Contents/Home}"
JARSIGNER="$JDK/bin/jarsigner"; KEYTOOL="$JDK/bin/keytool"
[ -x "$JARSIGNER" ] || { JARSIGNER=$(command -v jarsigner); KEYTOOL=$(command -v keytool); }
[ -n "$JARSIGNER" ] || { echo "jarsigner not found; set EM_JDK"; exit 2; }
FREE_GB=$(df -g / | tail -1 | awk '{print $4}')
[ "$FREE_GB" -ge 6 ] || { echo "only ${FREE_GB} GB free; need 6 GB for an Android build"; exit 3; }
mkdir -p Builds/logs
flutter test >Builds/logs/release-tests.log 2>&1 || { echo "tests fail; see Builds/logs/release-tests.log"; exit 4; }

CODE=$(tools/python.sh tools/play.py next-code)
[[ "$CODE" =~ ^[1-9][0-9]*$ ]] || { echo "unexpected next version code '$CODE'"; exit 4; }
echo "== building Android $VERSION ($CODE)"
. tools/singular-defines.sh
flutter build appbundle --release --build-name "$VERSION" --build-number "$CODE" ${EM_ADS:+--dart-define=EM_ADS=$EM_ADS} \
  ${SINGULAR_DEFINES[@]+"${SINGULAR_DEFINES[@]}"} \
  --obfuscate --split-debug-info=Builds/symbols/android-$VERSION-$CODE >Builds/logs/flutter-android.log 2>&1 \
  || {
    # Flutter 3.47 reports "failed to strip debug symbols" when the symbols sit in BUNDLE-METADATA (where Play
    # wants them) even though the shipped libraries are stripped. Accept only that message, and only after
    # checking every shipped .so ourselves.
    grep -q "failed to strip debug symbols from native libraries" Builds/logs/flutter-android.log \
      && [ -f build/app/outputs/bundle/release/app-release.aab ] \
      || { echo "flutter build failed; see Builds/logs/flutter-android.log"; exit 4; }
    READELF=$(ls "$HOME"/Library/Android/sdk/ndk/*/toolchains/llvm/prebuilt/*/bin/llvm-readelf 2>/dev/null | tail -1)
    [ -x "$READELF" ] || { echo "no llvm-readelf in the NDK to check stripping"; exit 4; }
    LIBS=$(mktemp -d); unzip -q -o build/app/outputs/bundle/release/app-release.aab 'base/lib/*' -d "$LIBS"
    for so in "$LIBS"/base/lib/*/*.so; do
      ! "$READELF" -S "$so" | grep -q '\.debug_' || { echo "shipped library still has debug info: ${so#$LIBS/}"; exit 4; }
    done
    rm -rf "$LIBS"; echo "== native libraries checked: stripped (Flutter's strip warning ignored)"
  }
mkdir -p Builds/Android-Release
AAB=Builds/Android-Release/EndlessMahjong-$VERSION-$CODE.aab
cp build/app/outputs/bundle/release/app-release.aab "$AAB"
LISTING=$(unzip -l "$AAB")
for entry in base/manifest/AndroidManifest.xml base/lib/arm64-v8a/libapp.so base/lib/arm64-v8a/libflutter.so base/lib/armeabi-v7a/libapp.so; do
  grep -q " $entry\$" <<<"$LISTING" || { echo "AAB is missing $entry"; exit 4; }
done
grep -q " BUNDLE-METADATA/com.android.tools.build.debugsymbols/" <<<"$LISTING" || { echo "AAB carries no native debug symbols"; exit 4; }

echo "== signing with the upload key"
# Remove the debug signature (zip exits 12 when a pattern matches nothing), then sign with jarsigner.
zip -q -d "$AAB" 'META-INF/*.SF' 'META-INF/*.RSA' 'META-INF/*.EC' 'META-INF/*.DSA' 'META-INF/MANIFEST.MF' || [ $? -eq 12 ]
UNSIGNED=$(unzip -l "$AAB")
if grep -Eq "META-INF/[^/]+\.(SF|RSA|EC|DSA)$" <<<"$UNSIGNED"; then echo "could not remove the debug signature"; exit 4; fi
KEYSTORE="$(value KEYSTORE_PATH "$SIGNING")"; ALIAS="$(value KEY_ALIAS "$SIGNING")"
EM_STOREPASS="$(value KEYSTORE_PASS "$SIGNING")" EM_KEYPASS="$(value KEY_PASS "$SIGNING")" \
  "$JARSIGNER" -keystore "$KEYSTORE" -storepass:env EM_STOREPASS -keypass:env EM_KEYPASS \
  -sigalg SHA256withRSA -digestalg SHA-256 "$AAB" "$ALIAS" >/dev/null
"$JARSIGNER" -verify "$AAB" 2>/dev/null | grep -q "jar verified" || { echo "AAB signature does not verify"; exit 4; }
SIGNED_BY=$("$KEYTOOL" -printcert -jarfile "$AAB" | grep -m1 "SHA256:" | awk '{print $2}')
EXPECTED=$(EM_STOREPASS="$(value KEYSTORE_PASS "$SIGNING")" "$KEYTOOL" -list -v -keystore "$KEYSTORE" -storepass:env EM_STOREPASS -alias "$ALIAS" | grep -m1 "SHA256:" | awk '{print $2}')
[ -n "$SIGNED_BY" ] && [ "$SIGNED_BY" = "$EXPECTED" ] || { echo "AAB is not signed by the upload key"; exit 4; }
LEAKS=$(grep -rlF -f <(value KEYSTORE_PASS "$SIGNING") build android 2>/dev/null || true)
[ -z "$LEAKS" ] || { echo "upload-key password found in: $LEAKS"; exit 4; }

tools/python.sh tools/play.py record-code "$CODE"
echo "BUILT-ANDROID $VERSION ($CODE) $AAB"
[ "$MODE" = --no-upload ] && exit 0
STATUS=draft; [ "$MODE" = --completed ] && STATUS=completed
UPLOADED=$(tools/python.sh tools/play.py upload "$AAB" --track "$TRACK" --status "$STATUS" $PUBLIC --version "$VERSION" --notes "$NOTES" --expect-code "$CODE")
[ "$UPLOADED" = "$CODE" ] || { echo "Play reported version code $UPLOADED, expected $CODE"; exit 6; }
echo "RELEASED-ANDROID $VERSION ($CODE) $TRACK/$STATUS"
