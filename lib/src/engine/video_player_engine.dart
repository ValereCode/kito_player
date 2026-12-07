import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/core/video_source.dart';
import 'package:kito_player/src/engine/player_engine.dart';
import 'package:kito_player/src/engine/video_player_buffering.dart';
import 'package:kito_player/src/engine/video_player_error_classifier.dart';
import 'package:video_player/video_player.dart';

/// The default [PlayerEngine], built on the `video_player` plugin: ExoPlayer
/// on Android, AVPlayer on iOS.
///
/// `KitoPlayerController` uses it unless it is given another
/// `engineFactory`, so you rarely create one yourself.
///
/// It leaves the app lifecycle to `KitoPlayerController`: unlike a bare
/// `video_player`, it neither pauses when the app goes to the background nor
/// resumes when it comes back. The controller pauses it in the background
/// when `KitoPlayerConfig.pauseInBackground` asks for it, and the video
/// stays paused when the app comes back.
///
/// On Android, where `video_player` can report buffering while the video
/// plays, it reports a stall only when nothing is loaded ahead, when the
/// native player stops although playback is wanted, or when the position
/// stands still. There too, [canSeekAfterEnd] is false: the controller
/// starts over in a new engine.
///
/// It reads `VideoSource.contentUri` on Android only, as `video_player`
/// does. Elsewhere, the web included, [open] fails at once with a
/// [KitoUnsupportedFormatException] that says so.
///
/// ```dart
/// KitoPlayerController(
///   source: VideoSource.network(url),
///   // What the controller does when engineFactory is left out.
///   engineFactory: VideoPlayerEngine.new,
/// );
/// ```
class VideoPlayerEngine extends PlayerEngine {
  final ValueNotifier<PlayerEngineState> _state = ValueNotifier(
    const PlayerEngineState(),
  );

  VideoPlayerController? _controller;
  VideoSource? _source;
  KitoPlayerException? _error;
  String? _errorDescription;
  bool _disposed = false;

  /// When the position last moved, to tell a real stall from a buffering
  /// report that playback ignores.
  final Stopwatch _clock = Stopwatch()..start();
  Duration _lastPosition = Duration.zero;
  Duration _lastAdvance = Duration.zero;

  /// Whether the controller asked to play: during a stall, the native player
  /// reports that it does not play.
  bool _wantsToPlay = false;

  /// Looks again at a buffering report that playback seems to ignore: a
  /// real stall sends no position update.
  Timer? _stallCheck;

  @override
  ValueListenable<PlayerEngineState> get state => _state;

  @override
  Future<void> open(VideoSource source) async {
    if (_disposed || _source != null) {
      throw StateError('A VideoPlayerEngine opens a single source, once.');
    }
    _source = source;
    if (source is ContentUriVideoSource && !_readsContentUris) {
      // Before video_player, which asserts the platform in debug and fails
      // obscurely in release.
      throw _fail(
        const KitoUnsupportedFormatException(
          'Content URIs play on Android only.',
        ),
      );
    }
    final VideoPlayerController controller;
    try {
      controller = _createController(source);
    } on FormatException catch (error) {
      throw _fail(
        KitoSourceNotFoundException(
          'Invalid video address: ${error.message}',
          cause: error,
        ),
      );
    }
    _controller = controller;
    controller.addListener(_onControllerChanged);
    try {
      await controller.initialize();
    } on PlatformException catch (error) {
      throw _fail(
        classifyVideoPlayerError(error.message, source, cause: error),
        description: error.message,
      );
    } on Exception catch (error) {
      throw _fail(KitoPlaybackException('$error', cause: error));
    }
    _onControllerChanged();
  }

  @override
  Future<void> play() async {
    _wantsToPlay = true;
    await _activeController?.play();
  }

  @override
  Future<void> pause() async {
    _wantsToPlay = false;
    await _activeController?.pause();
  }

  @override
  Future<void> seekTo(Duration position) async {
    await _activeController?.seekTo(position);
  }

  /// False on Android: once the video has ended, a seek can leave the video
  /// decoder stuck for up to a minute on some devices, such as a Pixel 6,
  /// with `video_player` alone too.
  @override
  bool get canSeekAfterEnd => defaultTargetPlatform != TargetPlatform.android;

  @override
  Future<void> setSpeed(double speed) async {
    await _activeController?.setPlaybackSpeed(speed);
  }

