#!/bin/bash
#
# Resets the Input Monitoring and Accessibility permissions for Edge Portals.
# Settings and portals are kept. Use it after a rebuild with a different
# signature, or to make macOS ask again.
#
#   ./scripts/reset-permissions.sh

set -euo pipefail
source "$(dirname "$0")/lib.sh"

echo "→ Resetting Edge Portals permissions..."
stop_app
reset_permissions

echo -e "\n${GREEN}✓${NC} Permissions reset. macOS will re-prompt on next application launch."
echo "  Note: User settings and portal configurations were preserved."
