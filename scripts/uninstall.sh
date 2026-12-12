#!/bin/bash
#
# uninstall.sh - Completely uninstall Edge Portals and remove associated state
#
# Usage:
#   ./scripts/uninstall.sh
#
# Description:
#   Performs complete cleanup of Edge Portals from the local system:
#   1. Stops running EdgePortals processes (SIGTERM, falling back to SIGKILL).
#   2. Deletes application bundles in:
#      - /Applications/EdgePortals.app
#      - ~/Applications/EdgePortals.app
#      - ./EdgePortals.app (repository copy)
#   3. Clears UserDefaults via `defaults delete` and removes on-disk plist files
#      to prevent cfprefsd from restoring cached values.
#   4. Deletes application cache directories (~/Library/Caches/com.edgeportals.app).
#   5. Resets macOS TCC (Transparency, Consent, and Control) permissions:
#      - ListenEvent (Input Monitoring)
#      - Accessibility
#   6. Removes application log files and crash diagnostic reports.
#   7. Unloads and deletes LaunchAgent property lists (used for auto-start).
#   8. Removes saved window/application states and app container data.
#
# Post-Uninstall Notes:
#   - If "Start at Login" was toggled on via macOS SMAppService/Login Items,
#     verify and remove any orphaned entry in:
#     System Settings -> General -> Login Items & Extensions.
#   - A system restart or logout may be required for certain TCC resets
#     to take full effect across the system.
#
# Exit Codes:
#   0  Success
#   1  Fatal error during cleanup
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

APP_NAME="EdgePortals"
BUNDLE_ID="com.edgeportals.app"

# 1. Terminate running processes: send SIGTERM first for orderly cleanup, then SIGKILL if needed.
echo "→ Stopping Edge Portals processes..."
pkill -f "${APP_NAME}" 2>/dev/null || true
sleep 1
if pgrep -f "${APP_NAME}" > /dev/null 2>&1; then
    pkill -9 -f "${APP_NAME}" 2>/dev/null || true
    sleep 1
fi
echo -e "  ${GREEN}✓${NC} App stopped"

# 2. Delete installed bundles across standard locations.
echo "→ Removing application bundles..."
for path in \
    "/Applications/${APP_NAME}.app" \
    "${HOME}/Applications/${APP_NAME}.app" \
    "$(pwd)/${APP_NAME}.app"; do
    if [ -d "$path" ]; then
        rm -rf "$path"
        echo -e "  ${GREEN}✓${NC} Removed: $path"
    fi
done

# 3. Wipe preferences: `defaults delete` flushes cfprefsd in-memory cache,
# and direct rm removes the underlying plist to prevent subsequent writeback.
echo "→ Removing user preferences and caches..."
PREFS_PLIST="${HOME}/Library/Preferences/${BUNDLE_ID}.plist"
if [ -f "$PREFS_PLIST" ]; then
    rm -f "$PREFS_PLIST"
    echo -e "  ${GREEN}✓${NC} Removed: $PREFS_PLIST"
fi

PREFS_CACHE="${HOME}/Library/Caches/${BUNDLE_ID}"
if [ -d "$PREFS_CACHE" ]; then
    rm -rf "$PREFS_CACHE"
    echo -e "  ${GREEN}✓${NC} Removed: $PREFS_CACHE"
fi

defaults delete "${BUNDLE_ID}" 2>/dev/null || true
echo -e "  ${GREEN}✓${NC} UserDefaults cleared"

# 4. Reset TCC permission grants for Input Monitoring and Accessibility.
echo "→ Resetting TCC permissions..."
tccutil reset ListenEvent "${BUNDLE_ID}" 2>/dev/null && echo -e "  ${GREEN}✓${NC} Input Monitoring reset" || echo -e "  ${YELLOW}⚠${NC} Could not reset Input Monitoring directly"
tccutil reset Accessibility "${BUNDLE_ID}" 2>/dev/null && echo -e "  ${GREEN}✓${NC} Accessibility reset" || echo -e "  ${YELLOW}⚠${NC} Could not reset Accessibility directly"

# If user-level reset was insufficient, attempt administrative reset via osascript.
if ! tccutil reset ListenEvent "${BUNDLE_ID}" 2>/dev/null; then
    echo "→ Requesting administrator privileges to reset TCC database..."
    osascript -e "do shell script \"tccutil reset ListenEvent ${BUNDLE_ID} && tccutil reset Accessibility ${BUNDLE_ID}\" with administrator privileges" 2>/dev/null && echo -e "  ${GREEN}✓${NC} TCC permissions reset (admin)" || echo -e "  ${YELLOW}⚠${NC} Administrative TCC reset skipped or failed"
fi

# 5. Remove diagnostic logs and crash reports.
echo "→ Removing logs..."
LOG_DIR="${HOME}/Library/Logs/${APP_NAME}"
if [ -d "$LOG_DIR" ]; then
    rm -rf "$LOG_DIR"
    echo -e "  ${GREEN}✓${NC} Removed: $LOG_DIR"
fi

find "${HOME}/Library/Logs/DiagnosticReports" -name "*${APP_NAME}*" -delete 2>/dev/null || true
echo -e "  ${GREEN}✓${NC} Crash reports cleared"

# 6. Unload and delete LaunchAgents.
echo "→ Removing launch agents..."
LAUNCH_AGENT="${HOME}/Library/LaunchAgents/${BUNDLE_ID}.plist"
if [ -f "$LAUNCH_AGENT" ]; then
    launchctl unload "$LAUNCH_AGENT" 2>/dev/null || true
    rm -f "$LAUNCH_AGENT"
    echo -e "  ${GREEN}✓${NC} Removed: $LAUNCH_AGENT"
fi

# 7. Remove saved application state and sandbox containers (if present).
echo "→ Removing saved application state and container directories..."
STATE_DIR="${HOME}/Library/Saved Application State/${BUNDLE_ID}.savedState"
if [ -d "$STATE_DIR" ]; then
    rm -rf "$STATE_DIR"
    echo -e "  ${GREEN}✓${NC} Removed: $STATE_DIR"
fi

CONTAINER_DIR="${HOME}/Library/Containers/${BUNDLE_ID}"
if [ -d "$CONTAINER_DIR" ]; then
    rm -rf "$CONTAINER_DIR"
    echo -e "  ${GREEN}✓${NC} Removed: $CONTAINER_DIR"
fi

GROUP_DIR="${HOME}/Library/Group Containers/${BUNDLE_ID}"
if [ -d "$GROUP_DIR" ]; then
    rm -rf "$GROUP_DIR"
    echo -e "  ${GREEN}✓${NC} Removed: $GROUP_DIR"
fi

echo -e "\n${GREEN}✓${NC} Uninstall completed successfully.\n"
echo "Note: If 'Start at Login' was enabled, verify and remove any remaining entry in:"
echo "      System Settings -> General -> Login Items & Extensions"
