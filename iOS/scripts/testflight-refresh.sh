#!/bin/bash
set -euo pipefail

# Refreshes the Solitaire TestFlight build before the 90-day expiry.
# Safe to run any time: bumps the build number, archives, and uploads
# headless when an App Store Connect API key is present; otherwise stages
# the archive in Xcode's Organizer folder for a manual upload.
#
# One-time setup for headless upload:
#   1. App Store Connect -> Users and Access -> Integrations -> Team Keys
#      -> generate a key with the App Manager role, download the .p8
#   2. Save it as ~/.appstoreconnect/private_keys/AuthKey_<KEYID>.p8
#   3. Save the Issuer ID (shown at the top of that page) as the only
#      contents of ~/.appstoreconnect/issuer_id

PROJ_DIR="$HOME/Documents/GitHub/Games/iOS"
PBX="$PROJ_DIR/Solitaire.xcodeproj/project.pbxproj"
KEY_DIR="$HOME/.appstoreconnect/private_keys"
ISSUER_FILE="$HOME/.appstoreconnect/issuer_id"
TEAM_ID="7SXRS53284"
WORK="$(mktemp -d)"

notify() {
  osascript -e "display notification \"$1\" with title \"Solitaire TestFlight\"" 2>/dev/null || true
}

cleanup() {
  status=$?
  rm -rf "$WORK"
  if [[ $status -ne 0 && $status -ne 2 ]]; then
    notify "Refresh FAILED (exit $status). Check ~/Library/Logs/solitaire-testflight-refresh.log"
  fi
}
trap cleanup EXIT

# --- 1. Bump the build number (App Store Connect rejects reused ones) ---
CUR="$(grep -m1 -E 'CURRENT_PROJECT_VERSION = [0-9]+;' "$PBX" | grep -oE '[0-9]+')"
NEXT=$((CUR + 1))
sed -i '' -E "s/CURRENT_PROJECT_VERSION = [0-9]+;/CURRENT_PROJECT_VERSION = ${NEXT};/g" "$PBX"
echo "Build number: ${CUR} -> ${NEXT}"

# --- 2. Archive ---
ARCHIVE_DIR="$HOME/Library/Developer/Xcode/Archives/$(date +%F)"
ARCHIVE="$ARCHIVE_DIR/Solitaire $(date +%F) build ${NEXT}.xcarchive"
mkdir -p "$ARCHIVE_DIR"
xcodebuild -project "$PROJ_DIR/Solitaire.xcodeproj" -scheme Solitaire \
  -configuration Release -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" -allowProvisioningUpdates archive

# --- 3. Upload, if credentials exist ---
KEY="$(ls "$KEY_DIR"/AuthKey_*.p8 2>/dev/null | head -1 || true)"
if [[ -z "$KEY" || ! -f "$ISSUER_FILE" ]]; then
  echo "MANUAL_UPLOAD_NEEDED"
  echo "Archive staged at: $ARCHIVE"
  echo "No App Store Connect API key found (see setup notes at top of this script)."
  notify "Build ${NEXT} staged, but no API key: upload manually via Xcode Organizer."
  exit 2
fi

KEY_ID="$(basename "$KEY" .p8)"
KEY_ID="${KEY_ID#AuthKey_}"
ISSUER="$(tr -d '[:space:]' < "$ISSUER_FILE")"

cat > "$WORK/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key>
  <string>app-store-connect</string>
  <key>destination</key>
  <string>upload</string>
  <key>teamID</key>
  <string>${TEAM_ID}</string>
  <key>signingStyle</key>
  <string>automatic</string>
  <key>uploadSymbols</key>
  <true/>
</dict>
</plist>
EOF

xcodebuild -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$WORK/ExportOptions.plist" \
  -authenticationKeyPath "$KEY" \
  -authenticationKeyID "$KEY_ID" \
  -authenticationKeyIssuerID "$ISSUER" \
  -allowProvisioningUpdates

echo "UPLOAD_OK: build ${NEXT} uploaded $(date +%F)"
notify "Build ${NEXT} uploaded to TestFlight. Good for another 90 days."
