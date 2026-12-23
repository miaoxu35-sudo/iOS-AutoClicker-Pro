#!/usr/bin/env bash
set -euo pipefail

# Packages standalone SimpleAutoClicker.ipa (built-in WebBrowser + Playground)
# with Frameworks/SimpleAutoClicker.dylib embedded and ad-hoc signed.
# Installable directly via TrollStore, or via Sideloadly / AltStore / SideStore / ESign / Feather.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${ROOT_DIR}"

OUT_DIR="${1:-build}"
MIN_IOS="14.0"
APP_NAME="SimpleAutoClicker"
DYLIB_PATH="${OUT_DIR}/${APP_NAME}.dylib"
PAYLOAD_DIR="${OUT_DIR}/Payload"
APP_DIR="${PAYLOAD_DIR}/${APP_NAME}.app"
IPA_PATH="${OUT_DIR}/${APP_NAME}.ipa"

if [ ! -f "${DYLIB_PATH}" ]; then
    echo "Building ${DYLIB_PATH} first..."
    "${SCRIPT_DIR}/build_dylib.sh" "${OUT_DIR}"
fi

SDK_PATH="$(xcrun --sdk iphoneos --show-sdk-path)"

rm -rf "${PAYLOAD_DIR}" "${IPA_PATH}"
mkdir -p "${APP_DIR}/Frameworks"

echo "Generating app icons..."
swift - "${APP_DIR}" <<'SWIFT'
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let outDir = CommandLine.arguments[1]
let icons: [(String, Int)] = [
    ("AppIcon60x60@2x.png", 120),
    ("AppIcon60x60@3x.png", 180),
    ("AppIcon76x76@2x.png", 152),
]

for (name, size) in icons {
    let w = size, h = size
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil, width: w, height: h,
        bitsPerComponent: 8, bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { continue }

    let s = CGFloat(size)
    // Dark gradient background
    let colors = [
        CGColor(red: 0.05, green: 0.11, blue: 0.22, alpha: 1.0),
        CGColor(red: 0.09, green: 0.28, blue: 0.48, alpha: 1.0),
    ] as CFArray
    if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: s), end: CGPoint(x: s, y: 0), options: [])
    }

    // Outer cyan crosshair ring
    let cx = s * 0.5, cy = s * 0.5
    let r = s * 0.30
    ctx.setStrokeColor(CGColor(red: 0.0, green: 0.82, blue: 1.0, alpha: 1.0))
    ctx.setLineWidth(s * 0.055)
    ctx.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
    ctx.strokePath()

    // 4 crosshair ticks
    let tickIn = r * 0.72, tickOut = r * 1.32
    ctx.setLineCap(.round)
    for (dx, dy) in [(1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (0.0, -1.0)] {
        ctx.move(to: CGPoint(x: cx + CGFloat(dx) * tickIn, y: cy + CGFloat(dy) * tickIn))
        ctx.addLine(to: CGPoint(x: cx + CGFloat(dx) * tickOut, y: cy + CGFloat(dy) * tickOut))
    }
    ctx.strokePath()

    // Inner bright amber tap dot
    let dotR = s * 0.10
    ctx.setFillColor(CGColor(red: 1.0, green: 0.65, blue: 0.05, alpha: 1.0))
    ctx.fillEllipse(in: CGRect(x: cx - dotR, y: cy - dotR, width: dotR * 2, height: dotR * 2))

    guard let img = ctx.makeImage() else { continue }
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(name)
    if let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) {
        CGImageDestinationAddImage(dest, img, nil)
        CGImageDestinationFinalize(dest)
    }
}
SWIFT

echo "Copying Info.plist and embedded dylib..."
cp app/Info.plist "${APP_DIR}/Info.plist"
cp "${DYLIB_PATH}" "${APP_DIR}/Frameworks/${APP_NAME}.dylib"

echo "Compiling host app binary..."
xcrun --sdk iphoneos clang \
    -arch arm64 \
    -isysroot "${SDK_PATH}" \
    -miphoneos-version-min="${MIN_IOS}" \
    -fobjc-arc \
    -O2 \
    -Wall \
    -Wno-deprecated-declarations \
    -framework Foundation \
    -framework UIKit \
    -framework WebKit \
    -framework CoreGraphics \
    -framework QuartzCore \
    -Wl,-rpath,@executable_path/Frameworks \
    "${DYLIB_PATH}" \
    app/main.m \
    -o "${APP_DIR}/${APP_NAME}"

echo "Ad-hoc signing app bundle..."
codesign --force --sign - "${APP_DIR}/Frameworks/${APP_NAME}.dylib"
codesign --force --sign - "${APP_DIR}"

echo "Packaging ${IPA_PATH}..."
(cd "${OUT_DIR}" && zip -qr "${APP_NAME}.ipa" Payload)

echo "=== IPA Verification ==="
lipo -info "${APP_DIR}/${APP_NAME}"
otool -L "${APP_DIR}/${APP_NAME}"
ls -lh "${IPA_PATH}"
