#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Lookin"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
ARCH="$(uname -m)"
SDK_PATH="$(xcrun --show-sdk-path)"

echo "==> Compiling $APP_NAME ($ARCH, Swift 6 Release)..."
cd "$ROOT_DIR"
mkdir -p "$BUILD_DIR"

SWIFT_FILES=()
while IFS= read -r file; do
    SWIFT_FILES+=("$file")
done < <(find "$ROOT_DIR/Sources/Lookin" -name "*.swift" | sort)

swiftc \
    -O \
    -parse-as-library \
    -swift-version 6 \
    -target "${ARCH}-apple-macosx14.0" \
    -sdk "$SDK_PATH" \
    -framework AppKit \
    -framework SwiftUI \
    -framework AVFoundation \
    -framework Vision \
    -framework CoreML \
    -framework CryptoKit \
    -framework LocalAuthentication \
    -framework Security \
    -framework CoreWLAN \
    -framework CoreLocation \
    -framework CoreGraphics \
    -framework Accelerate \
    -framework IOKit \
    -o "$BUILD_DIR/$APP_NAME" \
    "${SWIFT_FILES[@]}"

echo "==> Packaging $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$ROOT_DIR/Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

if [[ -f "$ROOT_DIR/Resources/AppIcon.icns" ]]; then
    cp "$ROOT_DIR/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

if [[ -d "$ROOT_DIR/Resources/Models" ]]; then
    cp -R "$ROOT_DIR/Resources/Models" "$APP_BUNDLE/Contents/Resources/"
fi

echo "==> Ad-hoc code signing $APP_BUNDLE..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> Build succeeded! Launch with: open \"$APP_BUNDLE\""
