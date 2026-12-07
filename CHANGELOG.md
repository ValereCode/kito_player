## Unreleased

- **BREAKING: a fourth kind of `VideoSource`.** Migration: a `switch` over `VideoSource` now needs a `ContentUriVideoSource()` case.
- **`VideoSource.contentUri(uri)`** plays a `content://` URI on Android, such as a document picked with the Storage Access Framework or a MediaStore entry, with the same subtitles, chapters, thumbnails, `title` and `id` as the other sources. `VideoPlayerEngine` reads it with `VideoPlayerController.contentUri`. A removed document or a revoked permission is reported as a `KitoSourceNotFoundException`, not as a network error. On other platforms, the web included, loading fails at once with a `KitoUnsupportedFormatException` that says content URIs play on Android only. Its `toString` shows the provider, never the document.
- **`KitoPlayerConfig.loop`** plays the video in a loop, as for statuses and short clips. It never ends: no `completed` status, `KitoCompletedEvent`, replay button, end screen or « Up next » countdown, even with `onNext`, and a `KitoPositionStore` keeps the position as for a video left midway. The engine loops on its own, through the new `PlayerEngine.setLooping`: `VideoPlayerEngine` uses the native player's repeat mode. `setLooping` does nothing by default, so a custom engine that does not override it plays the video to its end, as before.
- **Docs: widgets over full screen**: widgets that `KitoPlayer.fullscreenBuilder` lays next to the page sit outside its `Scaffold`, so their texts took Flutter's fallback style, underlined in yellow. The documentation of `fullscreenBuilder` and `KitoFullscreenBuilder` now puts them in a transparent `Material`, as the example app does.

## 0.1.2

- **`KitoPlayer.fullscreenBuilder`** wraps the full-screen page (type `KitoFullscreenBuilder`). In an app still on `package:flutter/material.dart`, wrap it in the framework's `Scaffold`, `(context, page) => Scaffold(body: page)`, and the app's snack bars show over full screen too. It can also lay your own widgets over full screen, such as a logo.

## 0.1.1

- **Screen kept on with several players**: players now share the screen lock, counted per `KitoSystemControls`. In a feed of pages, swiping from a video that plays to the next one no longer lets the screen sleep while the new one plays: the screen may sleep once the last player stops or leaves.
- **Stays paused after the background**: the video no longer starts again by itself when the app comes back, as `KitoPlayerConfig.pauseInBackground` promised. `VideoPlayerEngine` turns off the pause and resume that `video_player` does on its own, and the controller now pauses in the background itself once initialized, with or without a `KitoPlayer`: a custom UI built on `KitoVideoView` pauses too. With `pauseInBackground: false`, the video now plays on in the background. A controller initialized in a plain `test` with a custom engine needs `TestWidgetsFlutterBinding.ensureInitialized()`, as `video_player` already did.
- **Docs: gestures in a page view**: with gestures on, the player takes every drag that starts on the video, in any direction, even one that no gesture uses: a `PageView` of full-page players, as in a feed or a status viewer, does not move from the video. `KitoPlayerConfig.enableGestures`, `KitoGestureLayer` and the README now say so, and recommend `enableGestures: false` for these pages.
- **Docs: snack bars over full screen**: 0.1.0 said that the app's snack bars show over the full-screen page. That holds only for an app built on `material_ui`: the page's `Scaffold` registers with the `ScaffoldMessenger` of `material_ui`. In an app still on `package:flutter/material.dart`, snack bars show on the page underneath, hidden until full screen closes. The README and `KitoFullscreenPage` now say so.

## 0.1.0

First public release: a YouTube-style video player in one line, `KitoPlayer(source: VideoSource.network(url))`.

