import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// How a player behaves. Its appearance lives in `KitoPlayerTheme`.
///
/// ```dart
/// KitoPlayerController(
///   source: VideoSource.network(url),
///   config: const KitoPlayerConfig(
///     autoPlay: true,
///     startAt: Duration(seconds: 42),
///   ),
/// );
/// ```
@immutable
class KitoPlayerConfig {
  /// Creates a configuration. Every setting has a default.
  const new({
    this.autoPlay = false,
    this.startAt,
    this.loop = false,
    this.aspectRatio = 16 / 9,
    this.positionSaveInterval = const Duration(seconds: 5),
    this.seekStep = const Duration(seconds: 10),
    this.showMiniProgress = true,
    this.keepScreenOn = true,
    this.pauseInBackground = true,
    this.orientationsAfterFullscreen = const <DeviceOrientation>[],
    this.systemUiModeAfterFullscreen = SystemUiMode.edgeToEdge,
    this.enableGestures = true,
    this.doubleTapWindow = const Duration(milliseconds: 600),
    this.longPressSpeed = 2,
    this.dragStartDistance = 12,
    this.dragSeekRange = const Duration(seconds: 90),
    this.volumeBrightnessInline = false,
    this.swipeToToggleFullscreen = true,
    this.swipeFullscreenThreshold = 0.2,
    this.pinchToZoom = true,
    this.speeds = const <double>[0.25, 1, 1.25, 1.5, 2],
    this.nextCountdown = const Duration(seconds: 5),
    this.debugLogs = false,
  });

  /// Starts playing as soon as the video is loaded.
  final bool autoPlay;

  /// Position to start playback from.
  ///
  /// Takes precedence over a position remembered by a `KitoPositionStore`.
  final Duration? startAt;

  /// Plays the video in a loop: at the end, playback goes on from the start,
  /// as for a short clip or a status.
  ///
  /// The video then never ends: no `KitoPlayerStatus.completed`, no
  /// `KitoCompletedEvent`, no replay button, no end screen, and no « Up next »
  /// countdown even when `KitoPlayer.onNext` is set. A `KitoPositionStore`
  /// keeps the position as for a video left midway.
  ///
  /// The engine loops on its own: `VideoPlayerEngine` uses the repeat mode
  /// of the native player. An engine that leaves `PlayerEngine.setLooping`
  /// as it is plays the video to its end, as without this setting.
  final bool loop;

  /// Width-to-height ratio of the player when its parent does not bound its
  /// height, as in a `Column`. The video keeps its own ratio inside.
  final double aspectRatio;

  /// While a video plays, its position is saved to the `KitoPositionStore`
  /// each time it moves by this much.
  ///
  /// The position is also saved on pause and when the controller is
  /// disposed.
  final Duration positionSaveInterval;

  /// How far the backward and forward buttons, and each double tap, move
  /// playback.
  final Duration seekStep;

  /// Shows a thin progress line at the bottom of the video while the
  /// controls are hidden.
  final bool showMiniProgress;

  /// Keeps the screen on while the video plays. With several players on
  /// screen, it stays on as long as any of them plays.
  final bool keepScreenOn;

  /// Pauses the video when the app goes to the background
  /// (`AppLifecycleState.paused`), once the controller is initialized, with
  /// or without a `KitoPlayer` on screen. It stays paused when the app comes
  /// back, until the user plays it again.
  ///
  /// When false, nothing pauses the video: it plays on in the background as
  /// far as the platform lets the app run there (on iOS, that takes the
  /// `audio` background mode).
  final bool pauseInBackground;

  /// Orientations allowed after leaving full screen. The default, an empty
  /// list, gives the choice back to the platform and the app's settings.
  final List<DeviceOrientation> orientationsAfterFullscreen;

  /// System UI mode restored after leaving full screen.
  final SystemUiMode systemUiModeAfterFullscreen;

  /// Turns on the gestures on the video: double tap, long press, swipes and
  /// pinch. A single tap shows or hides the controls either way.
  ///
  /// With gestures on, the player takes every drag that starts on the video,
  /// in any direction, even one that no gesture uses: a `PageView`, a list
  /// or any other scrollable around it does not move when the drag starts on
  /// the video. Turn them off for a player that fills a page you swipe, as
  /// in a feed of videos or a status viewer:
  ///
  /// ```dart
  /// PageView.builder(
  ///   scrollDirection: Axis.vertical,
  ///   itemBuilder: (context, index) => KitoPlayer(
  ///     source: statuses[index],
  ///     config: const KitoPlayerConfig(
  ///       autoPlay: true,
  ///       enableGestures: false,
  ///     ),
  ///   ),
  /// );
  /// ```
  final bool enableGestures;

  /// After a double tap, each tap on the same side within this window adds
  /// another [seekStep]: 10 s, 20 s, 30 s…
  final Duration doubleTapWindow;

  /// Playback speed while the video is long pressed.
  final double longPressSpeed;

  /// How far a finger must move on the video, in logical pixels, before a
  /// swipe starts. A swipe more horizontal than vertical seeks.
  final double dragStartDistance;

  /// How far a horizontal swipe across the whole width of the video moves
  /// playback.
  final Duration dragSeekRange;

  /// Turns on the brightness and volume swipes outside full screen too. In
  /// full screen, swiping up or down on the left side changes the
  /// brightness, on the right side the volume.
  final bool volumeBrightnessInline;

