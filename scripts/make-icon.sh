#!/bin/bash
#
# Generates AppIcon.icns in the repo root from the same 96-unit grid as docs/logo.svg.
# Needs swift, sips and iconutil.
#
#   ./scripts/make-icon.sh

set -euo pipefail

GREEN='\033[0;32m'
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

ICONSET="/tmp/AppIcon.iconset"
mkdir -p "$ICONSET"
rm -f "$ICONSET"/*.png

echo "→ Rendering 1024x1024 master icon from vector coordinates..."
cat > /tmp/make_icon.swift <<'SWIFT'
import AppKit

// 96-unit reference grid matching docs/logo.svg.
let grid: CGFloat = 96
let canvas: CGFloat = 1024
let s = canvas / grid

let dark = NSColor(calibratedWhite: 0.11, alpha: 1)
let blue = NSColor(calibratedRed: 0.04, green: 0.52, blue: 1, alpha: 1)
let white = NSColor.white

let image = NSImage(size: NSSize(width: canvas, height: canvas))
image.lockFocus()

// Convert SVG grid coordinates (top-left origin) to AppKit (bottom-left origin).
func pt(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
    NSPoint(x: x * s, y: (grid - y) * s)
}

func roundRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ color: NSColor) {
    let o = pt(x, y + h)
    let path = NSBezierPath(roundedRect: CGRect(x: o.x, y: o.y, width: w * s, height: h * s),
                            xRadius: r * s, yRadius: r * s)
    color.setFill()
    path.fill()
}

func poly(_ points: [NSPoint], color: NSColor) {
    let path = NSBezierPath()
    path.move(to: pt(points[0].x, points[0].y))
    for p in points.dropFirst() {
        path.line(to: pt(p.x, p.y))
    }
    path.close()
    color.setFill()
    path.fill()
}

roundRect(0, 0, 96, 96, 24, dark)

roundRect(6, 34, 30, 28, 6, white)
roundRect(60, 34, 30, 28, 6, white)

poly([NSPoint(x: 56, y: 42), NSPoint(x: 48, y: 37), NSPoint(x: 48, y: 47)], color: blue)
roundRect(40, 40.5, 8, 3, 0, blue)

poly([NSPoint(x: 40, y: 54), NSPoint(x: 48, y: 49), NSPoint(x: 48, y: 59)], color: blue)
roundRect(48, 52.5, 8, 3, 0, blue)

image.unlockFocus()

if let tiff = image.tiffRepresentation,
   let bitmap = NSBitmapImageRep(data: tiff),
   let png = bitmap.representation(using: .png, properties: [:]) {
    try png.write(to: URL(fileURLWithPath: "/tmp/icon_1024.png"))
} else {
    fputs("Error: Failed to render raster icon image\n", stderr)
    exit(1)
}
SWIFT

swift /tmp/make_icon.swift

BASE="/tmp/icon_1024.png"
if [ ! -f "$BASE" ]; then
    echo -e "${RED}Error: Base icon generation failed (/tmp/icon_1024.png missing)${NC}" >&2
    exit 1
fi

echo "→ Downsampling into multi-resolution iconset..."
sizes=(16 32 64 128 256 512 1024)
for s in "${sizes[@]}"; do
    sips -z "$s" "$s" "$BASE" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null 2>&1
    if [ "$s" -le 512 ]; then
        s2=$((s * 2))
        sips -z "$s2" "$s2" "$BASE" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null 2>&1
    fi
done

echo "→ Compiling iconset into AppIcon.icns..."
iconutil -c icns "$ICONSET" -o "AppIcon.icns" >/dev/null 2>&1
cp "AppIcon.icns" "$ICONSET/AppIcon.icns" 2>/dev/null || true

echo -e "\n${GREEN}✓${NC} Generated AppIcon.icns"
