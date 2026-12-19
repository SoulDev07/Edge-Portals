# Shared helpers, sourced by the other scripts.

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

APP_NAME="EdgePortals"
BUNDLE_ID="com.edgeportals.app"

cat << 'BANNER'
  ___    _            ___           _        _     
 | __|__| |__ _ ___  | _ \___  _ _ | |_ __ _| |___ 
 | _|/ _` / _` / -_) |  _/ _ \| '_||  _/ _` | (_-< 
 |___\__,_\__, \___| |_| \___/|_|   \__\__,_|_/__/ 
          |___/                                    

BANNER

# Stops any running instance so its event tap does not hold files or permissions.
stop_app() {
    pkill -f "${APP_NAME}" 2>/dev/null || true
    sleep 1
}

# Resets the Input Monitoring and Accessibility grants for the app.
reset_permissions() {
    tccutil reset ListenEvent "${BUNDLE_ID}" 2>/dev/null && echo -e "  ${GREEN}✓${NC} Input Monitoring reset" || echo -e "  ${YELLOW}⚠${NC} Could not reset Input Monitoring directly"
    tccutil reset Accessibility "${BUNDLE_ID}" 2>/dev/null && echo -e "  ${GREEN}✓${NC} Accessibility reset" || echo -e "  ${YELLOW}⚠${NC} Could not reset Accessibility directly"
}
