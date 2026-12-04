#!/bin/zsh
# Publie une version : tests, compilation, notarisation (Apple), zip puis release GitHub.
# Usage : ./release.sh [fichier de notes]   — la version vient de CFBundleShortVersionString (Resources/Info.plist).
set -euo pipefail
cd "$(dirname "$0")"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
TAG="v$VERSION"
DIST="$PWD/dist"
[ -z "$(git status --porcelain)" ] || { echo "Modifications non commitées : commiter avant la release." >&2; exit 1; }
! git rev-parse "$TAG" >/dev/null 2>&1 || { echo "La version $TAG existe déjà." >&2; exit 1; }

swift test
NO_INSTALL=1 ./build_app.sh
rm -rf "$DIST"
# Droits du runtime renforcé : accès à la photothèque Photos.
DIST="$DIST" APP_ENTITLEMENTS="$PWD/Resources/mSNAP.entitlements" "/Volumes/OWC 6To/TAF/DEV/_TOOLS/notarize_app.sh" mSNAP.app
ZIP="$DIST/mSNAP-$VERSION.zip"
mv "$DIST/mSNAP.zip" "$ZIP"

git tag "$TAG" && git push -q origin main "$TAG"
if [ -n "${1:-}" ]; then NOTES=(--notes-file "$1"); else NOTES=(--notes "mSNAP $VERSION"); fi
gh release create "$TAG" "$ZIP" --title "mSNAP $VERSION" "${NOTES[@]}"
