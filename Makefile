PROJECT := kidsfun.xcodeproj
SCHEME  := kidsfun
export DEVICE_ID SIMULATOR_ID TV_DEVICE_ID TV_SIMULATOR_ID

.PHONY: help beta beta-ios beta-tv send-iphone send-iphone-stop hotreload hotreload-tv hotreload-wait dev dev-tv install install-iphone install-appletv install-simulator install-tv-simulator simulators devices build-ios build-tvos topshelf-cards check test test-ios test-tvos

help:
	@printf '%s\n' \
		'make beta           Archive and upload both the iOS and tvOS builds to TestFlight (one shared build number)' \
		'make beta-ios       Archive and upload the iPhone and iPad build to TestFlight' \
		'make beta-tv        Archive and upload the Apple TV build to TestFlight' \
		'make install        Install on the iPhone and the Apple TV side by side; each runs to the end even if the other fails' \
		'make send-iphone    Build the iPhone app and serve it on your tailnet: open the printed address on the iPhone and tap Install (no cable, no TestFlight)' \
		'make send-iphone-stop  Stop serving that build' \
		'make hotreload      Simulator only: build with hot reload, launch with the injected engine (iOS)' \
		'make hotreload-tv   The same in the Apple TV simulator' \
		'make hotreload-wait FILE=<path>  Block until that saved file has been reloaded (exit 0), or print its errors (exit 1)' \
		'make dev            Watch edits, rebuild, and relaunch in the configured iOS simulator' \
		'make dev-tv         Watch edits, rebuild, and relaunch in the configured Apple TV simulator' \
		'make install-iphone Build, install, and launch on every configured iPhone (DEVICE_ID, comma-separated); if one is unreachable, send the build over Tailscale' \
		'make install-appletv Build, install, and launch on every configured Apple TV (TV_DEVICE_ID, comma-separated)' \
		'make install-simulator SIMULATOR_ID=<UDID>  Build, install, and launch in the iOS Simulator' \
		'make install-tv-simulator TV_SIMULATOR_ID=<UDID>  Build, install, and launch in the Apple TV Simulator' \
		'make simulators     List available simulators and their identifiers' \
		'make devices        List available devices and their identifiers' \
		'make build-ios      Build Debug for iOS Simulator without installing' \
		'make build-tvos     Build Debug for tvOS Simulator without installing' \
		'make topshelf-cards Redraw the Top Shelf game cards (after adding or restyling a game)' \
		'make check          Check script syntax and patch whitespace' \
		'make test           Run the unit tests in the configured iOS simulator' \
		'make test-tvos      Run the unit tests in the configured Apple TV simulator'

beta:
	@export BETA_BUILD_NUMBER=$${BETA_BUILD_NUMBER:-$$(date -u +%y%m%d%H%M)}; status=0; \
		$(MAKE) beta-ios || status=1; \
		$(MAKE) beta-tv || status=1; \
		exit $$status

beta-ios:
	bash ./scripts/beta.sh ios

beta-tv:
	bash ./scripts/beta.sh tvos

install:
	@status=0; \
		$(MAKE) --no-print-directory install-iphone & iphone=$$!; \
		$(MAKE) --no-print-directory install-appletv & appletv=$$!; \
		wait $$iphone || status=1; \
		wait $$appletv || status=1; \
		exit $$status

install-iphone:
	./scripts/install_iphone.sh

install-appletv:
	./scripts/install_appletv.sh

send-iphone:
	bash ./scripts/ota.sh publish

send-iphone-stop:
	bash ./scripts/ota.sh stop

install-simulator:
	bash ./scripts/install_simulator.sh ios

install-tv-simulator:
	bash ./scripts/install_simulator.sh tvos

hotreload:
	bash ./scripts/hotreload.sh ios

hotreload-tv:
	bash ./scripts/hotreload.sh tvos

hotreload-wait:
	python3 ./scripts/hotreload_wait.py $(FILE)

dev:
	python3 ./scripts/dev_simulator.py ios

dev-tv:
	python3 ./scripts/dev_simulator.py tvos

simulators:
	xcrun simctl list devices available

devices:
	xcrun devicectl list devices

build-ios:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Debug \
		-destination 'generic/platform=iOS Simulator' -derivedDataPath build/ios-simulator \
		CODE_SIGNING_ALLOWED=NO build

build-tvos:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Debug \
		-destination 'generic/platform=tvOS Simulator' -derivedDataPath build/tvos-simulator \
		CODE_SIGNING_ALLOWED=NO build

check:
	bash -n scripts/install_simulator.sh
	bash -n scripts/install_device.sh
	bash -n scripts/install_iphone.sh
	bash -n scripts/install_appletv.sh
	bash -n scripts/load_env.sh
	bash -n scripts/hotreload.sh
	bash -n scripts/beta.sh
	bash -n scripts/ota.sh
	bash -n scripts/quiet.sh
	bash -n scripts/worktree-setup.sh
	python3 -c "import json; json.load(open('tailflight.json'))"
	python3 -c "import ast, sys; ast.parse(open(sys.argv[1]).read())" scripts/hotreload_wait.py
	python3 -c "import ast, sys; ast.parse(open(sys.argv[1]).read())" scripts/dev_simulator.py
	git diff --check

topshelf-cards:
	mkdir -p build/tools
	swiftc -parse-as-library Shared/Models/Game.swift scripts/RenderTopShelfCards.swift -o build/tools/render-topshelf-cards
	build/tools/render-topshelf-cards TopShelf

test: test-ios

test-ios:
	@set -e; [ -f .env ] && . ./.env; \
		test -n "$$SIMULATOR_ID" || { echo 'Set SIMULATOR_ID in .env (see make simulators)'; exit 1; }; \
		xcodebuild test -project $(PROJECT) -scheme $(SCHEME) -configuration Debug \
			-destination "platform=iOS Simulator,id=$$SIMULATOR_ID" -derivedDataPath build/ios-simulator CODE_SIGNING_ALLOWED=NO

test-tvos:
	@set -e; [ -f .env ] && . ./.env; \
		test -n "$$TV_SIMULATOR_ID" || { echo 'Set TV_SIMULATOR_ID in .env (see make simulators; needs the tvOS simulator runtime)'; exit 1; }; \
		xcodebuild test -project $(PROJECT) -scheme $(SCHEME) -configuration Debug \
			-destination "platform=tvOS Simulator,id=$$TV_SIMULATOR_ID" -derivedDataPath build/tvos-simulator CODE_SIGNING_ALLOWED=NO
