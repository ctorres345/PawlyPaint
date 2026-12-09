# Play Console "App content" answers

Paste these into **Policy and programs > App content** for `com.cjtech.pawlypaint` (PAP-52). They match the store build as of `v0.12.2`. Check them again if a dependency, a permission or a network feature changes.

Store release merged permissions (`cd android && ./gradlew :app:processStoreReleaseMainManifest`, then `grep uses-permission build/app/intermediates/merged_manifest/storeRelease/processStoreReleaseMainManifest/AndroidManifest.xml`):

- `WRITE_EXTERNAL_STORAGE` (`maxSdkVersion` 29): saves finished pictures to the gallery on Android 10 and older.
- `ACCESS_NETWORK_STATE`: added by `androidx.media3` (music playback). It only reads the connection state.
- `com.cjtech.pawlypaint.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`: AndroidX internal, signature-level.
- No `INTERNET`.

## Privacy policy

- Answer: `https://github.com/ctorres345/PawlyPaint/blob/main/docs/privacy-policy.md`
- Why: Play requires a public, non-PDF URL for every app. The repo is public, so the file on GitHub works without GitHub Pages.

## App access

- Answer: **All functionality is available without special access.**
- Why: there's no login, account or paywall.

## Ads

- Answer: **No, my app does not contain ads.**
- Why: there's no ad SDK, and the app has no internet access.

## Content rating

Fill in the IARC questionnaire with these answers:

- Category: **Game** (puzzle / casual).
- Violence, fear, sexuality, profanity, drugs, alcohol, tobacco, gambling, simulated gambling: **No** to all.
- Users can interact or exchange content: **No**.
- Shares the user's location: **No**.
- Allows purchases of digital goods: **No**.
- Unrestricted internet or web browser: **No**.
- Expected result: **Everyone / PEGI 3 / ESRB E**.
- Why: it's a calm painting and sorting game with cats. It has no chat, no purchases and no internet.

## Target audience and content

- Target age groups: **13-15, 16-17, 18 and over**. Don't tick any group under 13.
- Could the app unintentionally appeal to children: **No**. If Play asks for more, state that the app collects no data, has no ads and has no internet access.
- Why: Cesar decided this on 2026-12-09. Picking an age under 13 brings in the Families policy and a stricter, slower review, which risks the January 31 launch. The app would meet Families rules (no data, no ads), so this can be revisited after launch.

## Data safety

- Does your app collect or share any of the required user data types: **No**.
- Then answer the follow-ups as Play shows them: no data is collected, no data is shared, and there's nothing to encrypt in transit or delete on request.
- Why: progress lives only in on-device `SharedPreferences`. Saved pictures go to the user's own gallery. The app has no internet permission and no analytics or crash SDK. Android Auto Backup goes to the user's own Google account through the system and isn't collection by the developer.

## Government apps

- Answer: **No**.
- Why: it's a personal hobby game.

## Financial features

- Answer: **My app doesn't provide any financial features**.
- Why: it has no payments, purchases or donations. The donation link (PAP-34) isn't built yet; update this answer if it ships.

## Health

- Answer: **My app does not have any health features**.
- Why: it's a game with no health or fitness data.

## News apps

- Answer: **No**.
- Why: it's a game, not news.

## COVID-19 contact tracing and status apps

- Answer: **My app is not a publicly available COVID-19 contact tracing or status app**.
- Why: it's a game.

## Advertising ID

- Answer: **No**.
- Why: no SDK reads the advertising ID, and the app targets SDK 36. Play shows this question for apps targeting 33 and up.
