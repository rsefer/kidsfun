# Sefer Kids Fun

A small SwiftUI app for iPhone, iPad and Apple TV (iOS / tvOS 27+, Swift 6) with kid-friendly modes.

## Modes

* **Photos** (default): subjects grouped under category headings, each card showing its lead Wikipedia photo and
  name. Categories so far:
  * **Animals**: Gorilla, Lion, Tiger, Hippo, Rhino, Elephant, Giraffe, Zebra, Cheetah, Panda, Polar Bear, Penguin, Iguana,
    Kangaroo, Quokka, X-ray Tetra.
  * **Ocean Animals**: Clownfish, Dolphin, Jellyfish, Manta Ray, Octopus, Orca, Sea Otter, Sea Turtle, Seahorse, Shark,
    Starfish, Whale.
  * **Farm Animals**: Chicken, Cow, Donkey, Duck, Goat, Horse, Llama, Pig, Sheep, Turkey, Yak.
  * **Dinosaurs**: T. rex, Triceratops, Stegosaurus, Velociraptor, Brachiosaurus, Ankylosaurus, Spinosaurus,
    Diplodocus, Parasaurolophus, Allosaurus.
  * **Space**: the Sun, Moon, Earth, the other planets, Pluto, the Space Station, the Space Shuttle and Astronauts.
  * **Vehicles**: Airplane, Ambulance, Bulldozer, Dump Truck, Excavator, Fire Truck, Garbage Truck, Helicopter,
    Police Car, School Bus, Tractor, Train.

  Each category heading has a **Play All** button that starts a mixed slideshow of every photo of every subject in the category,
  shuffled together (with each pictured subject's fun facts on its own photos). While searching, Play All
  plays just the cards still showing.
  Tapping a card starts a full-screen slideshow of 10–20 random photos of that subject, each with its caption (and photo
  credit) at the bottom. Slides advance on their own; swipe (iPhone/iPad) or use the remote's arrows (Apple TV) to move
  manually, Play/Pause to hold a slide, Close / Menu to leave.

Subjects are alphabetical within each category. The native search field filters the cards live, matching a subject's name
or its Wikipedia article name ("tyrannosaurus" finds T. rex), or a category name ("dino" shows every dinosaur).

To add a category or subject, edit `kidsfun/Core/Models/PhotoCategory.swift`.

## Games

The **Games** tab holds very simple, low-stimulation games for toddlers: big targets, single taps (no dragging or
swiping), no timers, scores or fail sounds. Voices are synthesized on device (`Speaker`, AVSpeechSynthesizer) for now.
Every game runs inside `GameContainer`, whose Close button (and the Menu button on Apple TV) asks a grown-up sum
(`ParentGateView`) unless the parent gate is turned off in Settings. On Apple TV the games are driven with the remote's focus: the Close button and the game each sit in their own focus
section (otherwise Down from the corner never reaches the game), and the games that hide or disable a button after a
tap (Peekaboo, Find the…, Puzzles) hand focus to the next button themselves (`moveFocus`). To add a game, add a case to `Game`
(`Shared/Models/Game.swift`) and fill in its title, symbol, tint and category (the headings on the Games tab,
`GameCategory`), then its view in `Game+View.swift`.

* **Say the Name**: a big photo that says its name when it appears and whenever it's tapped; the arrow shows another
  one. Every picture is shown once before any repeats. No fun facts.
* **Peekaboo**: a soft cover hides a picture; one tap lifts it ("Peekaboo!" and the name), then the arrow hides the next.
* **Find the…**: "Find the Lion" with two (iPhone) or three (iPad, Apple TV) pictures. A wrong tap wiggles and names
  what was tapped; the right one gets a soft green outline and the arrow. No score.
* **ABCs**: A to Z, each letter with a picture from any category that starts with it ("A is for Airplane"). Letters
  nothing starts with are skipped (none at the moment). Tap the picture to hear it again; the arrow moves on.
* **Colors**: one big swatch at a time (red, orange, yellow, green, blue, purple, pink, brown, black, white) that
  says its name when it appears and when tapped.
* **Shapes**: "Find the circle" with two (iPhone) or three (iPad, Apple TV) big shapes from circle, square, triangle,
  rectangle, star, heart, oval and diamond, each in its own soft color. Same gentle rules as Find the…: a wrong tap
  wiggles and names the shape, the right one gets the soft green outline and the arrow.
* **Body Parts**: "Touch your nose" on a friendly cartoon child (hair, head, ears, eyes, nose, mouth, tummy, arms,
  hands, legs, knees, feet). A wrong tap wiggles that part and says what it is ("That's your hair"); the right one
  gets the soft green outline and the arrow. Taps are forgiving: small parts (nose, eyes, mouth, ears, hands, knees, feet) respond within a thumb-sized area, and knees and feet count as legs, hands as arms, and any face part as the head. The figure lives in `Core/Models/BodyFigure.swift` as a list of regions.
* **Counting**: one to ten stars, hearts, leaves, fish, moons or drops. Each tap counts one aloud and shows its number;
  when all are counted it says the total ("nine fish").
* **Puzzles**: a photo cut into four jigsaw pieces (no gaps, with knobs and sockets where they meet) with one missing,
  and two pieces to pick from (the wrong one is from another picture). One tap fills the gap and says the name; a wrong tap just wiggles. Nothing to drag.
* **Tracing**: a big letter (A–Z and a–z) or number (0–9) to trace with a finger. Each glyph is a hand-drawn set of strokes
  (`TraceGlyph`); the path fills in as it's followed, numbered green dots mark where each stroke starts, and wandering
  off or lifting just pauses it. "Show me" draws the strokes in order. VoiceOver gets a "Finish tracing" action. Apple TV
  has no touch, so there it plays the demo automatically.

## Artwork

The **Art** tab is a sticker book. It opens on a gallery of the pictures the child has made, with a big **New Artwork**
tile first. A new picture starts by choosing a background (blank paper, Sky, Meadow, Ocean, Space or Sunset, all painted
from shapes in `ArtworkBackgroundView`), then opens the editor. The tray holds the stickers in categories (Animals, Ocean,
Dinosaurs, Space, Vehicles, Nature, Food, Fun; `StickerCatalog`, each sticker an emoji so no artwork ships), and tapping
one sticks it on (silently) as many times as the child likes, up to 250 per picture. Touch screens drag a
sticker to move it and pinch or twist it, and the only button is a trash can that removes the selected sticker
(long-press it for Start Over). VoiceOver gets matching actions, and Apple TV adds arrow buttons and a "Next Sticker"
button to walk the selection (the remote can't touch a sticker). The picture takes as much of the screen as it can, with
the tray beside or below it, whichever leaves the picture bigger (`ArtworkEditorLayout`). Positions are fractions of the picture, so a picture looks the same on
every screen. Pictures are saved after every change as JSON in `UserDefaults` (`ArtworkStore`), the one place tvOS lets
an app keep data; long-press a picture in the gallery to delete it.

## Navigation and Settings

`RootView` is a `TabView` (a Liquid Glass tab bar on iPhone/iPad, a top bar on Apple TV) with **Home**, **Photos**,
**Games** and **Settings**. Home (`HomeView`) is where the app opens: one big card for each section (`FunMode`, so
Settings isn't one) that jumps to that tab: Photos shows a grid with one photo from each category, Games a grid of the game
icons. On a phone held upright each card is full width; elsewhere they sit side by side. Settings is for parents, so on iPhone and iPad it stays behind Face ID, Touch ID or the device passcode
(`SettingsLock`, LocalAuthentication) and re-locks when you leave the tab or the app goes to the background. If the
device has no passcode at all, Settings opens without asking. tvOS has no LocalAuthentication, so Settings is not
locked there. Settings (`AppSettings`, stored in `UserDefaults`):

* **Slideshow**: time per photo (4–20 seconds) and whether captions show.
* **Games**: whether leaving a game asks a grown-up sum (on by default), and whether games speak aloud.
* **Categories**: hide a category from the Photos screen (one always stays on).
* **Storage**: size of the saved-photo cache, and a button to clear it.
* **About**: version and photo attribution.

## Top Shelf (Apple TV)

The `TopShelf` target (`TopShelf/ContentProvider.swift`, embedded in the tvOS app only) fills the Apple TV home screen
when the app sits on the top row, as three rows of cards: **Recently Viewed** (the last slideshows and games opened,
newest first, hidden until something has been), **Games** (one card per game) and **Photos** (one card per category,
showing a lead photo of its first subject). Selecting a card opens the app on that game or slideshow through a
`seferkidsfun://game/<id>`, `…://category/<title>` or `…://subject/<name>` link (`DeepLink`, handled in `RootView`).
The extension shares its subjects, games and Wikipedia client with the app through the `Shared/` folder, which both
targets build, so a new category appears in the Top Shelf automatically.

Game cards are pictures bundled in the extension (`TopShelf/card-<game id>.png`), drawn from each game's icon and tint
by `scripts/RenderTopShelfCards.swift`: run `make topshelf-cards` after adding or restyling a game. Recently Viewed is
written by `RootView` into an App Group (`group.<app id>`, entitlements in `Config/*.entitlements`, tvOS only) that
the extension reads (`RecentsStore`); the first device install registers the group with your developer account. The
static images in `Icon.brandassets` remain as the fallback while the extension has nothing to show. The system loads the Top Shelf only while the app is focused
on the top row of the home screen (in the tvOS simulator too), fetching about a second after focus and then every
few minutes. The first install registers the extra bundle id (`<app id>.TopShelf`) with your developer account.

The target must keep the `com.apple.product-type.app-extension` product type: with `tv-app-extension` the extension
process exits at launch (status 3) and the home screen silently falls back to the static images.

New top-level sections live in `FunMode` (`kidsfun/Core/Models/FunMode.swift`); add a case (it gets a Home card automatically) and a tab in `RootView`.

## Hot reload

`make hotreload` (Apple TV: `make hotreload-tv`) gives simulator-only Swift hot reload, so a saved UI edit shows in about a
second. It builds into `build/hotreload/` with `-Xlinker -interposable`, `EMIT_FRONTEND_COMMAND_LINES=YES`, the compilation
cache off and a result bundle (`-resultBundlePath`) for the build log, then launches the app with an
[InjectionLite](https://github.com/johnno1962/InjectionLite) dylib inserted through `SIMCTL_CHILD_DYLD_INSERT_LIBRARIES`.
The dylib (`scripts/hotreload/`, InjectionLite 3.0.4 plus a small shim) is never linked into the app and normal Debug, beta
and Release builds are unchanged. The shim writes one JSON line per compile or load to `build/hotreload/events.jsonl`,
refreshes the screen and shows a status pill; `make hotreload-wait FILE=<path>` waits for a save to reload. Watching is
limited to the current git worktree. See "Hot reload" in `AGENTS.md` for what reloads and what needs a rebuild.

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
* **Game pictures**: games show each subject's lead photo, except where a curated `Subject.gameFile` is better. The
  dinosaur cards are restoration art on flat backgrounds, so games use a Commons photo of a life-size model instead.
  Subjects whose lead photo is mostly one flat color (the Sun, Moon and planets against black space,
  `Subject.plainBackdrop`) are left out of Puzzles, whose pieces would all look alike.
* **Photo styles** (`PhotoStyle`): living animals are JPEG photographs only. Dinosaurs allow restoration art and PNG,
  while skip-worthy items such as size charts, skeletal diagrams, single teeth or bones and scanned 19th-century
  plates are filtered out.
* **Fun facts**: a subject with `funFacts` (all the built-in ones) shows its facts as the main caption of randomly chosen
  slides, under a "Fun fact" label in place of the photo's caption; the photo credit stays beneath it. Each fact appears
  at most once per slideshow, so a short slideshow shows only as many facts as it has slides to put them on.
* **Captions** are the Commons description (HTML stripped, English preferred, truncated), falling back to the file name.

## Caching

* **Photos**: [Kingfisher](https://github.com/onevcat/Kingfisher) caches downloads in memory and on disk (the larger of 500 MB and 1% of the device's storage,
  30 days), prefetches the next few slides, and retries failed downloads. See `Core/Imaging/ImagePipeline.swift`.
* **Wikipedia API responses**: cached by `URLCache` (64 MB on disk) using Wikipedia's `maxage` hint (one day). Request
  URLs are built in a stable order so repeat requests hit the cache, and when offline the app falls back to
  whatever the cache still holds. A replayed slideshow works without a network.

Wikimedia asks automated clients to identify themselves; the user agent is set in `WikimediaNetworking.userAgent`
(`Shared/Wikipedia/HTTPTransport.swift`). If you fork this, change it to name your own app and add a way to contact you,
as [Wikimedia's user-agent policy](https://foundation.wikimedia.org/wiki/Policy:Wikimedia_Foundation_User-Agent_Policy)
asks.
Photos are shown with their photographer's credit (the license is not shown).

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
make install             # both of the above side by side; each finishes even if the other fails
make send-iphone         # away from home: serve the iPhone build on your tailnet (see below)
```

`make install-iphone` and `make install-appletv` print one line per step and show the output only when a step fails
(`scripts/quiet.sh`). In a git worktree, `scripts/worktree-setup.sh` (T3 runs it on worktree create) links the git-ignored
`.env`, `.env.beta` and `Config/Local.xcconfig` from the main checkout; the install scripts run it themselves when `.env` is missing.

### Away from home (iPhone and iPad)

`make send-iphone` builds the app signed for development (the same Debug build as `make install-iphone`, in `build/ota-derived`,
which is kept so only what changed is compiled again) and hands it to [tailflight](https://github.com/SeferDesign/tailflight),
which zips it, writes an install page and serves it with `tailscale serve` (HTTPS, tailnet only, never public). On the iPhone,
with Tailscale on, open the address it prints and tap **Install**: no cable, no TestFlight. It stops serving by itself after
`OTA_MINUTES` (10; 0 keeps it up), and `make send-iphone-stop` ends it sooner. `OTA_BUILD=0 make send-iphone` serves the last
build again.

Needs [tailflight](https://github.com/SeferDesign/tailflight) (`pipx install git+https://github.com/SeferDesign/tailflight`, or
set `TAILFLIGHT` to a checkout's `bin/tailflight`), Tailscale on the Mac with HTTPS Certificates turned on (admin console, DNS),
the phone registered on your developer account (a first `make install-iphone` does that), and the Mac awake and online. Its title
and ports are in `tailflight.json`. When `make install-iphone` cannot reach a phone or the install fails (not when the build
fails) it sends the build this way instead; `IPHONE_FALLBACK=0` turns that off. Apple TV has no over-the-air install, so it needs
the cable or TestFlight. A development profile lasts a year, after which the app stops opening until you send a new build.

### TestFlight

`make beta-ios` (iPhone and iPad), `make beta-tv` (Apple TV) and `make beta` (both, sharing one build number) archive a
Release build, sign it and upload it to App Store Connect, where it shows up in TestFlight after processing
(`scripts/beta.sh`). The build number is a UTC timestamp (`yymmddHHMM`), so every upload beats the last; the version
number stays `MARKETING_VERSION`. `BETA_UPLOAD=0 make beta-ios` exports the signed build into `build/beta/` without uploading it.

One-time setup:

1. Create the app in App Store Connect (My Apps › +) using the bundle identifier in `Config/Local.xcconfig`, then add
   the tvOS platform to it. The Top Shelf extension uses `<bundle id>.TopShelf`; automatic signing registers both identifiers.
2. Create an API key (Users and Access › Integrations › Keys, with the App Manager role) and keep its `.p8` in
   `~/.appstoreconnect/private_keys/AuthKey_<key id>.p8`.
3. `cp .env.beta.example .env.beta` (git-ignored) and set `ASC_KEY_ID` and `ASC_ISSUER_ID`.

Optionally, `simslim` can make the development simulators smaller and faster by turning off background
services the app doesn't use. Keep the Siri & Intelligence category, which includes the speech the games rely on:

```sh
simslim on "$SIMULATOR_ID" --except siri
simslim on "$TV_SIMULATOR_ID" --except siri
```

The iOS icon is `kidsfun/Icon.icon`; the tvOS icon (layered parallax stacks and Top Shelf images) is
`kidsfun/Assets.xcassets/Icon.brandassets`, generated from the same cartoon faces (`Icon.icon/Assets/Boys.svg`) by `swift scripts/generate_tvos_icon.swift`.

Layout: `kidsfun/Core` (models, Wikipedia client, observable services, image pipeline), `kidsfun/UI` (SwiftUI views),
`kidsfunTests` (Swift Testing), `Config` (xcconfig), `scripts` (simulator/device install and the dev watcher).

Dependencies (Swift Package Manager): Kingfisher.

## License

MIT, see `LICENSE`. Photos are not part of this repository: they are fetched from Wikipedia and Wikimedia Commons at
run time and remain under their own licenses.
