#!/usr/bin/env bash

# Builds the app, boots the configured simulator, installs and launches it.
# Usage: [SIMULATOR_ID=<UDID> | TV_SIMULATOR_ID=<UDID>] install_simulator.sh [ios|tvos]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_PATH="$REPO_ROOT/.env"
PLATFORM="${1:-ios}"

if [[ $# -gt 1 ]]; then
  echo "Usage: $(basename "$0") [ios|tvos]" >&2
  exit 1
fi

source "$SCRIPT_DIR/load_env.sh"
load_device_env "$CONFIG_PATH"

case "$PLATFORM" in
  ios)
    TARGET_ID="$SIMULATOR_ID"
    ID_NAME="SIMULATOR_ID"
    SDK_DIR="Debug-iphonesimulator"
    DERIVED_DATA="$REPO_ROOT/build/ios-simulator"
    ;;
  tvos)
    TARGET_ID="$TV_SIMULATOR_ID"
    ID_NAME="TV_SIMULATOR_ID"
    SDK_DIR="Debug-appletvsimulator"
    DERIVED_DATA="$REPO_ROOT/build/tvos-simulator"
    ;;
  *)
    echo "Unknown platform '$PLATFORM'. Use ios or tvos." >&2
    exit 1
    ;;
esac

if [[ ! "$TARGET_ID" =~ ^[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}$ ]]; then
  echo "Set $ID_NAME in .env or on the command line using a UDID from 'make simulators'. Copy .env.example to .env if needed." >&2
  exit 1
fi

for tool in xcodebuild xcrun xcode-select open; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "$tool is required but not found in PATH." >&2
    exit 1
  fi
done

DEVELOPER_DIRECTORY="${DEVELOPER_DIR:-$(xcode-select -p)}"
FRONTEND_APP=""
for candidate in \
  "$DEVELOPER_DIRECTORY/Applications/Simulator.app" \
  "$DEVELOPER_DIRECTORY/../Applications/Simulator.app" \
  "$DEVELOPER_DIRECTORY/../Applications/DeviceHub.app"; do
  if [[ -d "$candidate" ]]; then
    FRONTEND_APP="$candidate"
    break
  fi
done
if [[ -z "$FRONTEND_APP" ]]; then
  echo "Neither Simulator.app nor DeviceHub.app was found in the selected Xcode." >&2
  exit 1
fi

echo "Building for $PLATFORM simulator $TARGET_ID..."
xcodebuild \
  -project "$REPO_ROOT/kidsfun.xcodeproj" \
  -scheme kidsfun \
  -configuration Debug \
  -destination "id=$TARGET_ID" \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=YES \
  CODE_SIGN_IDENTITY=- \
  build

APP_PATH="$DERIVED_DATA/Build/Products/$SDK_DIR/Sefer Kids Fun.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Built app not found: $APP_PATH" >&2
  exit 1
fi

echo "Opening simulator frontend..."
if [[ "$FRONTEND_APP" == */Simulator.app ]]; then
  open -a "$FRONTEND_APP" --args -CurrentDeviceUDID "$TARGET_ID"
else
  open -a "$FRONTEND_APP"
fi

echo "Booting simulator..."
xcrun simctl bootstatus "$TARGET_ID" -b

echo "Installing simulator app..."
xcrun simctl install "$TARGET_ID" "$APP_PATH"

echo "Launching simulator app..."
APP_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP_PATH/Info.plist")"
xcrun simctl launch --terminate-running-process "$TARGET_ID" "$APP_ID"
