# Nova Music

A modular AMOLED dark Flutter music streaming app powered by `youtube_explode_dart`, `just_audio`, `audio_service`, and `hive_flutter`.

## Features

- **AMOLED Dark UI + Glassmorphism:** Pure-black `#000000` canvas, frosted `GlassCard` surfaces, and violet/cyan accents.
- **Discovery & Search:** Live track search and mood mixes powered by `youtube_explode_dart`.
- **Background Audio Playback:** Streaming playback, seekbar, shuffle, repeat, and media notification controls via `just_audio` & `audio_service`.
- **Local Library (Hive):** Persistent Liked Songs, Recently Played history, and custom local playlists stored with `hive_flutter`.
- **GitHub Actions APK Builds:** Automatically compiles a downloadable Android `.apk` on push to `main` and publishes a GitHub Release on `v*` tags.

## Download APK from GitHub

1. Open the repository on GitHub and go to **Releases** (or **Actions -> Build Nova Music APK -> Artifacts**).
2. Download `nova-music.apk` onto your Android phone and install it.

To trigger a versioned GitHub Release automatically:

```bash
git tag v0.1.0
git push origin v0.1.0
```

## Local Development

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
