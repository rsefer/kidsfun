# Sefer Kids Fun

A small SwiftUI app for iPhone, iPad and Apple TV (iOS / tvOS 27+, Swift 6) with kid-friendly modes.

## Modes

* **Photos** (default): a grid of animals (Gorilla, Lion, Tiger, Hippo, Rhino, Elephant, Giraffe, Zebra,
  Cheetah, Panda, Polar Bear, Penguin), each showing its lead Wikipedia photo and name. Tapping one starts a
  full-screen slideshow of 10–20 random photos of that animal, each with its caption (and photo credit) at the
  bottom. Slides advance on their own; swipe (iPhone/iPad) or use the remote's arrows (Apple TV) to move manually,
  Play/Pause to hold a slide, Close / Menu to leave.

Modes live in `FunMode` (`kidsfun/Core/Models/FunMode.swift`); add a case and a branch in `RootView` for each new one.

## Where photos come from

Everything comes from the English Wikipedia and Wikimedia Commons, with no API keys.

* **Card photos**: one batched `prop=pageimages` request returns every animal's lead image.
* **Slideshows**: for each of an animal's articles (see `Animal.articles`) the app lists the images used on the
  page, keeps JPEG photographs (dropping maps, diagrams, icons and artwork), then reads size, caption and credit from
  Commons metadata. Only photos whose file name or caption mentions the animal (`Animal.keywords`) are kept, so
  evolution drawings and look-alike animals from the same article are ignored. A random 10–20 are shown.
* **Captions** are the Commons description (HTML stripped, English preferred, truncated), falling back to the file name.

## Caching

* **Photos**: [Kingfisher](https://github.com/onevcat/Kingfisher) caches downloads in memory and on disk (500 MB,
  30 days), prefetches the next few slides, and retries failed downloads. See `Core/Imaging/ImagePipeline.swift`.
* **Wikipedia API responses**: cached by `URLCache` (64 MB on disk) using Wikipedia's `maxage` hint (one day). Request
  URLs are built in a stable order so repeat requests hit the cache, and when offline the app falls back to
  whatever the cache still holds. A replayed slideshow works without a network.

Wikimedia asks automated clients to identify themselves; the user agent is set in `WikimediaNetworking.userAgent`.
Photos are shown with their Commons credit and license.

## Development

Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` (git-ignored) and set your Apple Team ID and a bundle
identifier unique to your team.

```sh
cp .env.example .env     # set SIMULATOR_ID (make simulators); DEVICE_ID / TV_* are optional
make help
make dev                 # rebuild and relaunch in the iOS simulator on every edit
make dev-tv              # same for the Apple TV simulator (needs the tvOS simulator runtime)
make test                # unit tests (Swift Testing) in the iOS simulator
make install-iphone      # build and install on DEVICE_ID
make install-appletv     # build and install on TV_DEVICE_ID
```

The iOS icon is `kidsfun/Icon.icon`; the tvOS icon (layered parallax stacks and Top Shelf images) is
`kidsfun/Assets.xcassets/Icon.brandassets`, generated from the same paw glyph by `swift scripts/generate_tvos_icon.swift`.

Layout: `kidsfun/Core` (models, Wikipedia client, observable services, image pipeline), `kidsfun/UI` (SwiftUI views),
`kidsfunTests` (Swift Testing), `Config` (xcconfig), `scripts` (simulator/device install and the dev watcher).

Dependencies (Swift Package Manager): Kingfisher.
