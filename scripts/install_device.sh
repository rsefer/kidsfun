#!/usr/bin/env bash

# Builds, installs and launches the app on a physical device.
# Usage: install_device.sh iphone|appletv   (uses DEVICE_ID / TV_DEVICE_ID from .env)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_PATH="$REPO_ROOT/.env"
KIND="${1:-}"

if [[ $# -ne 1 ]]; then
  echo "Usage: $(basename "$0") iphone|appletv" >&2
  exit 1
fi

source "$SCRIPT_DIR/load_env.sh"
load_device_env "$CONFIG_PATH"

case "$KIND" in
  iphone)
    DEVICE="$DEVICE_ID"
    ID_NAME="DEVICE_ID"
    LABEL="iPhone"
    SDK_DIR="Debug-iphoneos"
    ;;
  appletv)
    DEVICE="$TV_DEVICE_ID"
    ID_NAME="TV_DEVICE_ID"
    LABEL="Apple TV"
    SDK_DIR="Debug-appletvos"
    ;;
  *)
    echo "Unknown device kind '$KIND'. Use iphone or appletv." >&2
    exit 1
    ;;
esac
DERIVED_DATA="$REPO_ROOT/build/$KIND"

if [[ ! "$DEVICE" =~ ^[[:xdigit:]-]+$ ]]; then
  echo "Set $ID_NAME in .env or on the command line using 'make devices'. Copy .env.example to .env if needed." >&2
  exit 1
fi

for tool in xcodebuild xcrun; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "$tool is required but not found in PATH." >&2
    exit 1
  fi
done

if ! xcrun devicectl list devices 2>/dev/null | grep "$DEVICE" | grep -qE ' (available|connected)'; then
  echo "The $LABEL ($DEVICE) is not reachable." >&2
  exit 1
fi

echo "Building $LABEL app..."
xcodebuild \
  -project "$REPO_ROOT/kidsfun.xcodeproj" \
  -scheme kidsfun \
  -configuration Debug \
  -destination "id=$DEVICE" \
  -derivedDataPath "$DERIVED_DATA" \
  -allowProvisioningUpdates \
  build

APP_PATH="$DERIVED_DATA/Build/Products/$SDK_DIR/Sefer Kids Fun.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Built app not found: $APP_PATH" >&2
  exit 1
fi

echo "Installing $LABEL app..."
if ! xcrun devicectl device install app --device "$DEVICE" "$APP_PATH"; then
  echo "Install failed; retrying once..." >&2
  sleep 2
  xcrun devicectl device install app --device "$DEVICE" "$APP_PATH"
fi

echo "Launching $LABEL app..."
APP_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP_PATH/Info.plist")"
xcrun devicectl device process launch --device "$DEVICE" "$APP_ID"
