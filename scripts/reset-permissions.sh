#!/bin/bash
#
# Resets the Input Monitoring and Accessibility permissions for Edge Portals.
# Settings and portals are kept. Use it after a rebuild with a different signature,
# or to make macOS ask again.
#
#   ./scripts/reset-permissions.sh

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

cat << 'EOF'
  ___    _            ___           _        _     
 | __|__| |__ _ ___  | _ \___  _ _ | |_ __ _| |___ 
 | _|/ _` / _` / -_) |  _/ _ \| '_||  _/ _` | (_-< 
 |___\__,_\__, \___| |_| \___/|_|   \__\__,_|_/__/ 
          |___/                                    
EOF
echo ""

BUNDLE_ID="com.edgeportals.app"

echo "→ Resetting Edge Portals permissions..."

pkill -f "EdgePortals" 2>/dev/null || true
sleep 1

tccutil reset ListenEvent "${BUNDLE_ID}" 2>/dev/null && echo -e "  ${GREEN}✓${NC} Input Monitoring reset" || echo -e "  ${YELLOW}⚠${NC} Could not reset Input Monitoring (may require sudo)"

tccutil reset Accessibility "${BUNDLE_ID}" 2>/dev/null && echo -e "  ${GREEN}✓${NC} Accessibility reset" || echo -e "  ${YELLOW}⚠${NC} Could not reset Accessibility (may require sudo)"

echo -e "\n${GREEN}✓${NC} Permissions reset. macOS will re-prompt on next application launch."
echo "  Note: User settings and portal configurations were preserved."
