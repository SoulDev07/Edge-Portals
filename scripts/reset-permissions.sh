#!/bin/bash
#
# reset-permissions.sh - Reset TCC permissions for Edge Portals
#
# Usage:
#   ./scripts/reset-permissions.sh
#
# Description:
#   Revokes and resets macOS Transparency, Consent, and Control (TCC)
#   permissions for Edge Portals without modifying user preferences,
#   stored edge configurations, or application files.
#
#   Services reset:
#   - ListenEvent: Input Monitoring permission used by CGEventTap to track
#     cursor movements and edge collisions.
#   - Accessibility: Assistive access permission required to synthesize cursor
#     warp events across display boundaries.
#
# When to use:
#   - After updating or rebuilding the application with a different code signature.
#   - When macOS security policy silently revokes or blocks the event tap.
#   - To force macOS to show permission authorization prompts again.
#
# Exit Codes:
#   0  Success
#   1  Failure
#
# See also:
#   ./scripts/install.sh    Build and install to /Applications.
#   ./scripts/uninstall.sh  Complete removal including preferences and cache.
#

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

# 1. Terminate running instance so active event taps do not conflict with revocation.
pkill -f "EdgePortals" 2>/dev/null || true
sleep 1

# 2. Reset TCC services for the bundle identifier.
# ListenEvent: CGEventTap / Input Monitoring.
tccutil reset ListenEvent "${BUNDLE_ID}" 2>/dev/null && echo -e "  ${GREEN}✓${NC} Input Monitoring reset" || echo -e "  ${YELLOW}⚠${NC} Could not reset Input Monitoring (may require sudo)"

# Accessibility: Cursor warping and window positioning.
tccutil reset Accessibility "${BUNDLE_ID}" 2>/dev/null && echo -e "  ${GREEN}✓${NC} Accessibility reset" || echo -e "  ${YELLOW}⚠${NC} Could not reset Accessibility (may require sudo)"

echo -e "\n${GREEN}✓${NC} Permissions reset. macOS will re-prompt on next application launch."
echo "  Note: User settings and portal configurations were preserved."
