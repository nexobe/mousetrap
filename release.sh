#!/bin/zsh
# Builds a signed MouseTrap.dmg.
#
#   ./release.sh              build, sign, make the DMG, verify (nothing is sent to Apple)
#   ./release.sh --notarize   also send the DMG to Apple for notarization, then staple it
#
# Settings (environment variables):
#   SIGN_ID         signing identity     (default: Developer ID Application: NEXOBE INC (TV289JZ58M))
#   ASC             asc CLI path; used for notarization when present
#                   (default: ~/.local/asc5/asc). Otherwise notarytool + NOTARY_PROFILE.
#   NOTARY_PROFILE  notarytool profile   (default: mousetrap-notary)
#   BUNDLE_ID       app bundle ID        (default: com.nexobe.mousetrap)
#   VERSION         app version          (default: 1.0.0)
set -euo pipefail
cd "$(dirname "$0")"

SIGN_ID="${SIGN_ID:-Developer ID Application: NEXOBE INC (TV289JZ58M)}"
NOTARY_PROFILE="${NOTARY_PROFILE:-mousetrap-notary}"
export BUNDLE_ID="${BUNDLE_ID:-com.nexobe.mousetrap}"
export VERSION="${VERSION:-1.0.0}"
ASC="${ASC:-$HOME/.local/asc5/asc}"
NOTARIZE=0

notarize() { # $1 = zip or dmg
  if [[ -x "$ASC" ]]; then
    local out nstatus
    out=$("$ASC" notarization submit --file "$1" --wait --timeout 30m --output json)
    echo "$out"
    nstatus=$(print -r -- "$out" | /usr/bin/python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("status") or d.get("data",{}).get("attributes",{}).get("status",""))')
    [[ "$nstatus" == "Accepted" ]] || { echo "Notarization failed: status=$nstatus" >&2; exit 1; }
  else
    xcrun notarytool submit "$1" --keychain-profile "$NOTARY_PROFILE" --wait
  fi
}
[[ "${1:-}" == "--notarize" ]] && NOTARIZE=1

APP=MouseTrap.app
DIST=dist
DMG="$DIST/MouseTrap-$VERSION.dmg"

if (( NOTARIZE )) && [[ -n "$(git status --porcelain)" ]]; then
  echo "Uncommitted changes. Commit them first, so the release matches a commit." >&2
  exit 1
fi

echo "==> Build"
./build.sh

echo "==> Sign app (hardened runtime, secure timestamp)"
codesign --force --options runtime --timestamp --sign "$SIGN_ID" "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

if (( NOTARIZE )); then
  echo "==> Notarize app (uploads a zip to Apple)"
  mkdir -p "$DIST"
  ditto -c -k --keepParent "$APP" "$DIST/MouseTrap.zip"
  notarize "$DIST/MouseTrap.zip"
  rm -f "$DIST/MouseTrap.zip"
  xcrun stapler staple "$APP"
  xcrun stapler validate "$APP"
  spctl -a -vv -t exec "$APP"
fi

echo "==> Make DMG"
rm -f "$DMG"
mkdir -p "$DIST"
scripts/dmg/make-dmg.sh "$APP" "$DMG" "MouseTrap"
codesign --force --timestamp --sign "$SIGN_ID" "$DMG"
codesign --verify --verbose=2 "$DMG"

if (( NOTARIZE )); then
  echo "==> Notarize DMG (uploads the DMG to Apple)"
  notarize "$DMG"
  echo "==> Staple"
  xcrun stapler staple "$DMG"
  xcrun stapler validate "$DMG"
  echo "==> Gatekeeper check"
  spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
else
  echo "==> Skipped notarization. Run './release.sh --notarize' to send it to Apple."
fi

shasum -a 256 "$DMG"
echo "Done: $PWD/$DMG"
