#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

ARCHIVE_PATH="$ROOT/build/CustomSoundBank.xcarchive"
EXPORT_PATH="$ROOT/build/export"
EXPORT_OPTIONS="$ROOT/ExportOptions.plist"

echo "==> Regenerating Xcode project"
xcodegen generate

echo "==> Running tests"
xcodebuild test \
  -project CustomSoundBank.xcodeproj \
  -scheme CustomSoundBank \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -quiet

echo "==> Archiving"
xcodebuild \
  -project CustomSoundBank.xcodeproj \
  -scheme CustomSoundBank \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE_PATH" \
  -allowProvisioningUpdates \
  archive

echo "==> Exporting IPA"
rm -rf "$EXPORT_PATH"
xcodebuild \
  -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportPath "$EXPORT_PATH" \
  -exportOptionsPlist "$EXPORT_OPTIONS" \
  -allowProvisioningUpdates

echo "==> IPA ready at $EXPORT_PATH/CustomSoundBank.ipa"

if [[ -n "${APP_STORE_CONNECT_API_KEY_PATH:-}" && -n "${APP_STORE_CONNECT_API_KEY_ID:-}" && -n "${APP_STORE_CONNECT_ISSUER_ID:-}" ]]; then
  echo "==> Uploading to App Store Connect"
  xcrun altool --upload-app \
    --type ios \
    --file "$EXPORT_PATH/CustomSoundBank.ipa" \
    --apiKey "$APP_STORE_CONNECT_API_KEY_ID" \
    --apiIssuer "$APP_STORE_CONNECT_ISSUER_ID"
  echo "==> Upload complete"
else
  echo ""
  echo "Set these env vars to upload automatically:"
  echo "  export APP_STORE_CONNECT_API_KEY_ID=..."
  echo "  export APP_STORE_CONNECT_ISSUER_ID=..."
  echo "  export APP_STORE_CONNECT_API_KEY_PATH=~/path/to/AuthKey_XXXX.p8"
  echo ""
  echo "Or upload manually with Transporter or: fastlane upload"
fi
