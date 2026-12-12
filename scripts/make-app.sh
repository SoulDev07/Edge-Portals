#!/bin/bash
#
# make-app.sh - Compile and assemble the EdgePortals.app macOS bundle
#
# Usage:
#   ./scripts/make-app.sh
#
# Environment Variables:
#   EDGEPORTALS_SIGN_IDENTITY  Code signing identity name or SHA-1 hash.
#                              Defaults to the first "Apple Development" identity
#                              found in keychain, falling back to ad-hoc ("-").
#   EDGEPORTALS_NO_OPEN=1     Skip launching EdgePortals.app after build.
#   EDGEPORTALS_SKIP_LINT=1   Skip SwiftLint validation prior to compilation.
#
# Description:
#   1. Runs SwiftLint (if installed and not skipped).
#   2. Compiles the Swift project in release mode (-c release).
#   3. Generates the standard macOS application bundle structure:
#        EdgePortals.app/Contents/{MacOS,Resources,Info.plist}
#   4. Packages or generates the application icon (AppIcon.icns).
#   5. Writes Info.plist with LSUIElement=true (agent/menu-bar application).
#   6. Signs the bundle using a keychain code signing identity (or ad-hoc).
#   7. Verifies the signature with strict codesign validation.
#   8. Launches the application (unless EDGEPORTALS_NO_OPEN=1).
#
# Code Signing & TCC Notes:
#   macOS Transparency, Consent, and Control (TCC) binds Input Monitoring and
#   Accessibility permissions to the bundle's Designated Requirement (DR).
#   - Certificate signature: Maintains a stable DR across builds, preserving
#     granted permissions.
#   - Ad-hoc signature ("-"): Produces a new DR hash on each compilation,
#     requiring permission re-authorization on every rebuild.
#
# Requirements:
#   - macOS 14.0+
#   - Swift 6.4+ (Xcode Command Line Tools)
#   - Optional: swiftlint (`brew install swiftlint`)
#
# Exit Codes:
#   0  Success
#   1  Lint error, build error, or signature failure
#

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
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

# 1. SwiftLint: Validate source syntax and formatting if installed.
if [[ "${EDGEPORTALS_SKIP_LINT:-}" != "1" ]]; then
    if command -v swiftlint >/dev/null 2>&1; then
        echo "→ Running SwiftLint..."
        if ! swiftlint lint --strict --quiet; then
            echo -e "${RED}SwiftLint found violations. Fix them (swiftlint --fix)${NC}" >&2
            echo "or run with EDGEPORTALS_SKIP_LINT=1 to skip this check." >&2
            exit 1
        fi
    else
        echo -e "${YELLOW}SwiftLint not installed - skipping lint check.${NC}"
        echo "  Install it with: brew install swiftlint"
    fi
fi

# 2. Compile: Build optimized release binary.
echo "→ Compiling in release mode..."
swift build -c release

# 3. Bundle layout: Assemble macOS .app directory structure.
APP_DIR="${APP_NAME}.app"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

cp ".build/release/${APP_NAME}" "$APP_DIR/Contents/MacOS/${APP_NAME}"

# 4. Icon assets: Use existing ICNS or invoke make-icon.sh to generate one.
if [ -f "/private/tmp/AppIcon.iconset/icon_1024x1024.png" ]; then
    iconutil -c icns /private/tmp/AppIcon.iconset -o "$APP_DIR/Contents/Resources/AppIcon.icns"
elif [ -f "AppIcon.icns" ]; then
    cp "AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
else
    echo "→ AppIcon.icns not found, generating from script..."
    ./scripts/make-icon.sh
    if [ -f "AppIcon.icns" ]; then
        cp "AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
    fi
fi

# 5. Info.plist: Define application metadata and agent status.
# LSUIElement=true configures the app as an agent (menu bar item without Dock presence).
cat > "$APP_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>EdgePortals</string>
    <key>CFBundleDisplayName</key>
    <string>Edge Portals</string>
    <key>CFBundleIdentifier</key>
    <string>com.edgeportals.app</string>
    <key>CFBundleExecutable</key>
    <string>EdgePortals</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 Edge Portals. All rights reserved.</string>
</dict>
</plist>
PLIST

# 6. Identity resolution: Locate a code signing certificate.
# Prefers "Apple Development" to maintain persistent TCC permission grants across builds.
pick_identity() {
    local line id first=""
    while IFS= read -r line; do
        [[ "$line" != *"\""* ]] && continue
        id="${line#*\"}"; id="${id%\"*}"
        [[ -z "$first" ]] && first="$id"
        [[ "$id" == *"Apple Development"* ]] && { echo "$id"; return 0; }
    done < <(security find-identity -v -p codesigning 2>/dev/null)
    [[ -n "$first" ]] && { echo "$first"; return 0; }
    return 1
}

if [[ -z "${EDGEPORTALS_SIGN_IDENTITY:-}" ]]; then
    EDGEPORTALS_SIGN_IDENTITY="$(pick_identity || true)"
fi

# 7. Code signing: Sign bundle with hardened runtime (if certificate available) or ad-hoc.
SIGN_ARGS=(--force)
if [[ -n "${EDGEPORTALS_SIGN_IDENTITY}" ]]; then
    SIGN_ARGS+=(--options runtime --sign "${EDGEPORTALS_SIGN_IDENTITY}")
    echo "→ Signing with identity: ${EDGEPORTALS_SIGN_IDENTITY}"
else
    SIGN_ARGS+=(--sign -)
    echo -e "${YELLOW}→ No signing certificate found; falling back to ad-hoc signature.${NC}"
    echo "  Notice: Ad-hoc signatures change per build, requiring TCC permission re-grants."
    echo "  To persist permissions across builds:"
    echo "  - Add an Apple ID in Xcode: Settings -> Accounts (free account provides Apple Development)"
    echo "  - Or create a self-signed code signing certificate via Keychain Access"
fi

codesign "${SIGN_ARGS[@]}" "$APP_DIR"
codesign --verify --strict "$APP_DIR" && SIGN_STATUS="valid" || SIGN_STATUS="INVALID"

echo -e "\n${GREEN}✓${NC} Built ${APP_DIR} (${SIGN_STATUS} signature: ${EDGEPORTALS_SIGN_IDENTITY:--ad-hoc})"
echo "  Run manually: open ${APP_DIR}"

# 8. Execution: Launch newly built app unless suppressed (e.g. during install.sh).
if [[ "${EDGEPORTALS_NO_OPEN:-}" != "1" ]]; then
    open "$APP_DIR"
fi
