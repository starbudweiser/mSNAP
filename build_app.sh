#!/bin/zsh
# Construit « mSNAP.app », embarque le modèle CoreML Ultra HD, l'icône et les localisations,
# signe l'application puis l'installe dans ~/Applications/Applications Personnelles.
# DEV=1 : version de développement (fr.stephan.msnap.dev, « mSNAP Dev »), construite dans build/ sans installation.
# NO_INSTALL=1 : ne pas installer.
set -euo pipefail

cd "$(dirname "$0")"

DEST="$HOME/Applications/Applications Personnelles"
if [ -n "${DEV:-}" ]; then APP="build/mSNAP Dev.app"; else APP="mSNAP.app"; fi

swift build -c release
BIN_PATH="$(swift build -c release --show-bin-path)/mSNAP"

rm -rf "${APP:?}"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN_PATH" "$APP/Contents/MacOS/mSNAP"
chmod +x "$APP/Contents/MacOS/mSNAP"
cp Resources/Info.plist "$APP/Contents/Info.plist"

for lang in fr en it es; do
  if [ -d "Resources/${lang}.lproj" ]; then
    cp -R "Resources/${lang}.lproj" "$APP/Contents/Resources/"
  fi
done

for model in NomosSPAN2x NomosPhoto4x; do
  # Modèle compilé à partir du .mlpackage s'il manque (dépôt tout juste cloné).
  [ -d "Resources/models/${model}.mlmodelc" ] || xcrun coremlcompiler compile "Resources/models/${model}.mlpackage" Resources/models >/dev/null
  cp -R "Resources/models/${model}.mlmodelc" "$APP/Contents/Resources/${model}.mlmodelc"
done

if [ -f "assets/AppIcon.icns" ]; then
  cp "assets/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

if [ -n "${DEV:-}" ]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier fr.stephan.msnap.dev" -c "Set :CFBundleName mSNAP Dev" -c "Set :CFBundleDisplayName mSNAP Dev" "$APP/Contents/Info.plist"
  for lang in fr en it es; do
    sed -i '' -E 's/^"(CFBundleDisplayName|CFBundleName)" = "mSNAP";/"\1" = "mSNAP Dev";/' "$APP/Contents/Resources/${lang}.lproj/InfoPlist.strings"
  done
fi

SIGN="/Volumes/SKYRIM/TOOLS/MAC/_tools/sign_app.sh"
if [ -x "$SIGN" ]; then
  "$SIGN" "$APP"
else
  codesign --force --deep -s - "$APP"
fi

if [ -z "${NO_INSTALL:-}" ] && [ -z "${DEV:-}" ]; then
  mkdir -p "$DEST"
  rm -rf "${DEST:?}/${APP:?}"
  mv "$APP" "$DEST/$APP"
  echo "Déplacée : $DEST/$APP"
else
  echo "OK : $APP"
fi
