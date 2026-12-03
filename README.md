# Nightfall

Nightfall is a private, offline-first sleep-sound app for iPhone (iOS 17+) and Android (API 26+). It has no accounts, ads, analytics, purchases, tracking, or network client. Preferences and favorites are stored locally on each device.

## Open and run

1. Open `Nightfall.xcodeproj` on a Mac with Xcode 15 or later.
2. Select the **Nightfall** scheme and an iPhone simulator or connected iPhone.
3. Set a unique Bundle Identifier in the target's **Signing & Capabilities** settings and select your development team for a device build.
4. Build and run. The app never starts playback automatically.
5. Run the **Nightfall** scheme's unit tests, or use `xcodebuild -project Nightfall.xcodeproj -scheme Nightfall -destination 'platform=iOS Simulator,name=iPhone 16' test`.

This workspace was prepared on Linux, which does not include Xcode or `xcodebuild`; the project must be compiled and exercised on macOS before distribution.

The native Android app lives in [`android/`](android/README.md). Build and test instructions are in that directory. The shipped 1.0.0 release is cut from `release/1.0.0` and tagged `v1.0.0`; the current 1.2.0 work is in progress and iOS distribution still requires a Mac with Xcode.

## Features

Nightfall mixes up to three locally stored sounds, with per-sound and master volume, favorites, 24 curated one-tap mixes, and no autoplay. The catalog has 20 bundled CC0 field recordings plus White, Pink, and Brown noise generated on the device. The sleep timer offers 15/30/45/60/90 minutes and “Until morning”, with a five-minute fade-out. Version 1.2.0 adds Steam Train, a 55/45 blend of steam-locomotive and train-car loops. Version 1.1.0 added:

- Twelve additional CC0 recordings and 21 additional one-tap mixes.
- An About screen with sound credits, a BigSoundBank link, and the developer imprint required for store distribution.
- A three-second gentle fade-in whenever playback starts or resumes.
- A “15 more minutes” action when the timer finishes.
- A configurable “Until morning” end time (default 7:00).
- Scheduled night mode with configurable start/end hours, in addition to the manual toggle.
- User-invoked quick-launch shortcuts for the three starter presets. A normal app launch is still silent.

All of these preferences stay in local storage. The timer, night-mode, shortcut resolution, and shortcut URL settings are covered by unit tests on both platforms.

## Quick launch

On Android, long-press the Nightfall app icon and choose **Rainy Night**, **Quiet Room**, or **Campfire**. Each static home-screen shortcut activates that mix and starts playback with the gentle fade-in.

On iOS, create a Shortcut containing an **Open URLs** action with one of these URLs:

- `nightfall://play/rainy-night`
- `nightfall://play/quiet-room`
- `nightfall://play/campfire`

Every curated mix also has a slug derived from its name, so `nightfall://play/morning-brook`, `nightfall://play/forest-floor`, and the other 21 mixes work the same way. The URL form `nightfall://play?mix=campfire` is also accepted. These links are local app URLs; they make no network request and are only acted on when the user invokes the shortcut.

## About and imprint

Both apps have an **About** action that shows version information, BigSoundBank sound credits with links to the site and license page, and this imprint:

> Nils Hitze<br>
> Adolf-Hällmayr-Weg 24<br>
> 85221 Dachau, Germany<br>
> nhitze@gmail.com

The full imprint is linked to <https://silberkind.de/impressum/>. Those links open the device's browser only when tapped; Nightfall itself still makes no network calls.

A browser-only playback checker is available at `prototype/NightfallPlaybackCheck.html`. It mixes the same production WAV files used by the apps and is served from the existing local demo host at <http://192.168.0.77:8300/NightfallPlaybackCheck.html>. It is a throwaway review aid, not a shipping target or a replacement for device testing.

## Audio and licenses

`Nightfall/Resources/Sounds` contains **20 CC0 field recordings**: Rain, Ocean, Fan, Fireplace, Train, SteamTrain, Wind, Forest, Birdsong, ForestStream, Crickets, NightForest, RoofRain, Brook, Shore, GrassWind, Hearth, Watermill, Owls, and DistantStorm. Each file is a seamless mono, 44.1 kHz, 16-bit PCM WAV loop, 8–90 seconds long. They were cut, crossfaded, loudness-matched and encoded from BigSoundBank sources by `Scripts/prepare_production_audio.py`; source pages, license evidence, download URLs, hashes and edit settings are recorded in [`docs/audio-provenance.json`](docs/audio-provenance.json). The bundled loops add roughly 66 MB before compression. `SteamTrain.wav` is a deterministic blend of 55% steam locomotive and 45% train-car loop, so it stays seamless because both source loops share the same 45-second period. `Scripts/generate_placeholder_audio.py` remains only as the original synthetic-demo generator and is no longer used for app assets.

