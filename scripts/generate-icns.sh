#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || -z "${1:-}" ]]; then
  echo "Usage: $0 <output-icns-path>" >&2
  exit 1
fi

OUTPUT_ICNS="$1"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Error: Icon generation requires macOS (sips and iconutil)." >&2
  exit 1
fi

for cmd in swift sips iconutil; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: Required tool '$cmd' not found." >&2
    exit 1
  fi
done

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

RENDER_SCRIPT="${WORK_DIR}/render_icon.swift"
BASE_PNG="${WORK_DIR}/icon_1024.png"
ICONSET_DIR="${WORK_DIR}/AppIcon.iconset"

cat > "$RENDER_SCRIPT" <<'SWIFT'
import CoreGraphics
import CoreText
import Foundation
import ImageIO

guard CommandLine.arguments.count == 2 else {
    fputs("Usage: render_icon.swift <output.png>\n", stderr)
    exit(1)
}

let outputPath = CommandLine.arguments[1]
let size = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fputs("Failed to create CGContext\n", stderr)
    exit(1)
}

ctx.clear(CGRect(x: 0, y: 0, width: size, height: size))

let inset: CGFloat = 100.0
let tileRect = CGRect(
    x: inset,
    y: inset,
    width: CGFloat(size) - inset * 2.0,
    height: CGFloat(size) - inset * 2.0
)
let cornerRadius = tileRect.width * (14.0 / 64.0)
let roundedPath = CGPath(
    roundedRect: tileRect,
    cornerWidth: cornerRadius,
    cornerHeight: cornerRadius,
    transform: nil
)

ctx.addPath(roundedPath)
ctx.setFillColor(CGColor(red: 192.0 / 255.0, green: 38.0 / 255.0, blue: 211.0 / 255.0, alpha: 1.0))
ctx.fillPath()

let fontSize = tileRect.width * (26.0 / 64.0)
guard let sysFont = CTFontCreateUIFontForLanguage(.system, fontSize, nil) else {
    fputs("Failed to create system CTFont\n", stderr)
    exit(1)
}
let font = CTFontCreateCopyWithSymbolicTraits(sysFont, fontSize, nil, .traitBold, .traitBold) ?? sysFont
let whiteColor = CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
let attributes: [CFString: Any] = [
    kCTFontAttributeName: font,
    kCTForegroundColorAttributeName: whiteColor
]

guard let attrString = CFAttributedStringCreate(nil, "MS" as CFString, attributes as CFDictionary) else {
    fputs("Failed to create attributed string\n", stderr)
    exit(1)
}

let line = CTLineCreateWithAttributedString(attrString)
let bounds = CTLineGetBoundsWithOptions(line, [.useGlyphPathBounds])

ctx.textMatrix = .identity
ctx.textPosition = CGPoint(
    x: tileRect.midX - bounds.midX,
    y: tileRect.midY - bounds.midY
)
CTLineDraw(line, ctx)

guard let image = ctx.makeImage() else {
    fputs("Failed to render CGImage\n", stderr)
    exit(1)
}

let outputURL = URL(fileURLWithPath: outputPath) as CFURL
guard let destination = CGImageDestinationCreateWithURL(outputURL, "public.png" as CFString, 1, nil) else {
    fputs("Failed to create PNG destination\n", stderr)
    exit(1)
}
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else {
    fputs("Failed to finalize PNG output\n", stderr)
    exit(1)
}
SWIFT

swift "$RENDER_SCRIPT" "$BASE_PNG"

mkdir -p "$ICONSET_DIR" "$(dirname "$OUTPUT_ICNS")"

sips -z 16 16     "$BASE_PNG" --out "${ICONSET_DIR}/icon_16x16.png" >/dev/null
sips -z 32 32     "$BASE_PNG" --out "${ICONSET_DIR}/icon_16x16@2x.png" >/dev/null
sips -z 32 32     "$BASE_PNG" --out "${ICONSET_DIR}/icon_32x32.png" >/dev/null
sips -z 64 64     "$BASE_PNG" --out "${ICONSET_DIR}/icon_32x32@2x.png" >/dev/null
sips -z 128 128   "$BASE_PNG" --out "${ICONSET_DIR}/icon_128x128.png" >/dev/null
sips -z 256 256   "$BASE_PNG" --out "${ICONSET_DIR}/icon_128x128@2x.png" >/dev/null
sips -z 256 256   "$BASE_PNG" --out "${ICONSET_DIR}/icon_256x256.png" >/dev/null
sips -z 512 512   "$BASE_PNG" --out "${ICONSET_DIR}/icon_256x256@2x.png" >/dev/null
sips -z 512 512   "$BASE_PNG" --out "${ICONSET_DIR}/icon_512x512.png" >/dev/null
cp "$BASE_PNG" "${ICONSET_DIR}/icon_512x512@2x.png"

iconutil -c icns "$ICONSET_DIR" -o "$OUTPUT_ICNS"
