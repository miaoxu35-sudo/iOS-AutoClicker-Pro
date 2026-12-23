#!/usr/bin/env bash
set -euo pipefail

# Cross-compiles BOTH SimpleAutoClicker.dylib AND standalone SimpleAutoClicker.ipa
# directly on Linux (Ubuntu) using clang + ld64.lld + Theos iOS SDK + Procursus ldid.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${ROOT_DIR}"

OUT_DIR="${1:-build}"
SDK_PATH="${IOS_SDK_PATH:-/tmp/ios-toolchain/sdk/iPhoneOS16.5.sdk}"
LDID_BIN="${LDID_BIN:-/tmp/ios-toolchain/ldid_linux_x86_64}"
CLANG_BIN="${CLANG_BIN:-clang}"
MIN_IOS="14.0"
TARGET_TRIPLE="arm64-apple-ios${MIN_IOS}"

APP_NAME="SimpleAutoClicker"
DYLIB_NAME="${APP_NAME}.dylib"
OUT_DYLIB="${OUT_DIR}/${DYLIB_NAME}"
PAYLOAD_DIR="${OUT_DIR}/Payload"
APP_DIR="${PAYLOAD_DIR}/${APP_NAME}.app"
IPA_PATH="${OUT_DIR}/${APP_NAME}.ipa"

ZSF_ADD="ZSFakeTouch/ZSFakeTouchDome/ZSFakeTouch/addition"

if [ ! -d "${SDK_PATH}" ]; then
    echo "Error: iOS SDK not found at ${SDK_PATH}" >&2
    exit 1
fi
if [ ! -x "${LDID_BIN}" ]; then
    echo "Error: ldid not found or not executable at ${LDID_BIN}" >&2
    exit 1
fi

rm -rf "${OUT_DIR}/obj" "${PAYLOAD_DIR}" "${OUT_DYLIB}" "${IPA_PATH}"
mkdir -p "${OUT_DIR}/obj" "${APP_DIR}/Frameworks"

COMPILE_FLAGS=(
    -target "${TARGET_TRIPLE}"
    -isysroot "${SDK_PATH}"
    -fobjc-arc
    -O2
    -Wall
    -Wno-deprecated-declarations
    -I src
    -I "${ZSF_ADD}"
)

SOURCES=(
    "src/ACCompat.m"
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

echo "[1/5] Compiling Tweak.x & modules for ${TARGET_TRIPLE}..."
"${CLANG_BIN}" "${COMPILE_FLAGS[@]}" -x objective-c -c Tweak.x -o "${OUT_DIR}/obj/Tweak.o"
OBJS+=("${OUT_DIR}/obj/Tweak.o")

for src in "${SOURCES[@]}"; do
    base="$(basename "${src}" .m)"
    obj="${OUT_DIR}/obj/${base}.o"
    "${CLANG_BIN}" "${COMPILE_FLAGS[@]}" -c "${src}" -o "${obj}"
    OBJS+=("${obj}")
done

echo "[2/5] Linking ${OUT_DYLIB} with ld64.lld..."
"${CLANG_BIN}" \
    -target "${TARGET_TRIPLE}" \
    -isysroot "${SDK_PATH}" \
    -fuse-ld=lld \
    -dynamiclib \
    -ObjC \
    -Wl,-install_name,"@rpath/${DYLIB_NAME}" \
    -framework Foundation \
    -framework UIKit \
    -framework CoreGraphics \
    -framework QuartzCore \
    "${OBJS[@]}" \
    -o "${OUT_DYLIB}"

echo "[3/5] Ad-hoc signing ${OUT_DYLIB} with ldid..."
"${LDID_BIN}" -S "${OUT_DYLIB}"

echo "[4/5] Compiling & packaging standalone ${IPA_PATH}..."
python3 "${SCRIPT_DIR}/generate_icons.py" "${APP_DIR}"
cp app/Info.plist "${APP_DIR}/Info.plist"
cp "${OUT_DYLIB}" "${APP_DIR}/Frameworks/${DYLIB_NAME}"

"${CLANG_BIN}" \
    -target "${TARGET_TRIPLE}" \
    -isysroot "${SDK_PATH}" \
    -fuse-ld=lld \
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
    "${OUT_DYLIB}" \
    app/main.m \
    -o "${APP_DIR}/${APP_NAME}"

"${LDID_BIN}" -S "${APP_DIR}/Frameworks/${DYLIB_NAME}"
"${LDID_BIN}" -S "${APP_DIR}/${APP_NAME}"

(cd "${OUT_DIR}" && zip -qr "${APP_NAME}.ipa" Payload)

echo "[5/5] Verification:"
file "${OUT_DYLIB}" "${APP_DIR}/${APP_NAME}"
ls -lh "${OUT_DYLIB}" "${IPA_PATH}"
echo "SUCCESS!"
