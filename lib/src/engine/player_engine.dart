import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/core/video_source.dart';

/// Plays a video for a `KitoPlayerController`.
///
/// The controller and the widgets only talk to this interface, never to a
/// playback plugin, so that the engine can be swapped. The package ships
/// `VideoPlayerEngine`, built on `video_player`; other engines can live in
/// separate packages:
///
/// ```dart
/// KitoPlayerController(
///   source: VideoSource.network(url),
///   engineFactory: MyEngine.new,
/// );
/// ```
///
/// An engine plays one source, once: the controller asks its
/// [PlayerEngineFactory] for a new engine whenever it loads the video again,
/// for instance after an error.
abstract class PlayerEngine {
  /// What the engine currently reports. It changes as playback goes, and
  /// several times per second for the position.
  ValueListenable<PlayerEngineState> get state;

  /// Loads [source], then completes once the video is ready to play, with
  /// [state] initialized.
  ///
  /// Throws a [KitoPlayerException] when the video cannot be loaded.
  Future<void> open(VideoSource source);

  /// Starts or resumes playback.
  Future<void> play();

  /// Pauses playback. May be called while [open] is still running, to cancel
  /// a start requested in the meantime.
  Future<void> pause();

  /// Moves playback to [position].
  Future<void> seekTo(Duration position);

  /// Whether [seekTo] still works once the video has ended. True by default.
  ///
  /// When false, `KitoPlayerController` opens the source again in a new
  /// engine to start over or to seek from the end, as for a quality change.
  /// `VideoPlayerEngine` is false on Android, where a seek after the end can
  /// leave the video decoder stuck for up to a minute on some devices.
  bool get canSeekAfterEnd => true;

  /// Sets the playback speed, 1 being normal speed.
  Future<void> setSpeed(double speed);

  /// Sets the volume of the player, from 0 to 1.
  Future<void> setVolume(double volume);

  /// Plays the video in a loop while [looping] is true: at the end, playback
  /// goes on from the start, and [state] never reports the video completed.
  ///
  /// `KitoPlayerController` calls it once the video is open, when
  /// `KitoPlayerConfig.loop` is set. The default does nothing: an engine
  /// that cannot loop plays the video to its end.
  Future<void> setLooping({required bool looping}) async {}

  /// Builds the widget that displays the video frames, at the size its
  /// parent gives it. Only called once [open] has completed.
  Widget buildView(BuildContext context);

  /// Releases the engine and its native resources. It is not used
  /// afterwards. May be called while [open] is still running.
  Future<void> dispose();
}

/// Creates the [PlayerEngine] of a `KitoPlayerController`.
///
/// ```dart
/// KitoPlayerController(
///   source: VideoSource.network(url),
///   engineFactory: () => MyEngine(cache: videoCache),
/// );
/// ```
typedef PlayerEngineFactory = PlayerEngine Function();

/// Immutable report of a [PlayerEngine]: what it plays and where.
///
/// An engine publishes a new report on each change:
///
/// ```dart
/// final _state = ValueNotifier(const PlayerEngineState());
///
/// void _onPosition(Duration position) {
///   _state.value = _state.value.copyWith(position: position);
/// }
/// ```
@immutable
class PlayerEngineState {
  /// Creates a report. The defaults describe an engine that has not loaded
  /// anything yet.
  const new({
    this.isInitialized = false,
    this.isPlaying = false,
    this.isBuffering = false,
    this.isCompleted = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.buffered = Duration.zero,
    this.size = Size.zero,
    this.speed = 1,
    this.volume = 1,
    this.error,
  });

  /// Whether the video is loaded and ready to play.
  final bool isInitialized;

  /// Whether the video is playing, or trying to while it waits for data.
  final bool isPlaying;

  /// Whether playback is waiting for data.
  final bool isBuffering;

  /// Whether playback reached the end of the video.
  final bool isCompleted;

  /// Current playback position.
  final Duration position;

  /// Total length of the video.
  final Duration duration;

  /// End of the loaded part of the video around [position].
  final Duration buffered;

  /// Size of the video frames in pixels.
  final Size size;

  /// Playback speed, 1 being normal speed.
  final double speed;

  /// Volume of the player, from 0 to 1.
  final double volume;

  /// Why playback failed, if it did.
  final KitoPlayerException? error;

  /// Returns a copy of this report with the given fields replaced.
  ///
  /// Passing `error: null` keeps the current error: use `clearError: true`
  /// to remove it.
  PlayerEngineState copyWith({
    bool? isInitialized,
    bool? isPlaying,
    bool? isBuffering,
    bool? isCompleted,
    Duration? position,
    Duration? duration,
    Duration? buffered,
    Size? size,
    double? speed,
    double? volume,
    KitoPlayerException? error,
    bool clearError = false,
  }) {
    return PlayerEngineState(
      isInitialized: isInitialized ?? this.isInitialized,
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      isCompleted: isCompleted ?? this.isCompleted,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      buffered: buffered ?? this.buffered,
      size: size ?? this.size,
      speed: speed ?? this.speed,
      volume: volume ?? this.volume,
      error: clearError ? null : error ?? this.error,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlayerEngineState &&
      other.isInitialized == isInitialized &&
      other.isPlaying == isPlaying &&
      other.isBuffering == isBuffering &&
      other.isCompleted == isCompleted &&
      other.position == position &&
      other.duration == duration &&
      other.buffered == buffered &&
      other.size == size &&
      other.speed == speed &&
      other.volume == volume &&
      other.error == error;

  @override
  int get hashCode => Object.hash(
    isInitialized,
    isPlaying,
    isBuffering,
    isCompleted,
    position,
    duration,
    buffered,
    size,
    speed,
    volume,
    error,
  );

  @override
  String toString() =>
      'PlayerEngineState(isInitialized: $isInitialized, '
      'isPlaying: $isPlaying, isBuffering: $isBuffering, '
      'isCompleted: $isCompleted, position: $position, '
      'duration: $duration, buffered: $buffered, size: $size, '
      'speed: $speed, volume: $volume, error: $error)';
}
