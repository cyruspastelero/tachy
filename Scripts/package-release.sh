#!/bin/bash
# Notarize the DMG and staple it. Usage: package-release.sh <app> <dmg>
set -euo pipefail

APP="${1:?usage: package-release.sh <app> <dmg>}" DMG="${2:?}"
: "${SIGNING_IDENTITY:?}" "${NOTARY_KEY_P8_BASE64:?}" "${NOTARY_KEY_ID:?}" "${NOTARY_ISSUER_ID:?}"
KEY="$(mktemp)"
trap 'rm -f "$KEY"' EXIT
base64 --decode <<< "$NOTARY_KEY_P8_BASE64" > "$KEY"
AUTH=(--key "$KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER_ID")

"$(dirname "$0")/make-dmg.sh" "$APP" "$DMG"
codesign -s "$SIGNING_IDENTITY" --timestamp "$DMG"

RESULT="$(xcrun notarytool submit "$DMG" "${AUTH[@]}" --wait --timeout 2h --output-format json)" || true
echo "$RESULT"
if [ "$(jq -r '.status // empty' <<< "$RESULT")" != Accepted ]; then
    xcrun notarytool log "$(jq -r '.id // empty' <<< "$RESULT")" "${AUTH[@]}" || true
    exit 1
fi

xcrun stapler staple "$DMG"
