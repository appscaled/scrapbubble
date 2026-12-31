# Scrap Bubble

A real-time word game for phones. Bubbles of letters rise up the screen.
Catch one, make a word in 10 seconds, and keep the next bubble to yourself to
build a combo.

This is the first playable prototype of the core loop, built with Flutter and
the Flame game engine. It runs on Windows, Android, iPhone and in a web
browser. It has one Classic round of 90 seconds against a computer
rival called Bolt, and saves your scores online as a guest.

## What the prototype does

- Up to 4 bubbles rise from the bottom of the screen to the top, swaying
  gently, like bubbles going to the surface: 2 at the start, rising to 4 near
  the end. A free bubble takes 10 seconds to cross the screen and disappear.
  Bubbles never overlap: a new one waits for room at the bottom, and they
  push each other aside. Each bubble keeps the same letters, in the same
  order, while it rises. A caught bubble stops where it is.
- Tap a bubble to catch it. Its rim becomes a 10-second ring,
  which turns red for the last 3 seconds.
- Make a word from the bubble's letters plus tiles from your hand (7 tiles).
  The word must use at least 2 letters from the bubble. Tap tiles to spell,
  tap a picked tile to take it back, use the backspace button to remove
  the last tile, or Clear to start again, then Submit.
- Words are checked against the ENABLE word list (168,551 words).
- When you or Bolt find a word, the bubble pops into droplets and the word
  shows where it was, with its score, before fading away.
- Score = tile total (letters are worth 1, 2, 3 or 5), times 1.5 rounded up if
  the word took under 2 seconds, times your combo.
- After you score, the next bubble is yours alone for 1.5 seconds. Catch it and
  score again to raise your combo, up to x5. Letting that window pass, or
  catching a bubble without priority, starts the combo again at x1.
- No word in 10 seconds and the bubble floats free again for anyone to catch.
- Bolt, the computer rival, catches bubbles, makes words and gets priority the
  same way. Pick Easy, Medium or Hard on the home screen.
- Results screen with both scores, your best combo and fast words, and every
  word you and Bolt scored, each with how its score was made.
- The background is a sea scene that follows the round clock: bright day
  with the sun and a boat on the surface, people diving off it, then golden
  light, sunset and night with a moon and stars as time runs out.
- Pause button during play.

Not in the prototype yet: other modes (5X Killer, Sprint, Long Words), day
mode, sounds, final art and fonts, the start page, leagues and reminders.

## Setting up on Windows with Cursor

You need the Flutter SDK, version 3.50 or newer. The Flutter extension in
Cursor only helps you use Flutter; it doesn't always install the SDK itself.

1. **Git.** If `git --version` in a terminal says it's not found, install Git
   for Windows from https://git-scm.com/download/win and restart Cursor.
2. **Flutter SDK.** In Cursor press `Ctrl+Shift+P`, type
   `Flutter: New Project` and press Enter. If Flutter isn't installed, the
   extension offers **Download SDK**. Pick a folder with no spaces, such as
   `C:\src`, and let it finish. You can close the new-project prompt after that.
   If you'd rather install it by hand, follow
   https://docs.flutter.dev/get-started/install/windows and add
   `C:\src\flutter\bin` to your PATH.
