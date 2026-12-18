#!/bin/bash
# Builds build/Bytewake.dmg from the freshly built app.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/build-app.sh
STAGE=build/dmg
rm -rf "$STAGE" build/Bytewake.dmg
mkdir -p "$STAGE"
cp -R build/Bytewake.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "Bytewake" -srcfolder "$STAGE" -ov -format UDZO build/Bytewake.dmg >/dev/null
echo "Built build/Bytewake.dmg"
