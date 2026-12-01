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
    this.aspectRatio = 16 / 9,
    this.positionSaveInterval = const Duration(seconds: 5),
    this.seekStep = const Duration(seconds: 10),
    this.showMiniProgress = true,
    this.keepScreenOn = true,
    this.orientationsAfterFullscreen = const <DeviceOrientation>[],
    this.systemUiModeAfterFullscreen = SystemUiMode.edgeToEdge,
    this.debugLogs = false,
  });

  /// Starts playing as soon as the video is loaded.
  final bool autoPlay;

  /// Position to start playback from.
  ///
  /// Takes precedence over a position remembered by a `KitoPositionStore`.
  final Duration? startAt;

  /// Width-to-height ratio of the player when its parent does not bound its
  /// height, as in a `Column`. The video keeps its own ratio inside.
  final double aspectRatio;

  /// While a video plays, its position is saved to the `KitoPositionStore`
  /// each time it moves by this much.
  ///
  /// The position is also saved on pause and when the controller is
  /// disposed.
  final Duration positionSaveInterval;

  /// How far the backward and forward buttons move playback.
  final Duration seekStep;

  /// Shows a thin progress line at the bottom of the video while the
  /// controls are hidden.
  final bool showMiniProgress;

  /// Keeps the screen on while the video plays.
  final bool keepScreenOn;

  /// Orientations allowed after leaving full screen. The default, an empty
  /// list, gives the choice back to the platform and the app's settings.
  final List<DeviceOrientation> orientationsAfterFullscreen;

  /// System UI mode restored after leaving full screen.
  final SystemUiMode systemUiModeAfterFullscreen;

  /// Writes diagnostic logs (loading, status changes, errors) to the debug
  /// console.
  final bool debugLogs;

  /// Returns a copy of this configuration with the given fields replaced.
  KitoPlayerConfig copyWith({
    bool? autoPlay,
    Duration? startAt,
    double? aspectRatio,
    Duration? positionSaveInterval,
    Duration? seekStep,
    bool? showMiniProgress,
    bool? keepScreenOn,
    List<DeviceOrientation>? orientationsAfterFullscreen,
    SystemUiMode? systemUiModeAfterFullscreen,
    bool? debugLogs,
  }) {
    return KitoPlayerConfig(
      autoPlay: autoPlay ?? this.autoPlay,
      startAt: startAt ?? this.startAt,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      positionSaveInterval: positionSaveInterval ?? this.positionSaveInterval,
      seekStep: seekStep ?? this.seekStep,
      showMiniProgress: showMiniProgress ?? this.showMiniProgress,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      orientationsAfterFullscreen:
          orientationsAfterFullscreen ?? this.orientationsAfterFullscreen,
      systemUiModeAfterFullscreen:
          systemUiModeAfterFullscreen ?? this.systemUiModeAfterFullscreen,
      debugLogs: debugLogs ?? this.debugLogs,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is KitoPlayerConfig &&
      other.autoPlay == autoPlay &&
      other.startAt == startAt &&
      other.aspectRatio == aspectRatio &&
      other.positionSaveInterval == positionSaveInterval &&
      other.seekStep == seekStep &&
      other.showMiniProgress == showMiniProgress &&
      other.keepScreenOn == keepScreenOn &&
      listEquals(
        other.orientationsAfterFullscreen,
        orientationsAfterFullscreen,
      ) &&
      other.systemUiModeAfterFullscreen == systemUiModeAfterFullscreen &&
      other.debugLogs == debugLogs;

  @override
  int get hashCode => Object.hash(
    autoPlay,
    startAt,
    aspectRatio,
    positionSaveInterval,
    seekStep,
    showMiniProgress,
    keepScreenOn,
    Object.hashAll(orientationsAfterFullscreen),
    systemUiModeAfterFullscreen,
    debugLogs,
  );
}
