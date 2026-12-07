# kito_player

[![pub package](https://img.shields.io/pub/v/kito_player.svg)](https://pub.dev/packages/kito_player)
[![CI](https://github.com/ValereCode/kito_player/actions/workflows/ci.yml/badge.svg)](https://github.com/ValereCode/kito_player/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/ValereCode/kito_player/blob/main/LICENSE)

A beautiful, YouTube-style video player for Flutter with gestures, chapters, thumbnails and full theming.

```dart
KitoPlayer(source: VideoSource.network('https://example.com/video.m3u8'))
```

One line gives you a complete player: animated controls that hide by themselves, double-tap to seek, long press for 2×, a progress bar with chapters and thumbnail previews, settings menus, full screen with rotation, subtitles, and texts in English or French.

<p align="center">
  <img src="https://raw.githubusercontent.com/ValereCode/kito_player/main/doc/images/double_tap.gif" width="250" alt="Double-tap on the right side: the seek adds up, +10 s then +20 s">
  <img src="https://raw.githubusercontent.com/ValereCode/kito_player/main/doc/images/long_press.gif" width="250" alt="Long press: playback at 2x while the finger stays down">
  <img src="https://raw.githubusercontent.com/ValereCode/kito_player/main/doc/images/seek_preview.gif" width="250" alt="Drag on the video to seek, with a thumbnail, the target time and the offset">
</p>

<p align="center"><sub>Recorded on a Pixel 6 with the example app. Video: <i>Big Buck Bunny</i>, © Blender Foundation, CC BY 3.0.</sub></p>

## Features

| Area | What you get |
| --- | --- |
| Sources | Network MP4 and HLS with HTTP headers, local files, assets, Android content URIs |
| Controls | Black gradients instead of a flat veil, play/pause morph, auto-hide after 3 s of playback, thin progress line while hidden, optional ±10 s buttons |
| Gestures | Double-tap ±10 s that adds up (20 s, 30 s…) with a ripple and chevrons · long press for 2× with a haptic tick · drag to seek with the target time, the offset and a thumbnail · in full screen, vertical swipes for brightness (left) and volume (right) · swipe up for full screen, down to leave it · pinch in full screen to fill the screen |
| Progress bar | Buffered range, a track that thickens under the finger, chapters as segments, a 16:9 thumbnail bubble with time and chapter |
| Menus | YouTube-style settings sheet: quality « Auto (720p) », speed with presets and a fine slider from 0.25× to 2× in steps of 0.05, subtitles; a chapters list |
| Full screen | Landscape or portrait from the video's ratio, immersive mode, system bars and orientation restored on exit |
| Vertical videos | Shorts-style actions — repost, share, download… — stacked on the right, and a caption at the bottom left, in portrait full screen or any player taller than wide; they stay while the controls fade |
| Subtitles | SRT and WebVTT, parsed in Dart, from the network, an asset, a file or memory, fully styled by the theme |
| End of video | Replay button, or an « Up next » card with a 5 s circular countdown you can cancel; or no end at all, with `loop` |
| Resume | Playback resumes where it was left, through your own storage (`KitoPositionStore`) |
| Theme | Three presets — `youtube`, `minimal`, `cinematic` — and every color, size, duration and icon in `KitoPlayerTheme` |
| Languages | English and French built in, following the app's locale; any text can be replaced |
| System | Screen kept on while playing, pause when the app goes to the background, a Semantics label on every button |
| Analytics | A `Stream` of typed events: play, seek, quality change, buffering time, end, error. The package never sends anything anywhere |

## Getting started

```sh
flutter pub add kito_player
```

kito_player plays videos with [video_player](https://pub.dev/packages/video_player) (ExoPlayer on Android, AVPlayer on iOS). It supports **Android 7.0+ (API 24)** and **iOS 13+**. Web and desktop compile, but are not tested yet.

### Android

In `android/app/build.gradle.kts`, make sure `minSdk` is at least 24:

```kotlin
defaultConfig {
    minSdk = 24
}
```

Network videos need the internet permission in `android/app/src/main/AndroidManifest.xml`. Debug builds have it already; release builds need it:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />
    <application ...>
```

Prefer `https://` URLs. For plain `http://`, add `android:usesCleartextTraffic="true"` to `<application>`.

### iOS

Nothing to add for `https://` videos. For plain `http://`, allow it in `ios/Runner/Info.plist`:

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

Full screen turns the device to landscape: keep the landscape orientations in `UISupportedInterfaceOrientations`, as Flutter's template does.

## Usage

### One line

`KitoPlayer` creates its controller, plays the video, and releases everything when it leaves the screen:

```dart
KitoPlayer(source: VideoSource.network('https://example.com/video.m3u8'))
```

### Sources

A `VideoSource` says where the video comes from:

| Source | Plays |
| --- | --- |
| `VideoSource.network(url)` | Progressive MP4 or HLS over HTTP(S), with optional `headers` and `qualities` |
| `VideoSource.file(path)` | A video file on the device |
| `VideoSource.asset('assets/intro.mp4')` | A Flutter asset of the app, or of a `package` |
| `VideoSource.contentUri(uri)` | Android only: a `content://` URI, such as a document picked with the Storage Access Framework or a MediaStore entry |

Each one also takes a `title`, `subtitles`, `chapters`, preview `thumbnails` and an `id` under which the playback position is remembered. On a platform other than Android, a content URI fails to load with a `KitoUnsupportedFormatException`.

### With your own controller

Create a `KitoPlayerController` when your code needs to drive playback, read its state or listen to its events. You own it: dispose it.

```dart
final controller = KitoPlayerController(
  source: VideoSource.network(
    url,
    headers: {'Authorization': 'Bearer $token'},
    title: 'Episode 1',
    qualities: [
      VideoQuality(label: '1080p', url: url1080),
      VideoQuality(label: '480p', url: url480),
    ],
    subtitles: [
      SubtitleTrack.network(label: 'English', language: 'en', url: vttEn),
      SubtitleTrack.network(label: 'Français', language: 'fr', url: vttFr),
    ],
    chapters: [
      Chapter(title: 'Intro', start: Duration.zero),
      Chapter(title: 'The plan', start: Duration(minutes: 2)),
    ],
    thumbnails: ThumbnailSprite(
      url: spriteUrl,
      columns: 10,
      interval: Duration(seconds: 5),
    ),
  ),
  config: const KitoPlayerConfig(
    autoPlay: true,
    startAt: Duration(seconds: 42),
    speeds: [0.5, 1, 1.25, 1.5, 2],
  ),
  positionStore: myPositionStore,
);

KitoPlayer(
  controller: controller,
  theme: const KitoPlayerTheme.youtube(accent: Color(0xFF3EA6FF)),
  onNext: playNextEpisode,
  topBarActions: [
    IconButton(icon: const Icon(Icons.share), onPressed: share),
  ],
);
```

The controller plays, pauses, seeks and switches quality, speed, subtitles and full screen. Switching quality keeps the position, the speed, the subtitles and whether the video was playing. Once initialized, it pauses the video when the app goes to the background, with or without a `KitoPlayer` on screen, and leaves it paused when the app comes back: turn this off with `KitoPlayerConfig(pauseInBackground: false)`.

```dart
await controller.seekBy(const Duration(seconds: 30));
await controller.setSpeed(1.5);
await controller.setQuality(controller.source.qualities.last);
controller.enterFullscreen();
```

Its `value` is an immutable `KitoPlayerValue`, and the controller is a `ValueListenable`: rebuild only what needs it.

```dart
ValueListenableBuilder<KitoPlayerValue>(
  valueListenable: controller,
  builder: (context, value, _) => Text(value.isPlaying ? 'Playing' : 'Paused'),
);
```

### Analytics

```dart
controller.events.listen((event) {
  switch (event) {
    case KitoPlayEvent(isFirstPlay: true):
      analytics.log('video_start');
    case KitoBufferingEvent(:final duration):
      analytics.log('rebuffer', duration.inMilliseconds);
    case KitoErrorEvent(:final error):
      analytics.log('video_error', error.message);
    default:
      break;
  }
});
```

Errors are typed — `KitoNetworkException`, `KitoSourceNotFoundException`, `KitoUnsupportedFormatException`, `KitoPlaybackException` — and the error screen's « Retry » button resumes at the last position.

### Vertical videos and side actions

A video taller than wide opens full screen in portrait. Give it actions on the right and a caption at the bottom left, as in YouTube Shorts — for a status saver or a short-video app:

```dart
KitoPlayer(
  source: VideoSource.file(status.path),
  sideActions: [
    KitoSideAction(
      icon: const Icon(Icons.repeat_rounded),
      label: 'Repost',
      onPressed: repost,
    ),
    KitoSideAction(
      icon: const Icon(Icons.share_rounded),
      label: 'Share',
      onPressed: share,
    ),
    KitoSideAction(
      icon: Icon(saved ? Icons.download_done_rounded : Icons.download_rounded),
      label: saved ? 'Saved' : 'Download',
      onPressed: saved ? null : download,
    ),
  ],
  sideInfo: const Text('@kito · 2 h ago\nSunset over the lagoon'),
);
```

They show in portrait full screen and in any player taller than wide, such as a viewer that fills the page, but not in a 16:9 player. They stay while the other controls fade, step aside while the progress bar is dragged, and follow your rebuilds, full screen included: a `setState` that turns « Download » into « Saved » updates the full-screen page too. In an app built on `material_ui`, your snack bars also show over full screen; in an app still on `package:flutter/material.dart`, they show on the page underneath, hidden until full screen closes. To show them over full screen there too, wrap the page in your own `Scaffold`: `fullscreenBuilder: (context, page) => Scaffold(body: page)`. Style them with `sideActionBackground`, `sideActionIconSize`, `sideActionTextStyle` and `sideInfoTextStyle`. With `controlsBuilder`, pass them to `KitoControls`.

In a feed or a status viewer where each page of a `PageView` holds a player, turn the player's gestures off with `KitoPlayerConfig(enableGestures: false)`. With gestures on, the player takes every drag that starts on the video, in any direction, and the pages would not move. A tap still shows the controls.

Statuses and short clips can play in a loop, as in Shorts, with `KitoPlayerConfig(loop: true)`. The video then never ends: no replay button, no end screen, no « Up next » countdown even with `onNext`, and no `KitoCompletedEvent`. A `KitoPositionStore` keeps its position as for a video left midway.

## Theming

Three presets, each tunable with `copyWith`:

| Preset | Look |
| --- | --- |
| `KitoPlayerTheme.youtube()` | The default: red accent, white rounded icons, black gradients |
| `KitoPlayerTheme.minimal()` | For players in a list: a thinner bar, the thumb only under the finger, smaller icons |
| `KitoPlayerTheme.cinematic()` | Glassmorphism: menus blur the video behind them, a thin light border, a neon accent |

```dart
KitoPlayer(
  source: source,
  theme: const KitoPlayerTheme.cinematic().copyWith(sheetRadius: 28),
);
```

Or register it once for the whole app, as a theme extension:

```dart
MaterialApp(
  theme: ThemeData(
    extensions: const [KitoPlayerTheme.minimal(accent: Color(0xFFFFC107))],
  ),
);
```

`KitoPlayerTheme` is a `ThemeExtension` of the `ThemeData` from [material_ui](https://pub.dev/packages/material_ui), Flutter's Material package since Flutter 3.50. Apps still on `package:flutter/material.dart` pass it with `KitoPlayer(theme: …)`.

Every color, size, text style, duration and curve is a token: `accent`, `iconColor`, `scrimGradient`, `trackHeight`, `thumbRadius`, `sheetBackground`, `sheetBlurSigma`, `subtitleTextStyle`, `fadeDuration`, `autoHideDelay` and many more. Icons come from `KitoIcons`:

```dart
const KitoPlayerTheme.youtube().copyWith(
  icons: const KitoIcons(
    play: Icons.play_circle_fill_rounded,
    pause: Icons.pause_circle_filled_rounded,
    settings: Icons.tune_rounded,
  ),
);
```

No preset shows ±10 s buttons around the play button: as in the YouTube app, a double-tap on either side seeks. Turn them on with `copyWith(showSeekButtons: true)`.

## Languages

The player speaks English and French out of the box and follows the app's locale. Declare French among your app's locales, with the Material delegates of `material_ui` (or of `flutter_localizations` if your app still uses `package:flutter/material.dart`):

```dart
MaterialApp(
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  supportedLocales: const [Locale('en'), Locale('fr')],
);
```

Force a language with `strings: KitoPlayerStrings.fr`, or bring your own texts; those you leave out stay in English:

```dart
KitoPlayer(
  source: source,
  strings: const KitoPlayerStrings(
    play: 'Reproducir',
    pause: 'Pausa',
    settings: 'Ajustes',
    speed: 'Velocidad',
  ),
);
```

Translations into other languages are welcome as pull requests.

## Build your own controls

The default controls are made of public widgets. Use them to compose your own layout with `controlsBuilder`:

```dart
KitoPlayer(
  controller: controller,
  controlsBuilder: (context, controller) => Stack(
    fit: StackFit.expand,
    children: [
      KitoGestureLayer(controller: controller),
      Center(child: KitoPlayButton(controller: controller)),
      Positioned(
        left: 12,
        right: 12,
        bottom: 8,
        child: Row(
          children: [
            KitoTimeLabel(controller: controller),
            Expanded(child: KitoSeekBar(controller: controller)),
            KitoSettingsButton(controller: controller),
            KitoFullscreenButton(controller: controller),
          ],
        ),
      ),
    ],
  ),
);
```

Other building blocks: `KitoSeekButton`, `KitoSubtitleButton`, `KitoChapterLabel`, `KitoMiniProgressBar`, `KitoSubtitleView`, `KitoThumbnail`, `KitoUpNext`, `KitoLoadingIndicator`, `KitoErrorView`, and `KitoSheetRow` with `KitoSheetHeader` for menus in the player's style. `loadingBuilder`, `errorBuilder` and `endScreenBuilder` replace the loading, error and end screens.

Playback goes through a `PlayerEngine` interface: `VideoPlayerEngine` is the default, and another engine can be plugged in with `engineFactory`.

## Compared with chewie and better_player

Both are mature packages. Here is where each one stands, from their pub.dev pages in December 2026:

| | kito_player 0.1 | chewie 1.18 | better_player 1.39 |
| --- | --- | --- | --- |
| Playback engine | `video_player`, swappable | `video_player` | Its own: Media3, AVPlayer, Shaka, libmpv |
| Double-tap to seek | ✅ adds up, with ripple and chevrons | ✅ | — |
| Long press for 2× | ✅ | — | — |
| Swipes for brightness and volume | ✅ | — | — |
| Drag on the video to seek, with preview | ✅ | — | — |
| Chapters on the progress bar | ✅ | ✅ | — |
| Thumbnail preview while seeking | ✅ sprite or builder | — | — |
| Quality selection | ✅ one URL per quality | ✅ | ✅ adaptive HLS tracks |
| Subtitles | SRT, WebVTT | ✅ cues you provide | SRT, WebVTT, TTML, CEA-608/708 |
| « Up next » countdown | ✅ | — | Playlists |
| Built-in translations | English, French | Texts supplied by the app | ✅ |
| Theme | 3 presets, every token and icon | Progress bar colors, subtitle style | Themes |
| Picture-in-picture | Planned for 1.1 | — | ✅ |
| Cache, DRM | — | — | ✅ |

— : not offered, or not documented in the package's README or changelog.

Choose **chewie** for a proven, community-maintained wrapper around `video_player`; **better_player** for DRM, caching, picture-in-picture, playlists or desktop and web engines; **kito_player** for YouTube-grade gestures and motion, a player made of public pieces you can theme down to the last icon, and a short list of dependencies: `video_player`, `material_ui` and three small device plugins.

## Example app

[`example/`](https://github.com/ValereCode/kito_player/tree/main/example) has one screen per feature: sources, controls, gestures, progress bar, menus, full screen, vertical videos, subtitles, resume and up next, themes and languages.

```sh
cd example
flutter run
```

## Not in 0.1

Picture-in-picture and background playback (planned for 1.1), disk cache and offline downloads, Chromecast and AirPlay, DRM, ads, and a vertical feed that swipes from one video to the next (a separate package, later). Web and desktop compile but are not tested.

## License

MIT — see [LICENSE](https://github.com/ValereCode/kito_player/blob/main/LICENSE).
