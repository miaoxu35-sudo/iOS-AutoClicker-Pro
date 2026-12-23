#!/usr/bin/env bash
set -euo pipefail

# Standalone macOS + Xcode SDK build script for SimpleAutoClicker.dylib
# Produces a zero-dependency, ad-hoc signed arm64 iOS 14.0+ dylib suitable for
# TrollFools, LiveContainer, Sideloadly, ESign, and Feather.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${ROOT_DIR}"

OUT_DIR="${1:-build}"
DYLIB_NAME="SimpleAutoClicker.dylib"
OUT_DYLIB="${OUT_DIR}/${DYLIB_NAME}"
MIN_IOS="14.0"

ZSF_ADD="ZSFakeTouch/ZSFakeTouchDome/ZSFakeTouch/addition"
if [ ! -f "${ZSF_ADD}/UITouch-KIFAdditions.m" ]; then
    echo "Error: ZSFakeTouch submodule is missing. Run: git submodule update --init --recursive" >&2
    exit 1
fi

SDK_PATH="$(xcrun --sdk iphoneos --show-sdk-path)"
echo "Using iOS SDK: ${SDK_PATH}"

rm -rf "${OUT_DIR}/obj"
mkdir -p "${OUT_DIR}/obj"

COMMON_FLAGS=(
    -arch arm64
    -isysroot "${SDK_PATH}"
    -miphoneos-version-min="${MIN_IOS}"
    -fobjc-arc
    -O2
    -Wall
    -Wno-deprecated-declarations
    -I src
    -I "${ZSF_ADD}"
)

SOURCES=(
    "src/ACIOHIDEvent.m"
    "src/ACModels.m"
    "src/ACTouchEngine.m"
    "src/ACTouchRecorder.m"
    "src/ACOverlayViews.m"
    "src/ACSettingsPanelView.m"
    "src/ACAutoClickerController.m"
    "${ZSF_ADD}/UITouch-KIFAdditions.m"
)

OBJS=()

echo "Compiling Tweak.x..."
xcrun --sdk iphoneos clang "${COMMON_FLAGS[@]}" -x objective-c -c Tweak.x -o "${OUT_DIR}/obj/Tweak.o"
OBJS+=("${OUT_DIR}/obj/Tweak.o")

for src in "${SOURCES[@]}"; do
    base="$(basename "${src}" .m)"
    obj="${OUT_DIR}/obj/${base}.o"
    echo "Compiling ${src}..."
    xcrun --sdk iphoneos clang "${COMMON_FLAGS[@]}" -c "${src}" -o "${obj}"
    OBJS+=("${obj}")
done

echo "Linking ${OUT_DYLIB}..."
xcrun --sdk iphoneos clang \
    -arch arm64 \
    -isysroot "${SDK_PATH}" \
    -miphoneos-version-min="${MIN_IOS}" \
    -dynamiclib \
    -ObjC \
    -install_name "@rpath/${DYLIB_NAME}" \
    -framework Foundation \
    -framework UIKit \
    -framework CoreGraphics \
    -framework QuartzCore \
    "${OBJS[@]}" \
    -o "${OUT_DYLIB}"

echo "Ad-hoc signing ${OUT_DYLIB}..."
codesign --force --sign - "${OUT_DYLIB}"

echo "=== Verification ==="
lipo -info "${OUT_DYLIB}"
otool -L "${OUT_DYLIB}"

# Verify zero substrate dependency
if otool -L "${OUT_DYLIB}" | grep -qiE "CydiaSubstrate|ElleKit|libsubstrate"; then
    echo "Error: Unexpected substrate dependency detected!" >&2
    exit 1
fi

echo "Build succeeded: ${OUT_DYLIB}"
