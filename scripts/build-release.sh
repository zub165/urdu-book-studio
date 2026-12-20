#!/usr/bin/env bash
# Builds the Play AAB, App Store IPA and gated Flutter web for the current
# pubspec version, verifies store signing, and copies artifacts to releases/.
#   SKIP_WEB=1     skip web build/deploy
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP="urdu-book-studio"
VERSION="$(rg -o '^version:\s*(\S+)' -r '$1' pubspec.yaml)"
SEMVER="${VERSION%%+*}"
OUT="$ROOT/releases"
mkdir -p "$OUT"

[[ -f android/key.properties ]] || { echo "Missing android/key.properties"; exit 1; }

echo "==> $APP $VERSION"
flutter clean
flutter pub get

echo "==> Android AAB"
flutter build appbundle --release
AAB=build/app/outputs/bundle/release/app-release.aab
SIGNER="$(jarsigner -verify -verbose -certs "$AAB" 2>&1 | rg -m1 'X.509, CN=' || true)"
if [[ -z "$SIGNER" || "$SIGNER" == *"Android Debug"* ]]; then
  echo "AAB is not upload-signed: $SIGNER"; exit 1
fi
cp "$AAB" "$OUT/$APP-$SEMVER-release.aab"

echo "==> iOS IPA"
flutter build ipa --release --export-options-plist=ios/ExportOptionsAppStore.plist
IPA="$(ls build/ios/ipa/*.ipa | head -1)"
rm -rf /tmp/ubs_ipacheck && unzip -q -o "$IPA" -d /tmp/ubs_ipacheck
CODESIGN="$(codesign -dvv /tmp/ubs_ipacheck/Payload/Runner.app 2>&1 || true)"
if [[ "$CODESIGN" != *"Authority=Apple Distribution"* ]]; then
  echo "IPA is not Apple Distribution signed"; exit 1
fi
cp "$IPA" "$OUT/$APP-$SEMVER-appstore.ipa"

echo "==> macOS"
flutter build macos --release
(cd build/macos/Build/Products/Release && ditto -c -k --keepParent "urdu_book_studio.app" "$OUT/$APP-$SEMVER-macos.zip")

if [[ "${SKIP_WEB:-0}" != "1" ]]; then
  echo "==> Web site + gated app"
  ./website/deploy-web.sh
fi

echo "==> Done"
ls -la "$OUT"/*"$SEMVER"*
