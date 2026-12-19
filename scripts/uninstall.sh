#!/bin/bash
#
# Removes Edge Portals completely: app bundles, preferences, caches, saved
# state, logs, crash reports and the Input Monitoring and Accessibility grants.
#
#   ./scripts/uninstall.sh
#
# If "Start at Login" was on, also check System Settings → General →
# Login Items & Extensions for a leftover entry.

set -euo pipefail
source "$(dirname "$0")/lib.sh"

remove() {
    if [ -e "$1" ]; then
        rm -rf "$1"
        echo -e "  ${GREEN}✓${NC} Removed: $1"
    fi
}

echo "→ Stopping Edge Portals processes..."
stop_app
if pgrep -f "${APP_NAME}" > /dev/null 2>&1; then
    pkill -9 -f "${APP_NAME}" 2>/dev/null || true
    sleep 1
fi
echo -e "  ${GREEN}✓${NC} App stopped"

echo "→ Removing application bundles..."
remove "/Applications/${APP_NAME}.app"
remove "${HOME}/Applications/${APP_NAME}.app"
remove "$(pwd)/${APP_NAME}.app"

echo "→ Removing user preferences and caches..."
remove "${HOME}/Library/Preferences/${BUNDLE_ID}.plist"
remove "${HOME}/Library/Caches/${BUNDLE_ID}"
# `defaults delete` also clears the copy cached by cfprefsd.
defaults delete "${BUNDLE_ID}" 2>/dev/null || true
echo -e "  ${GREEN}✓${NC} UserDefaults cleared"

echo "→ Resetting TCC permissions..."
reset_permissions
if ! tccutil reset ListenEvent "${BUNDLE_ID}" 2>/dev/null; then
    echo "→ Requesting administrator privileges to reset TCC database..."
    osascript -e "do shell script \"tccutil reset ListenEvent ${BUNDLE_ID} && tccutil reset Accessibility ${BUNDLE_ID}\" with administrator privileges" 2>/dev/null && echo -e "  ${GREEN}✓${NC} TCC permissions reset (admin)" || echo -e "  ${YELLOW}⚠${NC} Administrative TCC reset skipped or failed"
fi

echo "→ Removing logs, crash reports and saved state..."
find "${HOME}/Library/Logs/DiagnosticReports" -name "*${APP_NAME}*" -delete 2>/dev/null || true
remove "${HOME}/Library/Saved Application State/${BUNDLE_ID}.savedState"

echo -e "\n${GREEN}✓${NC} Uninstall completed successfully.\n"
echo "Note: If 'Start at Login' was enabled, verify and remove any remaining entry in:"
echo "      System Settings -> General -> Login Items & Extensions"