3. **Check.** Open a new terminal in Cursor (`` Ctrl+` ``) and run:

   ```
   flutter --version
   flutter doctor
   ```

   `flutter --version` should show 3.50 or newer. If it's older, run
   `flutter upgrade`. `flutter doctor` lists what is missing for each kind of
   device; the steps below cover what this game needs.
4. **Get the code.** Press `Ctrl+Shift+P`, type `Git: Clone`, paste
   `https://github.com/appscaled/scrapbubble.git` and pick a folder. Open the
   folder when Cursor asks. Then, in the terminal:

   ```
   flutter pub get
   ```

### Quickest try: in Chrome

This needs only the Flutter SDK and Google Chrome.

```
flutter run -d chrome
```

Make the browser window narrow and tall to get the phone shape.

### Run as a Windows app

1. Install **Visual Studio 2022 Community** (not VS Code) from
   https://visualstudio.microsoft.com/downloads/ and, in its installer, tick
   the **Desktop development with C++** workload. It is a large download.
2. In Cursor, click the device name in the bottom-right status bar and pick
   **Windows (windows)**. Press `F5` to start. Or in the terminal:

   ```
   flutter run -d windows
   ```

The game opens in a phone-shaped window. Use the mouse to tap.

### Run on an Android phone

1. Install **Android Studio** from https://developer.android.com/studio and
   open it once so it downloads the Android SDK. Then accept the licences:

   ```
   flutter doctor --android-licenses
   ```

2. On the phone, open **Settings > About phone** and tap **Build number** 7
   times to turn on Developer options. Then open **Settings > System >
   Developer options** (the place varies by brand) and turn on
   **USB debugging**.
3. Connect the phone with a USB cable and tap **Allow** when it asks about USB
   debugging.
4. In Cursor, pick the phone in the device list in the bottom-right status bar
   and press `F5`. Or in the terminal:

   ```
   flutter devices
   flutter run -d <your phone's id>
   ```

The first Android build takes several minutes. Later runs are quicker, and
while the game runs you can press `r` in the terminal to reload after a change.

To install it without the cable later, build an APK and copy it to the phone:

```
flutter build apk --release
```

The file is `build\app\outputs\flutter-apk\app-release.apk`. Android will ask
you to allow installs from the app you open it with.

## Online scores (Firebase)

On Android, iPhone and the web, the game signs each player in as a guest and
saves every finished round to Firestore, in the Firebase project
`scrap-bubble`. It plays normally without a connection. The Windows version
stays offline, because Firebase for Windows is only meant for development.

- A round is stored at `players/{player ID}/rounds/{round ID}`.
- `firestore.rules` lets players read and add only their own rounds. It
  checks that a score looks valid, but can't prove it was really played.
- The keys in `lib/firebase_options.dart` identify the project and are meant
  to ship inside the app. The rules are what protect the data.

### Publishing the web version

Every push to `main` builds the web version on GitHub and publishes it to
Firebase Hosting (workflow `.github/workflows/publish-web.yml`). Nothing needs
installing on your computer. You can see each run in the repo's **Actions**
tab, and start one by hand there with **Run workflow**.

It needs one secret, set up once:

1. Open the Google Cloud console for the `scrap-bubble` project at
   https://console.cloud.google.com/iam-admin/serviceaccounts?project=scrap-bubble
   and click **Create service account**. Name it `github-publish`, give it the
   roles **Firebase Hosting Admin** and **API Keys Viewer**, and click
   **Done**.
2. Open that service account, go to **Keys > Add key > Create new key**,
   pick **JSON** and download the file.
3. In GitHub, open the repo's **Settings > Secrets and variables > Actions**,
   click **New repository secret**, name it
   `FIREBASE_SERVICE_ACCOUNT_SCRAP_BUBBLE`, paste the whole contents of the
   JSON file and save. Then delete the downloaded file.

Until the secret is there, each run still tests and builds the game and skips
the publishing step.

The database rules are not published by the workflow. Publish them by hand
when `firestore.rules` changes:

```
npm install -g firebase-tools
firebase login
firebase deploy --only firestore:rules
```

## Tests

```
flutter test
```

The tests check the scoring examples from the plan (TRAIN fast at x3 = 24,
MOLDS at x5 = 35), the 2-letter rule, the 10-second release, priority and
combo, the 4-bubble limit, that every bubble can make a word, and that full
rounds with Bolt run to the end.

## Where things are

| File | What it holds |
| --- | --- |
| `lib/game/rules.dart` | Every tunable number: round length, 10 s hold, red warning at 3 s, 2 s speed bonus and x1.5, priority window, combo cap, bubble counts, 10 s rise and the gap between bubbles |
| `lib/game/letters.dart` | Tile points (1/2/3/5) and how often each letter is drawn |
| `lib/game/round_engine.dart` | The round's rules: bubbles, catching, word checks, scoring, priority, combo, release |
| `lib/game/rival_brain.dart` | How Bolt plays at each level |
| `lib/game/dictionary.dart` | Word list loading, checking and the word finder Bolt uses |
| `lib/game/scrap_bubble_game.dart` | Flame drawing of the bubbles, rings, labels and score pops |
| `lib/online/` | Guest sign-in and saving finished rounds |
| `firestore.rules` | Who can read and write what in the database |
| `lib/ui/` | Home screen, top bar, word composer, hand and results |
| `assets/words/` | The ENABLE word list and its licence note |

## Notes and choices made for the prototype

- Hands are drawn from an endless bag weighted by English letter frequency,
  and each hand always has at least 2 vowels. The plan's shared bag with
  fixed counts can replace this later.
- Every bubble is made from a real 3 to 5 letter word, sometimes with one
  extra letter, so each one can be solved.
- Bolt sticks to words of up to 4, 5 or 6 letters (Easy, Medium, Hard) so he
  plays like a person rather than a dictionary. His timings are in
  `rival_brain.dart`.
- A priority bubble comes in already on screen at the bottom, so its owner has
  time to reach it in 1.5 seconds.
- Bubble and panel colours follow the night mode of the bubble design. Fonts are the system
  default for now.

## Word list licence

The ENABLE word list is in the public domain. See
`assets/words/README.md`.
