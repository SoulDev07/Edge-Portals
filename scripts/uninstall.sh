#!/bin/bash
#
# Removes Edge Portals completely: app bundles, preferences, caches, saved state,
# launch agents, logs, crash reports and the Input Monitoring and Accessibility grants.
#
# If "Start at Login" was on, also check System Settings, General, Login Items & Extensions
# for a leftover entry.
#
#   ./scripts/uninstall.sh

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

echo "→ Stopping Edge Portals processes..."
pkill -f "${APP_NAME}" 2>/dev/null || true
sleep 1
if pgrep -f "${APP_NAME}" > /dev/null 2>&1; then
    pkill -9 -f "${APP_NAME}" 2>/dev/null || true
    sleep 1
fi
echo -e "  ${GREEN}✓${NC} App stopped"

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

# `defaults delete` flushes the cfprefsd cache; removing the plist stops it being written back.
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

echo "→ Resetting TCC permissions..."
tccutil reset ListenEvent "${BUNDLE_ID}" 2>/dev/null && echo -e "  ${GREEN}✓${NC} Input Monitoring reset" || echo -e "  ${YELLOW}⚠${NC} Could not reset Input Monitoring directly"
tccutil reset Accessibility "${BUNDLE_ID}" 2>/dev/null && echo -e "  ${GREEN}✓${NC} Accessibility reset" || echo -e "  ${YELLOW}⚠${NC} Could not reset Accessibility directly"

if ! tccutil reset ListenEvent "${BUNDLE_ID}" 2>/dev/null; then
    echo "→ Requesting administrator privileges to reset TCC database..."
    osascript -e "do shell script \"tccutil reset ListenEvent ${BUNDLE_ID} && tccutil reset Accessibility ${BUNDLE_ID}\" with administrator privileges" 2>/dev/null && echo -e "  ${GREEN}✓${NC} TCC permissions reset (admin)" || echo -e "  ${YELLOW}⚠${NC} Administrative TCC reset skipped or failed"
fi

echo "→ Removing logs..."
LOG_DIR="${HOME}/Library/Logs/${APP_NAME}"
if [ -d "$LOG_DIR" ]; then
    rm -rf "$LOG_DIR"
    echo -e "  ${GREEN}✓${NC} Removed: $LOG_DIR"
fi

find "${HOME}/Library/Logs/DiagnosticReports" -name "*${APP_NAME}*" -delete 2>/dev/null || true
echo -e "  ${GREEN}✓${NC} Crash reports cleared"

echo "→ Removing launch agents..."
LAUNCH_AGENT="${HOME}/Library/LaunchAgents/${BUNDLE_ID}.plist"
if [ -f "$LAUNCH_AGENT" ]; then
    launchctl unload "$LAUNCH_AGENT" 2>/dev/null || true
    rm -f "$LAUNCH_AGENT"
    echo -e "  ${GREEN}✓${NC} Removed: $LAUNCH_AGENT"
fi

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
