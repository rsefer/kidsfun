#!/usr/bin/env bash

# Builds, installs and launches the app on a physical device.
# Usage: install_device.sh iphone|appletv   (uses DEVICE_ID / TV_DEVICE_ID from .env)
# Either may list several comma-separated identifiers; the app goes to each one, and a device that is
# unreachable (asleep, away) is reported without stopping the rest.
# When an iPhone cannot be reached or the install fails (not when the build fails), the build is sent over Tailscale instead
# (scripts/ota.sh): open the address it prints on the iPhone and tap Install. IPHONE_FALLBACK=0 turns that off.
# Apple TV has no over-the-air install, so it has no fallback.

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
source "$SCRIPT_DIR/quiet.sh"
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

for tool in xcodebuild xcrun; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "$tool is required but not found in PATH." >&2
    exit 1
  fi
done

IDS=()
IFS=',' read -r -a IDS <<< "$DEVICE"
if [[ ${#IDS[@]} -eq 0 || -z "${IDS[0]}" ]]; then
  echo "Set $ID_NAME in .env or on the command line using 'make devices' (comma-separate several). Copy .env.example to .env if needed." >&2
  exit 1
fi
for id in "${IDS[@]}"; do
  if [[ ! "$id" =~ ^[[:xdigit:]-]+$ ]]; then
    echo "Invalid $ID_NAME entry '$id'. Use identifiers from 'make devices', separated by commas." >&2
    exit 1
  fi
done

install_on() {
  local device="$1"

  if ! xcrun devicectl list devices 2>/dev/null | grep "$device" | grep -qE ' (available|connected)'; then
    echo "The $LABEL ($device) is not reachable." >&2
    return 1
  fi

  if xcrun devicectl list devices 2>/dev/null | grep "$device" | grep -q 'no DDI'; then
    echo "The $LABEL ($device) is still preparing for development (first connection). Keep it awake and try again in a minute or two." >&2
    return 1
  fi

  # A failed build returns 2: the phone was never the problem, so there is nothing to send over Tailscale.
  run_quiet "Building the $LABEL app for $device" xcodebuild \
    -project "$REPO_ROOT/kidsfun.xcodeproj" \
    -scheme kidsfun \
    -configuration Debug \
    -destination "id=$device" \
    -derivedDataPath "$DERIVED_DATA" \
    -allowProvisioningUpdates \
    -allowProvisioningDeviceRegistration \
    build || return 2

  local app_path="$DERIVED_DATA/Build/Products/$SDK_DIR/Sefer Kids Fun.app"
  if [[ ! -d "$app_path" ]]; then
    echo "Built app not found: $app_path" >&2
    return 2
  fi

  if ! run_quiet "Installing on $device" xcrun devicectl device install app --device "$device" "$app_path" 2>/dev/null; then
    sleep 2
    run_quiet "Installing on $device (second try)" xcrun devicectl device install app --device "$device" "$app_path" || return 1
  fi

  local app_id
  app_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app_path/Info.plist")"
  run_quiet "Launching on $device" xcrun devicectl device process launch --device "$device" "$app_id"
}

succeeded=()
failed=()
unreachable=0
for id in "${IDS[@]}"; do
  status=0
  install_on "$id" || status=$?
  if [[ $status -eq 0 ]]; then
    succeeded+=("$id")
  else
    failed+=("$id")
    [[ $status -eq 2 ]] || unreachable=1
  fi
done

echo "Installed on ${#succeeded[@]} of ${#IDS[@]} $LABEL device(s)."
if [[ ${#failed[@]} -gt 0 ]]; then
  echo "Failed: ${failed[*]}" >&2
  if [[ "$KIND" == "iphone" && $unreachable -eq 1 && "${IPHONE_FALLBACK:-1}" != "0" ]]; then
    echo "Sending the build over Tailscale instead..." >&2
    bash "$SCRIPT_DIR/ota.sh" publish && exit 0
  fi
  exit 1
fi
