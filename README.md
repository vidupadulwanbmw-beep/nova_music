# Nova Music

A modular AMOLED dark Flutter music streaming app powered by `youtube_explode_dart`, `just_audio`, `audio_service`, and `hive_flutter`.

## Features

- **AMOLED Dark UI + Glassmorphism:** Pure-black `#000000` canvas, frosted `GlassCard` surfaces, and violet/cyan accents.
- **Discovery & Search:** Live track search and mood mixes powered by `youtube_explode_dart`.
- **Background Audio Playback:** Streaming playback, seekbar, shuffle, repeat, and media notification controls via `just_audio` & `audio_service`.
- **Local Library (Hive):** Persistent Liked Songs, Recently Played history, and custom local playlists stored with `hive_flutter`.
- **In-App Update Checker:** Checks GitHub Releases for newer versions and opens the APK download directly from **Settings**.
- **Automated Android & iOS Builds:** GitHub Actions builds both `nova-music.apk` (Android) and `nova-music-ios-unsigned.ipa` (iOS) on release tags.

## Install on Android & iOS from GitHub

Go to the **Releases** page on GitHub:

1. **Android (`nova-music.apk`):**
   - Download `nova-music.apk` directly onto your Android phone and open it to install (allow "Install unknown apps" if prompted).
2. **iOS (`nova-music-ios-unsigned.ipa`):**
   - Bundle identifier: `com.example.novaMusic`.
   - Because Apple requires code signing for physical iPhones, `nova-music-ios-unsigned.ipa` **must be signed via Sideloadly or Xcode** (or AltStore / SideStore) with your Apple ID before installing on a real iPhone.

## Local Development

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