White, pink, and brown noise are synthesized locally on both platforms. They do not require bundled audio.

Before distribution, listen to every loop repeatedly on headphones and a phone speaker at low volume. Check the loop boundary, rain drops and fire crackles at several volume levels, and confirm no recording contains speech or music. The provenance manifest records this human listening check as pending until it is done on a real device.

To regenerate the loops, download the `bwf-en` WAV listed for each asset into `~/.cache/nightfall-audio/sources/<id>.wav`, then run `python3 Scripts/prepare_production_audio.py`. Replace a loop with another licensed recording by updating `SOURCES` in that script and rerunning it; keep the matching `SoundKind.bundledFilename`/`SoundKind.assetFilename` entries in both native targets in sync with the generated filenames.

Both native targets bundle every sound. Playback does not make network requests. The iOS app has no networking client or internet entitlement; the Android manifest has no `INTERNET` permission.

## Architecture

- `Models.swift`: sound catalog, mix rules, quick-launch URL/resolution, timer math, and volume calculation.
- `AudioPlayerService.swift`: AVAudioSession, looping playback, local noise generation, Lock Screen/Control Center commands, interruptions, and route changes.
- `SleepTimerService.swift`: persisted timer deadline, countdown, and five-minute fade window.
- `PersistenceService.swift`: atomic JSON preference storage in Documents.
- `NightfallViewModel.swift`: screen state, favorites, mix editing, recent mixes, and service coordination.
- `NightfallView.swift`: accessible SwiftUI screen, timer picker, library, favorites, presets, About, credits, and imprint.
- `NightfallTests`: unit tests for mix creation, volume math, timer countdown/fade, and persistence round-trip.
- `android/app/src/main`: native Compose UI, Android playback foreground service/media session, local noise generation, and preferences.
- `android/app/src/test`: JVM tests for mix limits, volume math, timer behavior, playback coordination, generated WAV format, and preference round-trip.

Future extension points are the `SoundKind` catalog, file-backed `AudioPlayerService.audioData(for:)`, `SoundMix`, and the persisted preferences model. Custom recordings, alarms, and Watch remote control are intentionally not implemented.

## Background playback and controls

Test on a real iPhone as well as the simulator:

1. Start a sound and lock the phone; audio should continue and Nightfall should appear in Lock Screen playback controls.
2. Try play/pause from Control Center and the Lock Screen.
3. Connect and disconnect wired headphones, AirPods, and a Bluetooth speaker. Disconnecting the active output pauses playback so sound does not unexpectedly switch to the phone speaker.
4. Place a test call or start another audio app. Nightfall pauses for an interruption and resumes only when iOS indicates it is appropriate and the user had not paused it.
5. Start a short timer and verify the five-minute fade with a five-minute-or-longer timer, then confirm audio stops at expiry. For faster UI checks, temporarily use a shorter timer in a development-only change.
6. Background modes in `Info.plist` include `audio`, `airplay`, and `picture-in-picture`; `.playback` plus AirPlay routing are configured by `AudioPlayerService`. Picture-in-picture is enabled as requested, though Nightfall has no video and does not present a PiP window.
7. Invoke each Android home-screen shortcut and each iOS shortcut URL. Confirm the correct starter mix starts with the fade-in, and that opening Nightfall normally from its icon remains silent.
8. On Android, test the playback notification/Lock Screen controls, audio-focus interruption, headset removal, and timer expiry using the checklist in `android/README.md`. Android requires an ongoing system media-control notification while background audio plays.

## TestFlight

An Apple Developer Program membership and a Mac with Xcode are required.

1. In App Store Connect, open **Apps → + → New App**, choose **iOS**, enter Nightfall, select the Bundle ID configured in Xcode, and set an SKU. Complete required app information and privacy details before review/distribution.
2. Confirm the project references `Nightfall/Resources/Assets.xcassets` (the app icon lives there). In Xcode, select **Any iOS Device (arm64)**, set the version/build number, choose **Product → Archive**, then use Organizer's **Distribute App → App Store Connect → Upload**.
3. In App Store Connect, open the app's **TestFlight** tab and wait for processing. Complete the export-compliance and beta-review questions if prompted.
4. To invite one tester by email, add their address under **TestFlight → Internal Testing** (they need an App Store Connect user role), or create an external tester/group and invite their email. The tester accepts Apple's email invitation and installs TestFlight from the App Store.
5. TestFlight builds expire **90 days after upload**. Upload and distribute a refreshed build periodically if the tester needs uninterrupted access.

No Apple account, sign-in, purchase, or network service is needed to use Nightfall itself; App Store Connect is only for distributing test builds.
