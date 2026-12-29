#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-1.2.5}"
APP_NAME="Lookin"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
SDK_PATH="$(xcrun --show-sdk-path)"

cd "$ROOT_DIR"
mkdir -p "$BUILD_DIR"

SWIFT_FILES=()
while IFS= read -r file; do
    SWIFT_FILES+=("$file")
done < <(find "$ROOT_DIR/Sources/Lookin" -name "*.swift" | sort)

COMMON_FLAGS=(
    -O
    -parse-as-library
    -swift-version 6
    -sdk "$SDK_PATH"
    -framework AppKit
    -framework SwiftUI
    -framework AVFoundation
    -framework Vision
    -framework CoreML
    -framework CryptoKit
    -framework LocalAuthentication
    -framework Security
    -framework CoreWLAN
    -framework CoreLocation
    -framework CoreGraphics
    -framework Accelerate
    -framework IOKit
)

echo "==> Compiling arm64 (Apple Silicon)..."
swiftc "${COMMON_FLAGS[@]}" -target arm64-apple-macosx14.0 -o "$BUILD_DIR/Lookin-arm64" "${SWIFT_FILES[@]}"

echo "==> Compiling x86_64 (Intel)..."
swiftc "${COMMON_FLAGS[@]}" -target x86_64-apple-macosx14.0 -o "$BUILD_DIR/Lookin-x86_64" "${SWIFT_FILES[@]}"

echo "==> Merging Universal Binary..."
lipo -create -output "$BUILD_DIR/Lookin" "$BUILD_DIR/Lookin-arm64" "$BUILD_DIR/Lookin-x86_64"
lipo -info "$BUILD_DIR/Lookin"

echo "==> Packaging $APP_BUNDLE ($VERSION)..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"
cp "$BUILD_DIR/Lookin" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$ROOT_DIR/Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP_BUNDLE/Contents/Info.plist"

if [[ -f "$ROOT_DIR/Resources/AppIcon.icns" ]]; then
    cp "$ROOT_DIR/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi
if [[ -d "$ROOT_DIR/Resources/Models" ]]; then
    cp -R "$ROOT_DIR/Resources/Models" "$APP_BUNDLE/Contents/Resources/"
fi

codesign --force --deep --sign - "$APP_BUNDLE"

SKIP_APP_BUILD=1 bash "$ROOT_DIR/scripts/build_dmg.sh" "$VERSION"
echo "==> Done! Ready to upload to GitHub Releases: $BUILD_DIR/${APP_NAME}-${VERSION}.dmg"
