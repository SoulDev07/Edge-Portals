#!/bin/bash
#
# Builds Edge Portals and installs it to /Applications, then launches it.
# Takes the same environment variables as make-dmg.sh. Unlike it, this script signs with an
# Apple Development identity when one is available.
#
#   ./scripts/install.sh

set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$(dirname "$0")/.."

TARGET_APP="/Applications/${APP_NAME}.app"

# Permission grants survive rebuilds only with a stable signature, so prefer a real certificate.
pick_identity() {
    security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Apple Development.*\)"/\1/p' | head -1
}

echo "→ Building Edge Portals..."
export EDGEPORTALS_SIGN_IDENTITY="${EDGEPORTALS_SIGN_IDENTITY:-$(pick_identity || true)}"
./scripts/make-dmg.sh > /dev/null 2>&1

echo "→ Stopping any running instance..."
stop_app

echo "→ Installing to /Applications..."
rm -rf "${TARGET_APP}"
cp -R ".build/dmg-stage/${APP_NAME}.app" "${TARGET_APP}"
chmod -R 755 "${TARGET_APP}"

echo -e "${GREEN}✓${NC} Installed to ${TARGET_APP}"
echo ""
echo "To uninstall: ./scripts/uninstall.sh"

open "${TARGET_APP}"
