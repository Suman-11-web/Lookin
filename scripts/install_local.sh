#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_SRC="$ROOT_DIR/build/Lookin.app"
APP_DST="/Applications/Lookin.app"

echo "==> Quitting any running Lookin instance..."
pkill -x Lookin 2>/dev/null || true
sleep 0.5

echo "==> Building fresh Lookin.app..."
bash "$ROOT_DIR/scripts/build_app.sh"

echo "==> Installing to $APP_DST..."
rm -rf "$APP_DST"
cp -R "$APP_SRC" "$APP_DST"
xattr -cr "$APP_DST" 2>/dev/null || true

echo "==> Launching Lookin..."
open "$APP_DST"
echo "==> Done! Lookin 1.0.1 is now installed and running from /Applications/Lookin.app"
