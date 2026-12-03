# Sefer Kids Fun

A small SwiftUI app for iPhone, iPad and Apple TV (iOS / tvOS 27+, Swift 6) with kid-friendly modes.

## Modes

* **Photos** (default): subjects grouped under category headings, each card showing its lead Wikipedia photo and
  name. Categories so far:
  * **Animals**: Gorilla, Lion, Tiger, Hippo, Rhino, Elephant, Giraffe, Zebra, Cheetah, Panda, Polar Bear, Penguin.
  * **Dinosaurs**: T. rex, Triceratops, Stegosaurus, Velociraptor, Brachiosaurus, Ankylosaurus, Spinosaurus,
    Diplodocus, Parasaurolophus, Allosaurus.

  Tapping a card starts a full-screen slideshow of 10–20 random photos of that subject, each with its caption (and photo
  credit) at the bottom. Slides advance on their own; swipe (iPhone/iPad) or use the remote's arrows (Apple TV) to move
  manually, Play/Pause to hold a slide, Close / Menu to leave.

Subjects are alphabetical within each category. The native search field filters the cards live, matching a subject's name
or its Wikipedia article name ("tyrannosaurus" finds T. rex), or a category name ("dino" shows every dinosaur).

To add a category or subject, edit `kidsfun/Core/Models/PhotoCategory.swift`.

## Navigation and Settings

`RootView` is a `TabView` (a Liquid Glass tab bar on iPhone/iPad, a top bar on Apple TV) with **Photos** and
**Settings**. Settings is for parents, so on iPhone and iPad it stays behind Face ID, Touch ID or the device passcode
(`SettingsLock`, LocalAuthentication) and re-locks when you leave the tab or the app goes to the background. If the
device has no passcode at all, Settings opens without asking. tvOS has no LocalAuthentication, so Settings is not
locked there. Settings (`AppSettings`, stored in `UserDefaults`):

* **Slideshow**: time per photo (4–20 seconds) and whether captions show.
* **Categories**: hide a category from the Photos screen (one always stays on).
* **Storage**: size of the saved-photo cache, and a button to clear it.
* **About**: version and photo attribution.

New top-level modes live in `FunMode` (`kidsfun/Core/Models/FunMode.swift`); add a case and a tab in `RootView`.

## Where photos come from

Everything comes from the English Wikipedia and Wikimedia Commons, with no API keys.

* **Card photos**: one batched `prop=pageimages` request returns every animal's lead image. Dinosaur cards use a
  hand-picked restoration (`Subject.leadFile`, resolved with one `prop=imageinfo` request).
* **Slideshows**: for each of an animal's articles (see `Subject.articles`) the app lists the images used on the
  page, keeps JPEG photographs (dropping maps, diagrams, icons and artwork), then reads size, caption and credit from
  Commons metadata. Only photos whose file name or caption mentions the animal (`Subject.keywords`) are kept, so
  evolution drawings and look-alike animals from the same article are ignored. A random 10–20 are shown.
* **Dinosaur slideshows** draw from two Wikimedia Commons categories per genus (`Subject.commonsCategories`):
  `<Genus> life restorations` (artwork) and `<Genus> models` (photos of life-size models), mixed together. The
  categories are on topic by construction, so the keyword filter is skipped.
* **Photo styles** (`PhotoStyle`): living animals are JPEG photographs only. Dinosaurs allow restoration art and PNG,
  while skip-worthy items such as size charts, skeletal diagrams, single teeth or bones and scanned 19th-century
  plates are filtered out.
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
cp .env.example .env     # set SIMULATOR_ID (make simulators); DEVICE_ID / TV_* are optional,
                         # and DEVICE_ID / TV_DEVICE_ID accept several comma-separated identifiers
make help
make dev                 # rebuild and relaunch in the iOS simulator on every edit
make dev-tv              # same for the Apple TV simulator (needs the tvOS simulator runtime)
make test                # unit tests (Swift Testing) in the iOS simulator
make install-iphone      # build and install on every DEVICE_ID
make install-appletv     # build and install on every TV_DEVICE_ID (new devices are registered automatically)
```

The iOS icon is `kidsfun/Icon.icon`; the tvOS icon (layered parallax stacks and Top Shelf images) is
`kidsfun/Assets.xcassets/Icon.brandassets`, generated from the same paw glyph by `swift scripts/generate_tvos_icon.swift`.

Layout: `kidsfun/Core` (models, Wikipedia client, observable services, image pipeline), `kidsfun/UI` (SwiftUI views),
`kidsfunTests` (Swift Testing), `Config` (xcconfig), `scripts` (simulator/device install and the dev watcher).

Dependencies (Swift Package Manager): Kingfisher.
