#!/usr/bin/env bash
# Sends a new iPhone or iPad build over your tailnet, no TestFlight and no cable: scripts/ota.sh [publish|stop|status]
#
#   publish (the default)  Build the app signed for development, then hand it to tailflight, which zips it into an IPA, writes
#                          the install page and manifest, and serves them to your tailnet with `tailscale serve` (HTTPS, a real
#                          certificate, so Safari accepts the itms-services link). Then open the printed address on the iPhone
#                          (it needs Tailscale on) and tap Install. OTA_BUILD=0 skips the build and only serves what is already
#                          in build/ota.
#   status                 Show what is being served and the address to open.
#   stop                   Stop serving (the files stay in build/ota).
#
# Serving is tailflight's (a separate tool): install it with pipx (its README has the line), or point TAILFLIGHT at a
# checkout's bin/tailflight. Its settings (the page's title, the ports) are in tailflight.json. This script is what is
# kidsfun's: the build. Apple TV has no over-the-air install, so this is for iPhone and iPad only.
#
# Signing is what `make install-iphone` uses: your development team (Config/Local.xcconfig) and the Apple account signed in to
# Xcode. The iPhone has to be registered on that account, which a first `make install-iphone` does. The build is signed for
# development, so it installs only on registered devices. It stops serving by itself after OTA_MINUTES (default 10; 0 keeps it
# up), and each send starts the time again. The Mac has to be awake and online while the phone installs; after a restart, run
# this again with OTA_BUILD=0 to serve the last build.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
action="${1:-publish}"

if [[ $# -gt 1 || ! "$action" =~ ^(publish|stop|status)$ ]]; then
  echo "Usage: $(basename "$0") [publish|stop|status]" >&2
  exit 64
fi

TAILFLIGHT="${TAILFLIGHT:-$(command -v tailflight || true)}"
if [[ -z "$TAILFLIGHT" || ! -x "$TAILFLIGHT" ]]; then
  echo "tailflight is required but not found. Install it with pipx (its README has the line), or set TAILFLIGHT to a checkout's bin/tailflight." >&2
  exit 1
fi

# tailflight reads tailflight.json from the folder it runs in.
cd "$REPO_ROOT"

case "$action" in
  stop) "$TAILFLIGHT" stop; exit 0 ;;
  status) "$TAILFLIGHT" status; exit 0 ;;
esac

publish_args=()
[[ -z "${OTA_MINUTES:-}" ]] || publish_args+=(--minutes "$OTA_MINUTES")

if [[ "${OTA_BUILD:-1}" != "0" ]]; then
  source "$SCRIPT_DIR/load_env.sh"
  source "$SCRIPT_DIR/quiet.sh"
  load_device_env "$REPO_ROOT/.env"
  build_number="${BETA_BUILD_NUMBER:-$(date -u +%y%m%d%H%M)}"

  # The same build `make install-iphone` makes (Debug, signed with your development profile, which has your registered devices),
  # in a folder of its own that is kept, so only what changed is compiled again (seconds, not an archive).
  derived="$REPO_ROOT/build/ota-derived"
  run_quiet "Building the iPhone app (build $build_number)" xcodebuild \
    -project "$REPO_ROOT/kidsfun.xcodeproj" -scheme kidsfun -configuration Debug \
    -destination "generic/platform=iOS" -derivedDataPath "$derived" \
    -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
    CURRENT_PROJECT_VERSION="$build_number" build

  app="$derived/Build/Products/Debug-iphoneos/Sefer Kids Fun.app"
  [[ -d "$app" ]] || { echo "Built app not found: $app" >&2; exit 1; }
  publish_args+=(--app "$app" --build "$build_number")
fi

# tailflight names the build, writes the page and serves it.
"$TAILFLIGHT" publish ${publish_args[@]+"${publish_args[@]}"}
