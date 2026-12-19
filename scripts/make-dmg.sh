#!/bin/bash
#
# Builds EdgePortals-<version>.dmg in the repo root.
# The version comes from AppInfo.version in the Swift sources.
#
# Environment:
#   EDGEPORTALS_SIGN_IDENTITY  Signing identity name or SHA-1. Defaults to ad-hoc ("-"),
#                              so no signing identity is embedded in the app.
#   EDGEPORTALS_SKIP_LINT=1    Skip SwiftLint.
#
# An ad-hoc signature changes on every build, so users grant Input Monitoring and
# Accessibility again after each update.
#
#   ./scripts/make-dmg.sh

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

cd "$(dirname "$0")/.."

APP_NAME="EdgePortals"
STAGE=".build/dmg-stage"
APP_DIR="${STAGE}/${APP_NAME}.app"

# The version lives in the Swift sources only; stop if it cannot be read.
APP_VERSION="$(grep -rhE 'static let version = "' Sources | sed -n 's/.*static let version = "\(.*\)".*/\1/p' | head -1)"
if [[ -z "$APP_VERSION" ]]; then
    echo -e "${RED}Could not read AppInfo.version from Sources.${NC}" >&2
    exit 1
fi
DMG="${APP_NAME}-${APP_VERSION}.dmg"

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
    fi
fi

echo "→ Compiling in release mode..."
swift build -c release

rm -rf "$STAGE"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp ".build/release/${APP_NAME}" "$APP_DIR/Contents/MacOS/${APP_NAME}"

if [ ! -f AppIcon.icns ]; then
    echo "→ AppIcon.icns not found, generating from script..."
    bash scripts/make-icon.sh
fi
cp AppIcon.icns "$APP_DIR/Contents/Resources/AppIcon.icns"

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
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
    <string>${APP_VERSION}</string>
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

IDENTITY="${EDGEPORTALS_SIGN_IDENTITY:--}"
SIGN_ARGS=(--force --sign "$IDENTITY")
[[ "$IDENTITY" != "-" ]] && SIGN_ARGS+=(--options runtime)
codesign "${SIGN_ARGS[@]}" "$APP_DIR"
codesign --verify --strict "$APP_DIR"

ln -s /Applications "$STAGE/Applications"
rm -f "$DMG"
diskutil image create from --volumeName "Edge Portals" --format UDZO "$STAGE" "$DMG" > /dev/null
hdiutil verify -quiet "$DMG"

echo -e "\n${GREEN}✓${NC} Built ${DMG} (signature: ${IDENTITY/#-/ad-hoc})"
echo "  SHA-256: $(shasum -a 256 "$DMG" | cut -d' ' -f1)"