- **Sources**: network MP4 and HLS with HTTP headers, local files and assets (`VideoSource`). Qualities (`VideoQuality`), subtitles (`SubtitleTrack`), chapters (`Chapter`) and thumbnails (`ThumbnailSprite`) come with the source.
- **Controls** (`KitoControls`): black gradients, an animated play/pause alone in the middle, auto-hide after 3 s of playback (never while paused or with a screen reader), and a thin progress line while hidden. ±10 s buttons on demand with `KitoPlayerTheme.showSeekButtons`.
- **Gestures** (`KitoGestureLayer`): double-tap left or right to seek 10 s, adding up (20 s, 30 s…) with a ripple and chevrons; long press for 2× with a haptic tick; horizontal drag to seek with the target time, the offset and a thumbnail; in full screen, vertical swipes for brightness (left) and volume (right), and pinch to fill the screen; swipe up for full screen, down to leave it.
- **Progress bar** (`KitoSeekBar`): buffered range, a track that thickens under the finger, chapters as segments, and a bubble above the finger with a thumbnail, the time and the chapter. Playback moves when the finger lifts.
- **Menus**: a YouTube-style settings sheet (`KitoSettingsSheet`) for quality ("Auto (720p)"), speed (presets and a fine slider from 0.25× to 2× in steps of 0.05) and subtitles, and a chapters list (`KitoChaptersSheet`). Switching quality keeps the position, the speed, the volume, the subtitles and whether the video plays.
- **Full screen** with a rotation chosen from the video's ratio and immersive mode; the orientation and the system bars are restored on exit.
- **Vertical videos**, as in YouTube Shorts: `KitoPlayer.sideActions` stacks buttons on the right (`KitoSideAction`: an icon above its label) and `KitoPlayer.sideInfo` shows a caption at the bottom left, for the repost, share or download of a status saver. They show in portrait full screen and in any player taller than wide, stay while the controls fade, step aside while the progress bar is dragged, and follow your rebuilds; your snack bars show over full screen. Styled by `sideActionBackground`, `sideActionIconSize`, `sideActionTextStyle` and `sideInfoTextStyle`.
- **Subtitles**: SRT and WebVTT, parsed in Dart (`SubtitleCue.parse`), from the network, an asset, a file or memory, and styled by the theme (`KitoSubtitleView`).
- **End of video**: a replay button, or an "Up next" card (`KitoUpNext`) with a 5 s circular countdown you can cancel (`KitoPlayer.onNext`); `endScreenBuilder` replaces both. On Android, replaying or seeking once the video has ended opens it again in a fresh player: on some devices, such as the Pixel 6, `video_player` otherwise stays stuck for up to a minute (`PlayerEngine.canSeekAfterEnd`).
- **Resume**: `KitoPositionStore` saves the position in your own storage, and playback resumes there (`KitoMemoryPositionStore` for demos and tests).
- **Theme**: `KitoPlayerTheme` holds every color, size, text style, duration and curve, with three presets — `youtube()` (the default), `minimal()` and `cinematic()` (glassy, blurred menus) — and `KitoIcons` for every icon. It is also a `ThemeExtension` of the `ThemeData` of `material_ui`; apps still on `package:flutter/material.dart` pass it with `KitoPlayer(theme: …)`.
- **Languages**: English and French built in (`KitoPlayerStrings.en`, `KitoPlayerStrings.fr`), following the app's locale; every text can be replaced.
- **Controller and state**: `KitoPlayerController` with an immutable `KitoPlayerValue` exposed as a `ValueListenable`, a stream of typed `KitoPlayerEvent`s for analytics, and typed errors (`KitoNetworkException`, `KitoSourceNotFoundException`, `KitoUnsupportedFormatException`, `KitoPlaybackException`, `KitoSubtitleException`); `retry()` resumes at the last position.
- **Build your own UI**: every piece of the default controls is public, and `controlsBuilder`, `loadingBuilder`, `errorBuilder` and `endScreenBuilder` replace whole states. Playback goes through a `PlayerEngine` interface; `VideoPlayerEngine`, built on `video_player`, is the default.
- **Light while playing**: only the progress bar and the time follow the position, rebuilding at most once per device pixel or per second; hidden controls leave the tree; the video paints in its own layer. On Android, buffering that `video_player` reports while the video plays is ignored, so no spinner turns over a playing video.
- The screen stays on while the video plays, and playback pauses when the app goes to the background (`KitoPlayerConfig.keepScreenOn`, `KitoPlayerConfig.pauseInBackground`).
- Supports Android 7.0+ (API 24) and iOS 13+.

## 0.0.1

- Initial repository setup.
