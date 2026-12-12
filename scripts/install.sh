#!/bin/bash
#
# install.sh - Build and install Edge Portals to /Applications
#
# Usage:
#   ./scripts/install.sh
#
# Environment Variables:
#   EDGEPORTALS_SIGN_IDENTITY  Code signing identity (passed to make-app.sh).
#   EDGEPORTALS_SKIP_LINT=1    Skip SwiftLint before building (passed to make-app.sh).
#
# Description:
#   1. Builds a release bundle via scripts/make-app.sh with auto-launch suppressed.
#   2. Terminates any running instance of Edge Portals to release process locks.
#   3. Removes any previous installation from /Applications/EdgePortals.app.
#   4. Copies the new bundle to /Applications.
#   5. Sets standard directory permissions (0755).
#   6. Launches the installed application from /Applications.
#
# Requirements:
#   - macOS 14.0 or later
#   - Swift 6.4+ toolchain
#   - Write permission to /Applications
#
# Exit Codes:
#   0  Success
#   1  Build or installation failure
#
# See also:
#   ./scripts/uninstall.sh          Full removal and TCC permission reset.
#   ./scripts/reset-permissions.sh  Reset TCC permissions without uninstalling.
#   ./scripts/make-app.sh           Build bundle in repo root without installing.
#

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

# 1. Build release bundle without launching it from the repository root.
echo "→ Building Edge Portals..."
EDGEPORTALS_NO_OPEN=1 ./scripts/make-app.sh > /dev/null 2>&1

# 2. Terminate any running instance to avoid file locks and stale memory state.
echo "→ Stopping any running instance..."
pkill -f "${APP_NAME}" 2>/dev/null || true
sleep 1

# 3. Remove existing installation if present.
if [ -d "${TARGET_APP}" ]; then
    echo "→ Removing old installation..."
    rm -rf "${TARGET_APP}"
fi

# 4. Copy the freshly built application bundle to /Applications.
echo "→ Installing to ${INSTALL_DIR}..."
cp -R "${APP_NAME}.app" "${TARGET_APP}"

# 5. Set standard executable and read permissions (rwxr-xr-x).
chmod -R 755 "${TARGET_APP}"

echo -e "${GREEN}✓${NC} Installed to ${TARGET_APP}"
echo ""
echo "To uninstall: ./scripts/uninstall.sh"

# 6. Launch the newly installed application from /Applications.
open "${TARGET_APP}"
