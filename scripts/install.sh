#!/bin/bash
#
# Builds Edge Portals and installs it to /Applications, then launches it.
# Environment: EDGEPORTALS_SIGN_IDENTITY, EDGEPORTALS_SKIP_LINT (see make-dmg.sh).
# Unlike make-dmg.sh, it signs with an Apple Development identity when one is available.
#
#   ./scripts/install.sh

set -euo pipefail

GREEN='\033[0;32m'
NC='\033[0m'

cat << 'EOF'
  ___    _            ___           _        _     
 | __|__| |__ _ ___  | _ \___  _ _ | |_ __ _| |___ 
 | _|/ _` / _` / -_) |  _/ _ \| '_||  _/ _` | (_-< 
 |___\__,_\__, \___| |_| \___/|_|   \__\__,_|_/__/ 
          |___/                                    
EOF
echo ""

cd "$(dirname "$0")/.."

APP_NAME="EdgePortals"
INSTALL_DIR="/Applications"
TARGET_APP="${INSTALL_DIR}/${APP_NAME}.app"

# Permission grants survive rebuilds only with a stable signature, so prefer a real certificate.
pick_identity() {
    security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Apple Development.*\)"/\1/p' | head -1
}
echo "→ Building Edge Portals..."
export EDGEPORTALS_SIGN_IDENTITY="${EDGEPORTALS_SIGN_IDENTITY:-$(pick_identity || true)}"
./scripts/make-dmg.sh > /dev/null 2>&1
BUILT_APP=".build/dmg-stage/${APP_NAME}.app"

echo "→ Stopping any running instance..."
pkill -f "${APP_NAME}" 2>/dev/null || true
sleep 1

if [ -d "${TARGET_APP}" ]; then
    echo "→ Removing old installation..."
    rm -rf "${TARGET_APP}"
fi

echo "→ Installing to ${INSTALL_DIR}..."
cp -R "${BUILT_APP}" "${TARGET_APP}"

chmod -R 755 "${TARGET_APP}"

echo -e "${GREEN}✓${NC} Installed to ${TARGET_APP}"
echo ""
echo "To uninstall: ./scripts/uninstall.sh"

open "${TARGET_APP}"
