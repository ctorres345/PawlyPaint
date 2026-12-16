# Redesign art

Illustrations for the redesign approved in PAP-19. Cesar made them in Gemini from his Mochi reference art. The Cozy Christmas cover (`courses/christmas.png`, PAP-119) and the Sea World, Jungle, Retro Games, Gardening and Tarot covers (PAP-143) were made with Gemini through agy in the same style and picked by Cesar; the sideload fan covers live in `assets/sideload/covers/`.

- Each file is the original art with its background cut out and scaled down to at most 512 px (1024 px in `app_icon/`). Smaller art is never scaled up. Nothing is redrawn. Don't edit these files by hand; replace one with a new cutout of new art instead.
- Every PNG has a transparent background, except `app_icon/app_icon.png`, which sits on a solid light pink. Its pixels read `#FDEAF0`, a shade off the app's blush `#FCE4EC`. The adaptive icon background and the Android 12+ splash use `#FCE4EC` (the foreground is transparent there). The iOS launch screen and the Android `launch_background.xml` draw the opaque `app_icon.png`, so they use its own `#FDEAF0`: on `#FCE4EC` its square edge shows (PAP-125).
- `test/art_assets_test.dart` checks that every bundled folder is declared in `pubspec.yaml` and holds only PNGs, and that each one decodes, is at most 1024 px and has transparent corners and a mostly clear border.

| Folder | Contents | Used by |
|---|---|---|
| `brand/` | mark, wordmark and full logo, `_light` and `_dark` | Home top bar |
| `icons/` | game icons: boosters, modes, rewards, locks, stars, palette swatches | Home, dock, play screens, Unlocks |
| `mochi/` | Mochi poses and avatar | empty states, results, hints, nameplate |
| `difficulty/` | Mochi difficulty icons, Easy to Extreme | Course screen, Keep painting |
| `courses/` | course covers (`cafe.png` is Cat Café) | Home course shelf |
| `tiers/` | badge tier frames, center left empty | Badges |
| `badges/` | badge art | Badges |
| `app_icon/` | the app icon and its adaptive foreground, not bundled | launcher icon (`flutter_launcher_icons` in `pubspec.yaml`), Android and iOS launch screens (`tool/make_launch_image.py`); the Play store icon (PAP-33) should reuse it |

The original Gemini sheets are kept outside the repo.
