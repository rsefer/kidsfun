# Agents Instructions

This document serves as a guide to leveraging agents for working within this repository. See `README.md` for more information. Below are the essential instructions and guidelines:

## Overview

**General Context**
  - Always consider that the app needs to work in the following contexts: iPhone, iPad, Apple TV (tvOS)
	- Assume we should be targeting the latest operating system versions: iOS 27, iPadOS 27, tvOS 27 without backward compatibility constraints.
	- Extract reusable UI-related code into components whenever possible

**Code Standards:**
  - Comments are useful and welcome, but aim for clear and concise code over heavily-commented code. Use meaningful variable and function names to enhance readability.
	- Prefer Curly Brace Syntax vs. Alternative Syntax

**Accessibility:**
	- We aim for 2.1 AA accessibility compliance with all code and interactivity.

## Development loop
- Use the simulator as the default destination for app changes, not the real
  iPhone or `/Applications` installation.
- The local `.env` selects the development simulator through `SIMULATOR_ID`. After app
  changes and focused checks, run `make install-simulator` so the user can try
  the updated app immediately, and confirm the launched process stays running.
- If `make dev` is already watching this checkout, let its serialized rebuild
  loop handle deployment rather than starting a competing simulator build.
- Preserve simulator app data. Do not erase it or copy credentials from real
  devices. Use `make install-iphone` or `make install-appletv` only when requested.

## Away from home
- `make send-iphone` serves a development build of the iPhone and iPad app over Tailscale (tailflight, `scripts/ota.sh`, settings in
  `tailflight.json`). Like `make install-iphone` it goes to the real phone, so only run it when asked. It is for the iPhone only: tvOS
  cannot install over the air.
- `make install-iphone` falls back to it when a phone is unreachable (`IPHONE_FALLBACK=0` turns that off).
- The install scripts show one line per step and the whole log only on failure (`scripts/quiet.sh`). Use `run_quiet` for a new step.
- A new worktree gets `.env`, `.env.beta` and `Config/Local.xcconfig` linked from the main checkout by `scripts/worktree-setup.sh`.
  Add any new git-ignored local file to its `link` list.

## Hot reload (simulator only)
`make hotreload` (or `make hotreload-tv`) builds the app into its own `build/hotreload/` folder with InjectionLite's
flags, launches it in the `.env` simulator with an injected dylib (never linked into the app), and waits until the engine
is watching. It watches only the current git worktree. After that, edit a Swift file and run
`make hotreload-wait FILE=<path>` (or `scripts/hotreload_wait.py <path>`): it blocks until that save has been reloaded
(exit 0), prints `file:line: error:` lines if compilation failed (exit 1), or prints a hint on timeout (exit 2). Every
step is also one JSON line in `build/hotreload/events.jsonl`, and a small status pill shows the result at the top of the
simulator screen. Then look at the simulator to check the change.

* **Hot reloads:** view layout and styling, method and computed-property bodies, closures, and the logic inside the next
  call of a function. Each top-level screen in `RootView` rebuilds on reload (`refreshesOnHotReload()`), so local `@State`
  inside the screen you're editing starts over.
* **Needs `make hotreload` again (a rebuild):** stored properties, enum cases, function signatures, generics, asset
  catalogs and other resources, `Package.swift` or project settings, macros, new files, and anything that changes a
  type's size or layout. If a reload logs a warning about a type changing size, rebuild.
* **Final verification always uses a normal build:** before declaring work done run `make test` and
  `make install-simulator`. Hot reload checks UI quickly; it is not the proof that the app builds and passes.
* Don't use it for the first save: `make hotreload` spends the engine's dropped first save on `HotReloadWarmup.swift`.
  The injected files live in `scripts/hotreload/` (InjectionLite pinned to 3.0.4); normal Debug, beta and Release
  builds don't include them.