  @override
  Future<void> setVolume(double volume) async {
    await _activeController?.setVolume(volume);
  }

  /// Loops with `video_player`: on Android, ExoPlayer's repeat mode starts
  /// over without ever reaching the end, hence without the stall that
  /// [canSeekAfterEnd] avoids.
  ///
  /// While it loops, [state] never reports the video completed, not even
  /// for the position update that falls on the end as the loop starts over,
  /// which `video_player` reports as completed.
  @override
  Future<void> setLooping({required bool looping}) async {
    await _activeController?.setLooping(looping);
  }

  @override
  Widget buildView(BuildContext context) {
    final controller = _activeController;
    return controller == null
        ? const SizedBox.shrink()
        : VideoPlayer(controller);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _stallCheck?.cancel();
    _stallCheck = null;
    final controller = _controller;
    _controller = null;
    controller?.removeListener(_onControllerChanged);
    _state.dispose();
    await controller?.dispose();
  }

  VideoPlayerController? get _activeController =>
      _disposed ? null : _controller;

  static VideoPlayerController _createController(VideoSource source) {
    // Without allowBackgroundPlayback, video_player pauses the video in the
    // background and plays it again when the app comes back, which
    // KitoPlayerConfig.pauseInBackground must decide alone.
    final options = VideoPlayerOptions(allowBackgroundPlayback: true);
    return switch (source) {
      NetworkVideoSource(:final url, :final headers) =>
        VideoPlayerController.networkUrl(
          Uri.parse(url),
          httpHeaders: headers,
          videoPlayerOptions: options,
        ),
      FileVideoSource(:final path) => VideoPlayerController.file(
        File(path),
        videoPlayerOptions: options,
      ),
      AssetVideoSource(:final name, :final package) =>
        VideoPlayerController.asset(
          name,
          package: package,
          videoPlayerOptions: options,
        ),
      ContentUriVideoSource(:final uri) => VideoPlayerController.contentUri(
        Uri.parse(uri),
        videoPlayerOptions: options,
      ),
    };
  }

  /// Whether `video_player` reads content URIs here: on Android, not in a
  /// browser, even an Android one.
  static bool get _readsContentUris =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  KitoPlayerException _fail(KitoPlayerException error, {String? description}) {
    _error = error;
    _errorDescription = description;
    _publish(_state.value.copyWith(error: error));
    return error;
  }

  void _onControllerChanged() {
    final controller = _activeController;
    final source = _source;
    if (controller == null || source == null) return;
    final value = controller.value;
    final now = _clock.elapsed;
    if (value.position != _lastPosition) {
      _lastPosition = value.position;
      _lastAdvance = now;
    }
    final bufferedEnd = _bufferedEnd(value.buffered, value.position);
    final buffering = isWaitingForData(
      reported: value.isBuffering,
      wantsToPlay: _wantsToPlay,
      isPlaying: value.isPlaying,
      position: value.position,
      duration: value.duration,
      bufferedEnd: bufferedEnd,
      sinceLastAdvance: now - _lastAdvance,
      platform: defaultTargetPlatform,
    );
    _stallCheck?.cancel();
    _stallCheck = value.isBuffering && !buffering
        ? Timer(videoPlayerStallDelay, _onControllerChanged)
        : null;
    _publish(
      PlayerEngineState(
        isInitialized: value.isInitialized,
        isPlaying: value.isPlaying,
        isBuffering: buffering,
        // video_player says the video is completed whenever a position update
        // falls on its end, even as a loop starts over.
        isCompleted: value.isCompleted && !value.isLooping,
        position: value.position,
        duration: value.duration,
        buffered: bufferedEnd,
        size: value.size,
        speed: value.playbackSpeed,
        volume: value.volume,
        error: _errorFor(value.errorDescription, source),
      ),
    );
  }

  /// Classifies each new error description once, so that the reported error
  /// keeps its identity while `video_player` repeats it.
  KitoPlayerException? _errorFor(String? description, VideoSource source) {
    if (description == null || description == _errorDescription) {
      return _error;
    }
    _errorDescription = description;
    return _error = classifyVideoPlayerError(description, source);
  }

  void _publish(PlayerEngineState state) {
    if (!_disposed) _state.value = state;
  }

  static Duration _bufferedEnd(List<DurationRange> ranges, Duration position) {
    for (final range in ranges) {
      if (range.start <= position && position <= range.end) return range.end;
    }
    return position;
  }
}
