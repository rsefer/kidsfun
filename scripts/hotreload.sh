#!/usr/bin/env bash

# Builds the app for the simulator with hot reload switched on, launches it with the injected hot-reload dylib, and
# waits until the engine is watching. After this, saving a Swift file in this git worktree reloads it in about a second.
# Normal Debug, beta and Release builds are untouched: this uses its own build folder and never links the engine into
# the app. Use scripts/hotreload_wait.py FILE to block until a save has been reloaded.
# Usage: [SIMULATOR_ID=<UDID> | TV_SIMULATOR_ID=<UDID>] hotreload.sh [ios|tvos]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# The worktree this script belongs to: the only place the engine is told to watch.
REPO_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"
PLATFORM="${1:-ios}"

source "$SCRIPT_DIR/load_env.sh"
load_device_env "$REPO_ROOT/.env"

case "$PLATFORM" in
  ios)
    TARGET_ID="${SIMULATOR_ID:-}"; ID_NAME="SIMULATOR_ID"
    SDK_DIR="Debug-iphonesimulator"; INJECTOR_DESTINATION="generic/platform=iOS Simulator"
    ;;
  tvos)
    TARGET_ID="${TV_SIMULATOR_ID:-}"; ID_NAME="TV_SIMULATOR_ID"
    SDK_DIR="Debug-appletvsimulator"; INJECTOR_DESTINATION="generic/platform=tvOS Simulator"
    ;;
  *)
    echo "Usage: $(basename "$0") [ios|tvos]" >&2
    exit 1
    ;;
esac

if [[ ! "$TARGET_ID" =~ ^[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}$ ]]; then
  echo "Set $ID_NAME in .env or on the command line using a UDID from 'make simulators'." >&2
  exit 1
fi

HOT_DIR="$REPO_ROOT/build/hotreload"
EVENTS="$HOT_DIR/events.jsonl"
APP_DERIVED="$HOT_DIR/app-$PLATFORM"
INJECTOR_DERIVED="$HOT_DIR/injector-$PLATFORM"
RESULT_BUNDLE="$HOT_DIR/app-$PLATFORM.xcresult"
INJECTOR="$INJECTOR_DERIVED/Build/Products/$SDK_DIR/PackageFrameworks/HotReloadInjector.framework/HotReloadInjector"
WARMUP="$REPO_ROOT/kidsfun/HotReloadWarmup.swift"
mkdir -p "$HOT_DIR"

echo "Building the hot-reload injector (InjectionLite + shim) for the $PLATFORM simulator..."
(cd "$SCRIPT_DIR/hotreload" && xcodebuild -scheme HotReloadInjector -configuration Debug \
  -destination "$INJECTOR_DESTINATION" -derivedDataPath "$INJECTOR_DERIVED" \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO build) > "$HOT_DIR/injector-build.log" 2>&1 || {
  tail -25 "$HOT_DIR/injector-build.log" >&2
  echo "Injector build failed. Full log: $HOT_DIR/injector-build.log" >&2
  exit 1
}
[[ -f "$INJECTOR" ]] || { echo "Injector not found: $INJECTOR" >&2; exit 1; }
codesign --force --sign - "$INJECTOR" >/dev/null 2>&1 || true

# Interposable linking and logged compiler commands are what let InjectionLite recompile one file and swap it in.
# The compilation cache would hide those commands, and the result bundle gives the full build log to read them from.
echo "Building the app with hot reload flags..."
rm -rf "$RESULT_BUNDLE"
xcodebuild \
  -project "$REPO_ROOT/kidsfun.xcodeproj" \
  -scheme kidsfun \
  -configuration Debug \
  -destination "id=$TARGET_ID" \
  -derivedDataPath "$APP_DERIVED" \
  -resultBundlePath "$RESULT_BUNDLE" \
  CODE_SIGNING_ALLOWED=YES \
  CODE_SIGN_IDENTITY=- \
  "OTHER_LDFLAGS=\$(inherited) -Xlinker -interposable" \
  EMIT_FRONTEND_COMMAND_LINES=YES \
  COMPILATION_CACHE_ENABLE_CACHING=NO \
  build > "$HOT_DIR/app-build.log" 2>&1 || {
  grep -E "error:" "$HOT_DIR/app-build.log" | sort -u | head -20 >&2
  echo "App build failed. Full log: $HOT_DIR/app-build.log" >&2
  exit 1
}

APP_PATH="$APP_DERIVED/Build/Products/$SDK_DIR/Sefer Kids Fun.app"
APP_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP_PATH/Info.plist")"

echo "Booting simulator $TARGET_ID..."
xcrun simctl bootstatus "$TARGET_ID" -b >/dev/null
xcrun simctl terminate "$TARGET_ID" "$APP_ID" >/dev/null 2>&1 || true
xcrun simctl install "$TARGET_ID" "$APP_PATH"

# Hand the engine the build log up front so it needn't search outside this worktree for one (it would otherwise add
# ~/Library to the folders it watches).
BUILD_LOG="$(ls -t "$APP_DERIVED"/Logs/Build/*.xcactivitylog 2>/dev/null | head -1 || true)"
if [[ -n "$BUILD_LOG" ]]; then
  xcrun simctl spawn "$TARGET_ID" defaults write "$APP_ID" HotReloadingBuildLogsDir "$BUILD_LOG"
fi

: > "$EVENTS"
echo "Launching with the injected engine, watching only $REPO_ROOT ..."
SIMCTL_CHILD_DYLD_INSERT_LIBRARIES="$INJECTOR" \
SIMCTL_CHILD_INJECTION_DIRECTORIES="$REPO_ROOT" \
SIMCTL_CHILD_HOTRELOAD_ROOT="$REPO_ROOT" \
SIMCTL_CHILD_HOTRELOAD_EVENTS_FILE="$EVENTS" \
  xcrun simctl launch --terminate-running-process "$TARGET_ID" "$APP_ID"

python3 "$SCRIPT_DIR/hotreload_wait.py" --watching --timeout 60 --events "$EVENTS"

# InjectionLite drops the first save it sees while it settles on the build log, so spend that on a throwaway file
# (same bytes, so git sees no change) and keep real edits safe.
python3 - "$WARMUP" <<'PY'
import sys
from pathlib import Path
path = Path(sys.argv[1])
path.write_bytes(path.read_bytes())
PY
sleep 2

echo "Hot reload ready. Edit a Swift file under $REPO_ROOT, then run: scripts/hotreload_wait.py <file>"