  /// Swiping up on the video enters full screen; swiping down in full screen
  /// leaves it, the video following the finger.
  ///
  /// Turning it off does not give vertical drags back to a scrollable around
  /// the player: see [enableGestures].
  final bool swipeToToggleFullscreen;

  /// Share of the player's height a vertical swipe must cover to enter or
  /// leave full screen. A shorter swipe puts the video back in place.
  final double swipeFullscreenThreshold;

  /// In full screen, pinching switches the video between fitting the screen
  /// and filling it.
  final bool pinchToZoom;

  /// Shortcuts of the speed menu, under its fine slider. Five fit on a
  /// phone held upright.
  final List<double> speeds;

  /// At the end of the video, when `KitoPlayer.onNext` is set, the next
  /// video starts after this countdown unless the user cancels it.
  final Duration nextCountdown;

  /// Writes diagnostic logs (loading, status changes, errors) to the debug
  /// console.
  final bool debugLogs;

  /// Returns a copy of this configuration with the given fields replaced.
  KitoPlayerConfig copyWith({
    bool? autoPlay,
    Duration? startAt,
    bool? loop,
    double? aspectRatio,
    Duration? positionSaveInterval,
    Duration? seekStep,
    bool? showMiniProgress,
    bool? keepScreenOn,
    bool? pauseInBackground,
    List<DeviceOrientation>? orientationsAfterFullscreen,
    SystemUiMode? systemUiModeAfterFullscreen,
    bool? enableGestures,
    Duration? doubleTapWindow,
    double? longPressSpeed,
    double? dragStartDistance,
    Duration? dragSeekRange,
    bool? volumeBrightnessInline,
    bool? swipeToToggleFullscreen,
    double? swipeFullscreenThreshold,
    bool? pinchToZoom,
    List<double>? speeds,
    Duration? nextCountdown,
    bool? debugLogs,
  }) {
    return KitoPlayerConfig(
      autoPlay: autoPlay ?? this.autoPlay,
      startAt: startAt ?? this.startAt,
      loop: loop ?? this.loop,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      positionSaveInterval: positionSaveInterval ?? this.positionSaveInterval,
      seekStep: seekStep ?? this.seekStep,
      showMiniProgress: showMiniProgress ?? this.showMiniProgress,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      pauseInBackground: pauseInBackground ?? this.pauseInBackground,
      orientationsAfterFullscreen:
          orientationsAfterFullscreen ?? this.orientationsAfterFullscreen,
      systemUiModeAfterFullscreen:
          systemUiModeAfterFullscreen ?? this.systemUiModeAfterFullscreen,
      enableGestures: enableGestures ?? this.enableGestures,
      doubleTapWindow: doubleTapWindow ?? this.doubleTapWindow,
      longPressSpeed: longPressSpeed ?? this.longPressSpeed,
      dragStartDistance: dragStartDistance ?? this.dragStartDistance,
      dragSeekRange: dragSeekRange ?? this.dragSeekRange,
      volumeBrightnessInline:
          volumeBrightnessInline ?? this.volumeBrightnessInline,
      swipeToToggleFullscreen:
          swipeToToggleFullscreen ?? this.swipeToToggleFullscreen,
      swipeFullscreenThreshold:
          swipeFullscreenThreshold ?? this.swipeFullscreenThreshold,
      pinchToZoom: pinchToZoom ?? this.pinchToZoom,
      speeds: speeds ?? this.speeds,
      nextCountdown: nextCountdown ?? this.nextCountdown,
      debugLogs: debugLogs ?? this.debugLogs,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is KitoPlayerConfig &&
      other.autoPlay == autoPlay &&
      other.startAt == startAt &&
      other.loop == loop &&
      other.aspectRatio == aspectRatio &&
      other.positionSaveInterval == positionSaveInterval &&
      other.seekStep == seekStep &&
      other.showMiniProgress == showMiniProgress &&
      other.keepScreenOn == keepScreenOn &&
      other.pauseInBackground == pauseInBackground &&
      listEquals(
        other.orientationsAfterFullscreen,
        orientationsAfterFullscreen,
      ) &&
      other.systemUiModeAfterFullscreen == systemUiModeAfterFullscreen &&
      other.enableGestures == enableGestures &&
      other.doubleTapWindow == doubleTapWindow &&
      other.longPressSpeed == longPressSpeed &&
      other.dragStartDistance == dragStartDistance &&
      other.dragSeekRange == dragSeekRange &&
      other.volumeBrightnessInline == volumeBrightnessInline &&
      other.swipeToToggleFullscreen == swipeToToggleFullscreen &&
      other.swipeFullscreenThreshold == swipeFullscreenThreshold &&
      other.pinchToZoom == pinchToZoom &&
      listEquals(other.speeds, speeds) &&
      other.nextCountdown == nextCountdown &&
      other.debugLogs == debugLogs;

  @override
  int get hashCode => Object.hashAll([
    autoPlay,
    startAt,
    loop,
    aspectRatio,
    positionSaveInterval,
    seekStep,
    showMiniProgress,
    keepScreenOn,
    pauseInBackground,
    Object.hashAll(orientationsAfterFullscreen),
    systemUiModeAfterFullscreen,
    enableGestures,
    doubleTapWindow,
    longPressSpeed,
    dragStartDistance,
    dragSeekRange,
    volumeBrightnessInline,
    swipeToToggleFullscreen,
    swipeFullscreenThreshold,
    pinchToZoom,
    Object.hashAll(speeds),
    nextCountdown,
    debugLogs,
  ]);
}
