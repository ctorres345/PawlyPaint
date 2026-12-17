<p align="center">
  <img src="assets/art/app_icon/app_icon.png" alt="PawlyPaint app icon: Mochi the cat holding a pencil" width="160">
</p>

# PawlyPaint

A cozy jewel (diamond) painting game for iPhone and Android, built with Flutter.
Made for one very special player: it isn't on any app store.

My girlfriend was frustrated with the different jewel painting games in the Android store due to their invasive ads. I had some free time and wanted a good excuse to practice Flutter and test some Claude skills, so we spent a day building something she loves.

If you enjoy it, you can [buy me a coffee on Ko-fi](https://ko-fi.com/pandaveloper).

<a href="https://ko-fi.com/pandaveloper"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Support me on Ko-fi" height="36"></a>

<p align="center">
  <img src="docs/screens/home-light-large.png" alt="Home: today's picture, Time Attack, courses and the next unlock" width="160">
  <img src="docs/screens/paint-light-large.png" alt="Paint mode: a numbered pixel-art canvas and the color tray" width="160">
  <img src="docs/screens/sort-light-large.png" alt="Sort mode: a scrambled picture and the bead tray" width="160">
  <img src="docs/screens/time-attack-light-large.png" alt="Time Attack: a scrambled picture against the clock" width="160">
  <img src="docs/screens/unlocks-light-large.png" alt="Unlocks: rewards earned with three-star pictures" width="160">
</p>

## What's in it

- **Two ways to play every picture**
  - **Paint**: fill a numbered canvas with sparkly drills. Tap or drag over the glowing spots of the selected color; pinch to zoom, with a mini-map to move around when zoomed in. Each tray color has a ring that fills as you paint and bursts when done. Boosters earned by finishing pictures do some of the work for you: a bomb clears a patch, a magic wand finishes the selected color, a wide brush paints 3×3 at a time. Long streaks sound brighter, buzz harder and pop a combo badge; the find button jumps to the biggest patch left and the last few spots pulse so nothing hides. A finished picture can be replayed drill by drill and saved to Photos as a big PNG.
  - **Sort**: the picture starts scrambled. Tap a misplaced bead to pick it up with the misplaced beads of its color touching it, tap the tray to park them, and tap an empty spot to fill it from the tray. Mind the tray space, shake it when full, undo up to 30 moves, and hold the little preview to peek at the finished picture. Quick drops chain into combos that sound brighter as they grow, and a mini-map helps when zoomed in.
  - **Time Attack**: a random scrambled picture against the clock. Every drop earns seconds, hints and shakes cost them, and what's left on the clock turns into score. Hard and Extreme unlock by winning the level before. The **daily challenge** gives everyone the same board for the day, with its own record.
  - **Star meter**: in Paint and Sort, a line under the progress bar shows the stars still possible and how many mistakes (Sort: wrong taps, then shakes) are left before the next one goes. The lost star wobbles and the phone buzzes. Hidden in relaxed mode, tutorials and Time Attack.
- **Courses**: Cozy Classics, Animal Friends, Garden, Sweet Treats, Cat Café, Cozy Christmas, Sea World, Jungle, Retro Games, Gardening and Tarot, plus three special collections in the sideload build only (Blocky World, Virtual Stage and K-Pop Stage). Each has 5 Easy (16 px), 5 Medium (24 px), 5 Hard (32 px) and 5 Extreme (40 px) mystery pictures: 280 in all, 220 in the store build. Every picture is a bundled pixel-art PNG. Paint and Sort progress are tracked separately, picross style: a picture stays a silhouette until you finish it.
- **Home**: today's picture with its streak, a Time Attack card with your best time, the courses with their stars, and a bar showing the next unlock. Tabs along the bottom lead to the Gallery, Unlocks and Badges.
- **Daily picture** with a streak, and a **gallery** of finished pictures (save any of them to Photos, in a photo frame you've unlocked).
- **Unlocks**: three-star pictures earn 16 rewards along the way, from the Polaroid, lace and paw print photo frames (usable now) to canvases, palettes, drill shapes and a secret song (shown as coming soon). Garden, Sweet Treats and Cat Café open as your star total grows.
- **Badges**: 68 to earn (58 in the store build), most in bronze, silver and gold series, plus Pawly Master for earning every other one. Some badges give painter titles (like Sparkle Kitten or Speedy Paws) to show on the Home nameplate.
- **Guided tutorials** for both modes the first time you play them (replay from "How to play").
- **Music and sounds**: the Pixel café soundtrack (soft chiptune with warm keys): a menu song and three painting themes (Chill, Fever, Hip), random or chosen, plus sound effects that rise in pitch with your streak. In the sideload build each special course has three songs of its own that shuffle while you paint it; earning 3 stars on every picture of the course adds them to the music sheet. All composed for the app (`tool/compose_music.py`, `tool/course_music.py`, `tool/compose_sfx.py`), with volume sliders and on/off switches.
- **Settings**: relaxed mode (no timer, score or counted mistakes), vibration, canvas background (linen, wooden desk, night sky), square or round drills, and whether misplaced beads are marked in Sort.
- Stars, best scores, boosters, badges, unlocks and half-finished pictures are saved on the phone.

## Tech stack

- **Flutter 3.47.9 / Dart 3.13** (`sdk: >=3.4.0`), one codebase for iPhone and Android. No state-management or UI packages: screens are plain widgets, game state lives in `ChangeNotifier` controllers, and every canvas is a `CustomPainter`.
- **Rendering**: the board, tray, mini-map, gallery and replay are painted directly on a `Canvas`. Static layers (sheet, numbers, placed drills) are recorded once as `ui.Picture`s and replayed each frame, so even the 40×40 Extreme canvas stays smooth while shimmer, sparkles and combo effects animate on top. Drill paints are pre-built per palette color so a frame allocates nothing.
- **Packages**: `shared_preferences` (all progress in one JSON document), `audioplayers` (music loops and sound effects), `gal` (save finished pictures to Photos), `flutter_launcher_icons` (app icon). Lints from `flutter_lints`.
- **Content pipeline**: every picture is a small indexed pixel-art PNG under `assets/pictures/<course>/`, drawn locally by `tool/pixel_gen.py` and turned into a palette and cells by `tool/art_to_puzzle.py`. Music, sound effects, the launch image and the social preview are generated by Python scripts in `tool/` (standard library plus Pillow).
- **Testing**: `flutter_test` covers the rules (scoring, Sort moves and solvability, Time Attack clock, boosters, badges, saved progress), with no device needed.
- **Distribution**: Android APK on GitHub Releases, built and signed in CI from each version tag (`.github/workflows/release-apk.yml`); iPhone through a local Xcode build and `devicectl` (see below).

---

## Installing on an Android phone

The easy way, from the phone itself:

1. On the phone, open the [Releases page](https://github.com/ctorres345/PawlyPaint/releases) and tap the newest version.
2. Download `PawlyPaint-x.y.z.apk` and open it.
3. If Android asks, allow your browser (or Files app) to **install unknown apps**, then tap **Install**.
4. To update later, install the newer APK the same way. It goes on top of the old one and keeps all progress.

From the Mac, with the phone plugged in by USB (USB debugging turned on in the phone's Developer options):

```bash
cd ~/Projects/pawlypaint
flutter build apk --release --flavor sideload
adb install -r build/app/outputs/flutter-apk/app-sideload-release.apk
```

`-r` updates the installed app and keeps its progress.

## Installing on an iPhone

Apps that aren't from the App Store have to be built on a Mac with Xcode and signed with your Apple ID.

### One-time setup

1. Install **Xcode** from the Mac App Store, then in Terminal:
   ```bash
   sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -runFirstLaunch
   xcodebuild -downloadPlatform iOS
   brew install --cask flutter
   brew install cocoapods
   ```
   (If Xcode later says "iOS platform not installed" even after the download, restart the Mac.)
2. Open Xcode, go to **Settings > Accounts**, and add your Apple ID. A free account works.
3. Open `ios/Runner.xcworkspace` in Xcode, select **Runner** > **Signing & Capabilities**, and pick your **Personal Team**. (Already set in this repo for the current team.)
4. On the iPhone: **Settings > Privacy & Security > Developer Mode** on (the phone restarts). Plug it into the Mac and tap **Trust**.

### Build and install (and update)

With the iPhone unlocked and plugged in (or on the same Wi-Fi after the first time):

```bash
cd ~/Projects/pawlypaint
flutter build ios --release
xcrun devicectl list devices
xcrun devicectl device install app --device <identifier from the list> build/ios/iphoneos/Runner.app
```

`devicectl device install` updates the app in place and **keeps progress**.
Avoid `flutter install` for updates: it uninstalls the old copy first, which erases progress.

### First launch

iOS blocks apps from a personal developer account until you trust it once:
**Settings > General > VPN & Device Management**, tap your Apple ID under "Developer App", then **Trust**.

### Every 7 days (free Apple ID)

Apps signed with a free Apple ID stop opening after 7 days. Plug the phone in and run the build and install commands again. Progress is kept. (A paid Apple Developer account extends this to a year.)

---

## Development

```bash
flutter pub get
flutter run --flavor sideload   # on a connected phone or emulator (Android; iPhone has no flavor)
flutter test         # rules, scoring, sort solvability, progress, badges
flutter analyze
```

Regenerating assets (all made from scratch, no third-party art or audio):

```bash
python3 tool/compose_music.py <out-dir>   # WAV loops (menu, chill, fever, hip)
python3 tool/check_music_loops.py <out-dir>   # level, clipping and loop seam; exit 1 means don't ship
for s in menu chill fever hip; do afconvert -f m4af -d aac -b 128000 <out-dir>/$s.wav assets/music/$s.m4a; done
# The secret song, a 3-star reward (PAP-45)
python3 tool/compose_music.py <out-dir> moonlight-purr && python3 tool/check_music_loops.py <out-dir>
afconvert -f m4af -d aac -b 128000 <out-dir>/moonlight-purr.wav assets/music/moonlight-purr.m4a
# The special courses' songs (sideload only): the ids are in tool/course_music.py's SONGS
python3 tool/compose_music.py <out-dir> meadow-hop cozy-cabin berry-trail glow-bounce starlight-swing skyline-encore sneaker-club sugar-bounce summer-snap
python3 tool/check_music_loops.py <out-dir>
for s in meadow-hop cozy-cabin berry-trail glow-bounce starlight-swing skyline-encore sneaker-club sugar-bounce summer-snap; do afconvert -f m4af -d aac -b 128000 <out-dir>/$s.wav assets/sideload/music/$s.m4a; done
python3 tool/compose_sfx.py assets/sfx
python3 tool/make_launch_image.py && dart run flutter_launcher_icons
python3 tool/make_social_preview.py docs/social-preview.png   # needs Pillow; upload by hand in the repo Settings
```

### Layout

- `lib/data`: courses and the pictures: bundled indexed PNGs (`pictures.dart`, `assets/pictures/<course>/`, written by `tool/art_to_puzzle.py --build`), plus the tutorial heart, the one picture drawn in code (`tutorial.dart`).
- `lib/logic`: pure rules (scoring and streaks, Sort mode, Time Attack, boosters, patches for find-next, drag lines).
- `lib/state`: game and sort controllers, saved progress, music and sounds, settings, achievements.
- `lib/ui`: screens, the canvas painters, tray, booster bar, mini-map, replay, picture export, gallery, settings and tutorials.
- `test`: rules, scoring, sort solvability, progress, badges, unlocks, and the screen catalog that renders `docs/screens/`.
- `tool`: generators for the pictures (`pixel_gen.py`, `art_to_puzzle.py`, `contact_sheet.py`), music (`compose_music.py`, `course_music.py`, `check_music_loops.py`), sound effects (`compose_sfx.py`), the launch image (`make_launch_image.py`) and the GitHub social preview (`make_social_preview.py`), with their tests.

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for what changed in every version.

## Privacy

PawlyPaint collects no data and has no internet access. See the [privacy policy](docs/privacy-policy.md).

## License

The code is released under the [MIT License](LICENSE).
The Quicksand font is under the SIL Open Font License (`assets/fonts/OFL.txt`).
The Blocky World and Virtual Stage pictures are non-commercial fan art of Minecraft and Hatsune Miku; those characters and names belong to Mojang/Microsoft and Crypton Future Media, and the MIT License does not cover them.
