import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:kito_player/src/core/kito_logger.dart';
import 'package:kito_player/src/core/kito_player_config.dart';
import 'package:kito_player/src/core/kito_player_event.dart';
import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/core/kito_position_store.dart';
import 'package:kito_player/src/core/video_quality.dart';
import 'package:kito_player/src/core/video_source.dart';
import 'package:kito_player/src/engine/player_engine.dart';
import 'package:kito_player/src/engine/video_player_engine.dart';
import 'package:kito_player/src/subtitles/subtitle_cue.dart';
import 'package:kito_player/src/subtitles/subtitle_loader.dart';
import 'package:kito_player/src/subtitles/subtitle_track.dart';

/// Drives the playback of one [VideoSource]: load it, play, pause, seek, and
/// follow its state.
///
/// ```dart
/// final controller = KitoPlayerController(
///   source: VideoSource.network('https://example.com/video.mp4'),
///   config: const KitoPlayerConfig(autoPlay: true),
/// );
///
/// // In the widget tree:
/// KitoPlayer(controller: controller);
///
/// // From your code:
/// controller.addListener(() => debugPrint('${controller.value.status}'));
/// await controller.seekTo(const Duration(minutes: 1));
///
/// // When you are done:
/// controller.dispose();
/// ```
///
/// The state is a [KitoPlayerValue], exposed as a [ValueListenable]: plug it
/// into a `ValueListenableBuilder` or into your own state management.
/// Analytics events arrive on [events].
///
/// Once initialized, it pauses the video when the app goes to the background,
/// with or without a `KitoPlayer` on screen, unless
/// [KitoPlayerConfig.pauseInBackground] is false. It then needs a Flutter
/// binding, as `video_player` does: in a plain `test`, call
/// `TestWidgetsFlutterBinding.ensureInitialized()` first.
///
/// A controller you create is yours to dispose. A `KitoPlayer` built with a
/// `source` creates and disposes its own.
class KitoPlayerController extends ChangeNotifier
    implements ValueListenable<KitoPlayerValue> {
  /// Creates a controller for [source]. Nothing is loaded until [initialize]
  /// is called, which `KitoPlayer` does for you.
  ///
  /// With a [positionStore], playback resumes where the video was left.
  /// [engineFactory] chooses the playback engine, [VideoPlayerEngine] by
  /// default.
  new({
    required this.source,
    this.config = const KitoPlayerConfig(),
    this.positionStore,
    PlayerEngineFactory? engineFactory,
  }) : _engineFactory = engineFactory ?? VideoPlayerEngine.new,
       _logger = KitoLogger(enabled: config.debugLogs),
       _playIntent = config.autoPlay;

  /// The video this controller plays.
  final VideoSource source;

  /// How the player behaves.
  final KitoPlayerConfig config;

  /// Where playback positions are remembered, if anywhere.
  final KitoPositionStore? positionStore;

  final PlayerEngineFactory _engineFactory;
  final KitoLogger _logger;
  final StreamController<KitoPlayerEvent> _events =
      StreamController<KitoPlayerEvent>.broadcast();
  final Stopwatch _bufferingWatch = Stopwatch();

  KitoPlayerValue _value = const KitoPlayerValue();
  PlayerEngine? _engine;
  Future<void>? _initialization;

  /// Pauses in the background, from [initialize] to [dispose], when
  /// [KitoPlayerConfig.pauseInBackground] is set.
  AppLifecycleListener? _lifecycle;
  KitoPlayerException? _error;
  bool _disposed = false;
  bool _opening = false;

  /// Whether playback should be going: set by [play] and `autoPlay`, cleared
  /// by [pause] and at the end of the video.
  bool _playIntent;
  bool _hasStarted = false;
  bool _hasPlayed = false;
  bool _inPlaySession = false;
  double _speed = 1;
  double _volume = 1;
  Duration _lastPosition = Duration.zero;
  Duration _lastSavedPosition = Duration.zero;

  /// Quality chosen, and quality of [_engine]: they differ while the engine
  /// of the chosen one loads, in [_pendingEngine].
  VideoQuality? _quality;
  VideoQuality? _engineQuality;

  /// The engine that loads to replace [_engine], for a quality change or to
  /// start over after the end; a newer switch supersedes it.
  PlayerEngine? _pendingEngine;
  int _switchGeneration = 0;

  /// Where the new engine starts, set while it loads.
  Duration? _switchPosition;

  List<SubtitleCue> _cues = const <SubtitleCue>[];
  int _subtitleGeneration = 0;

  @override
  KitoPlayerValue get value => _value;

  /// Playback events, for analytics: see [KitoPlayerEvent].
  ///
  /// A broadcast stream: listen as often as needed. Events sent while nobody
  /// listens are lost. The stream closes when the controller is disposed.
  Stream<KitoPlayerEvent> get events => _events.stream;

  /// The engine that plays [source], or `null` before [initialize] and after
  /// [dispose]. A new engine replaces it when [retry] loads the video again.
  ///
  /// `KitoVideoView` uses it to display the video; you should not need it
  /// otherwise.
  PlayerEngine? get engine => _engine;

  /// Loads [source], then starts playing if [KitoPlayerConfig.autoPlay] is
  /// set or [play] was called in the meantime.
  ///
  /// Calling it again returns the same future. It never throws because of
  /// the video: a failure shows up in [value] as [KitoPlayerStatus.error].
  Future<void> initialize() {
    if (_disposed) return Future<void>.value();
    if (config.pauseInBackground) {
      _lifecycle ??= AppLifecycleListener(onPause: _onAppPaused);
    }
    return _initialization ??= _load();
  }

  /// Pauses in the background: the video stays paused when the app comes
  /// back, until the user plays it again.
  void _onAppPaused() {
    _logger.log(() => 'App in the background: pausing');
    unawaited(pause());
  }

  /// Starts or resumes playback; at the end of the video, starts over.
  ///
  /// Before the video is loaded, playback starts as soon as it is, and the
  /// controller is initialized if needed. After an error, does nothing: use
  /// [retry].
  Future<void> play() async {
    if (_disposed) return;
    if (_switchPosition != null) {
      // Applied when the new quality is ready.
      _playIntent = true;
      return;
    }
    final engine = _engine;
    switch (_value.status) {
      case KitoPlayerStatus.error:
        return;
      case KitoPlayerStatus.idle:
        _playIntent = true;
        await initialize();
      case KitoPlayerStatus.loading:
        _playIntent = true;
      case KitoPlayerStatus.completed:
        _playIntent = true;
        if (engine != null && !engine.canSeekAfterEnd) {
          await _restartFromEnd(Duration.zero);
        } else {
          await engine?.seekTo(Duration.zero);
          await engine?.play();
        }
      case KitoPlayerStatus.ready ||
          KitoPlayerStatus.playing ||
          KitoPlayerStatus.paused ||
          KitoPlayerStatus.buffering:
        _playIntent = true;
        await engine?.play();
    }
  }

  /// Pauses playback. Before the video is loaded, cancels a pending start.
  Future<void> pause() async {
    if (_disposed) return;
    _playIntent = false;
    await _pendingEngine?.pause();
    await _engine?.pause();
  }

  /// Pauses when the video plays or is about to, plays otherwise.
  Future<void> togglePlay() {
    final playing = switch (_value.status) {
      KitoPlayerStatus.playing => true,
      KitoPlayerStatus.loading || KitoPlayerStatus.buffering => _playIntent,
      KitoPlayerStatus.idle ||
      KitoPlayerStatus.ready ||
      KitoPlayerStatus.paused ||
      KitoPlayerStatus.completed ||
      KitoPlayerStatus.error => false,
    };
    return playing ? pause() : play();
  }

  /// Moves playback to [position], kept between the start and the end of
  /// the video. Does nothing until the video is loaded.
  Future<void> seekTo(Duration position) async {
    final engine = _engine;
    if (_disposed || engine == null || !_value.isInitialized) return;
    final target = _clamp(position, _value.duration);
    _emit(KitoSeekEvent(from: _value.position, to: target));
    if (_switchPosition != null) {
      // The new engine starts there once loaded.
      _switchPosition = target;
      _setValue(_value.copyWith(position: target));
      return;
    }
    if (_value.status == KitoPlayerStatus.completed &&
        !engine.canSeekAfterEnd) {
      await _restartFromEnd(target);
      return;
    }
    await engine.seekTo(target);
  }

  /// Moves playback by [offset] from the current position, backwards when
  /// it is negative.
  Future<void> seekBy(Duration offset) => seekTo(_value.position + offset);

  /// Sets the playback speed, 1 being normal speed.
  ///
  /// The speed is kept when the video is loaded again. Throws an
  /// [ArgumentError] when [speed] is not positive.
  Future<void> setSpeed(double speed) async {
    if (speed <= 0) {
      throw ArgumentError.value(speed, 'speed', 'Must be greater than 0');
    }
    if (_disposed) return;
    _speed = speed;
    if (_value.isInitialized) await _engine?.setSpeed(speed);
  }

  /// Sets the volume of the player, from 0 (muted) to 1. Values outside
  /// this range are clamped.
  ///
  /// The volume is kept when the video is loaded again. This is the volume
  /// of the player, not the device volume.
  Future<void> setVolume(double volume) async {
    if (_disposed) return;
    _volume = volume.clamp(0, 1).toDouble();
    if (_value.isInitialized) await _engine?.setVolume(_volume);
  }

  /// Shows the player full screen. A `KitoPlayer` displaying this controller
  /// opens its full-screen page and turns the device to suit the video.
  void enterFullscreen() => _setFullscreen(fullscreen: true);

  /// Leaves full screen and restores the device orientation and system bars.
  void exitFullscreen() => _setFullscreen(fullscreen: false);

  /// Enters full screen, or leaves it.
  void toggleFullscreen() => _setFullscreen(fullscreen: !_value.isFullscreen);

  /// Makes the video fill the player, cropping its edges. Pinching out in
  /// full screen does the same.
  void zoomToFill() => _setZoomed(zoomed: true);

  /// Makes the whole video fit inside the player again. Leaving full screen
  /// does the same.
  void zoomToFit() => _setZoomed(zoomed: false);

  /// Switches to another version of the video from `source.qualities`, or
  /// back to the source's own URL with `null`.
  ///
  /// The position, the speed, the volume, the subtitles and whether the
  /// video plays are kept. The current version stays on screen, with the
  /// status [KitoPlayerStatus.buffering], until the new one is ready. If the
  /// new one fails to load, playback goes on in the current one and a
  /// [KitoErrorEvent] is sent.
  ///
  /// Before the video is loaded, or after an error, the choice applies to
  /// the next load.
  Future<void> setQuality(VideoQuality? quality) async {
    if (_disposed || quality == _quality) return;
    final from = _quality;
    _quality = quality;
    _setValue(_value.copyWith(quality: quality, clearQuality: quality == null));
    final current = _engine;
    if (current == null || _value.status == KitoPlayerStatus.error) return;
    if (_opening) {
      // The first load has not finished: start it over in this quality.
      _logger.log(() => 'Loading again in ${quality ?? 'Auto'}');
      _release(current);
      await (_initialization = _load());
      return;
    }
    _logger.log(() => 'Quality ${from ?? 'Auto'} -> ${quality ?? 'Auto'}');
    _emit(
      KitoQualityChangeEvent(
        position: _value.position,
        from: from,
        to: quality,
      ),
    );
    final error = await _switchEngine(_switchPosition ?? _value.position);
    if (error == null) return;
    _logger.log(() => 'Quality change failed: $error');
    _quality = _engineQuality;
    _emitFailure(error);
    _setValue(
      _value.copyWith(quality: _quality, clearQuality: _quality == null),
    );
    if (_playIntent) unawaited(current.play());
    _onEngineState();
  }

  /// Starts over from [position] once the video has ended, in a new engine:
  /// the current one cannot seek any more (see
  /// [PlayerEngine.canSeekAfterEnd]). If the video cannot be opened again,
  /// seeks the current engine all the same.
  Future<void> _restartFromEnd(Duration position) async {
    final current = _engine;
    if (current == null) return;
    _logger.log(() => 'Opening the video again at $position');
    final error = await _switchEngine(position);
    if (error == null) return;
    _logger.log(() => 'Opening again failed: $error');
    _emitFailure(error);
    await current.seekTo(position);
    if (_playIntent) await current.play();
    _onEngineState();
  }

  /// Loads [_playedSource] in a new engine, from [start] (or where the user
  /// seeks meanwhile), then puts it in place of [_engine] with the speed,
  /// the volume and the intent to play.
  ///
  /// Until then the current engine stays on screen, frozen, with the status
  /// [KitoPlayerStatus.buffering], and the controls act on the new one. A
  /// later switch supersedes this one. Returns the error of a failed load,
  /// with the current engine back in place; `null` otherwise.
  Future<Object?> _switchEngine(Duration start) async {
    final current = _engine!;
    final generation = ++_switchGeneration;
    final superseded = _pendingEngine;
    if (superseded != null) {
      _pendingEngine = null;
      unawaited(_disposeEngine(superseded));
    } else {
      // Freeze the current version: its pause must not clear the intent to
      // play, and its position must not move while the new one loads.
      current.state.removeListener(_onEngineState);
      unawaited(current.pause());
      if (_value.status != KitoPlayerStatus.buffering) {
        _bufferingWatch
          ..reset()
          ..start();
      }
      _setValue(
        _withCue(
          _value.copyWith(status: KitoPlayerStatus.buffering, position: start),
        ),
      );
    }
    _switchPosition = start;
    final next = _engineFactory();
    _pendingEngine = next;
    bool stillPending() =>
        !_disposed &&
        identical(next, _pendingEngine) &&
        generation == _switchGeneration;
    try {
      await next.open(_playedSource);
      if (!stillPending()) return null;
      final from = _switchPosition ?? Duration.zero;
      if (from > Duration.zero) {
        await next.seekTo(_clamp(from, next.state.value.duration));
      }
      if (_speed != 1) await next.setSpeed(_speed);
      if (_volume != 1) await next.setVolume(_volume);
      if (config.loop) await next.setLooping(looping: true);
      if (stillPending() && _playIntent) await next.play();
      if (!stillPending()) return null;
    } on Object catch (error) {
      if (!stillPending()) return null;
      _endSwitch();
      unawaited(_disposeEngine(next));
      current.state.addListener(_onEngineState);
      return error;
    }
    _endSwitch();
    _engine = next;
    _engineQuality = _quality;
    next.state.addListener(_onEngineState);
    unawaited(_disposeEngine(current));
    _onEngineState();
    return null;
  }

  void _emitFailure(Object error) => _emit(
    KitoErrorEvent(
      position: _value.position,
      error: error is KitoPlayerException
          ? error
          : KitoPlaybackException('$error', cause: error),
    ),
  );

  /// Shows the subtitle [track], usually one of `source.subtitles`, or turns
  /// subtitles off with `null`.
  ///
  /// The track loads in the background, then [KitoPlayerValue.subtitleCue]
  /// follows the position. If it fails to load, subtitles turn off and a
  /// [KitoErrorEvent] with a [KitoSubtitleException] is sent.
  Future<void> setSubtitle(SubtitleTrack? track) async {
    if (_disposed || track == _value.subtitle) return;
    final generation = ++_subtitleGeneration;
    _cues = const <SubtitleCue>[];
    _setValue(
      _value.copyWith(
        subtitle: track,
        clearSubtitle: track == null,
        clearSubtitleCue: true,
      ),
    );
    if (track == null) return;
    try {
      final cues = SubtitleCue.parse(await loadSubtitleText(track));
      if (_disposed || generation != _subtitleGeneration) return;
      _logger.log(() => 'Loaded ${cues.length} subtitles from $track');
      _cues = cues;
      _setValue(_withCue(_value));
    } on Object catch (error) {
      if (_disposed || generation != _subtitleGeneration) return;
      _logger.log(() => 'Subtitles failed: $error');
      _emit(
        KitoErrorEvent(
          position: _value.position,
          error: KitoSubtitleException('Cannot load $track', cause: error),
        ),
      );
      _setValue(_value.copyWith(clearSubtitle: true, clearSubtitleCue: true));
    }
  }

  /// Loads the video again after an error, at the last known position, and
  /// resumes playback if it was playing. Does nothing in any other status.
  Future<void> retry() {
    final previous = _engine;
    if (_disposed || previous == null) return Future<void>.value();
    if (_value.status != KitoPlayerStatus.error) return Future<void>.value();
    _logger.log(() => 'Retrying at $_lastPosition');
    _release(previous);
    // Without a known position (the first load failed), start as the first
    // load would: from `startAt` or the saved position.
    final resumeAt = _lastPosition > Duration.zero ? _lastPosition : null;
    return _initialization = _load(resumeAt: resumeAt);
  }

  /// Releases the engine and closes [events]. The position is saved first
  /// when a `positionStore` is set. The controller cannot be used afterwards.
  @override
  void dispose() {
    if (_disposed) return;
    if (_value.isInitialized && _value.status != KitoPlayerStatus.completed) {
      _savePosition(_value.position);
    }
    _disposed = true;
    _lifecycle?.dispose();
    _lifecycle = null;
    final engine = _engine;
    _engine = null;
    if (engine != null) _release(engine);
    final pending = _pendingEngine;
    _pendingEngine = null;
    if (pending != null) unawaited(_disposeEngine(pending));
    unawaited(_events.close());
    _logger.log(() => 'Disposed');
    super.dispose();
  }

  /// The version of [source] in the chosen quality.
  VideoSource get _playedSource {
    final quality = _quality;
    final source = this.source;
    if (quality == null || source is! NetworkVideoSource) return source;
    return NetworkVideoSource(
      quality.url,
      headers: source.headers,
      title: source.title,
      id: source.id,
    );
  }

  void _endSwitch() {
    _pendingEngine = null;
    _switchPosition = null;
  }

  KitoPlayerValue _withCue(KitoPlayerValue value) {
    final cue = SubtitleCue.at(_cues, value.position);
    return cue == null
        ? value.copyWith(clearSubtitleCue: true)
        : value.copyWith(subtitleCue: cue);
  }

  Future<void> _load({Duration? resumeAt}) async {
    final engine = _engineFactory();
    _engine = engine;
    _engineQuality = _quality;
    _error = null;
    _opening = true;
    engine.state.addListener(_onEngineState);
    _setValue(
      _value.copyWith(status: KitoPlayerStatus.loading, clearError: true),
    );
    final played = _playedSource;
    _logger.log(() => 'Loading $played');
    try {
      await engine.open(played);
      if (!_isCurrent(engine)) return;
      if (_speed != 1) await engine.setSpeed(_speed);
      if (_volume != 1) await engine.setVolume(_volume);
      if (config.loop) await engine.setLooping(looping: true);
      final start =
          resumeAt ?? config.startAt ?? await _readSavedPosition(engine);
      if (!_isCurrent(engine)) return;
      if (start != null && start > Duration.zero) {
        await engine.seekTo(_clamp(start, engine.state.value.duration));
      }
      // Still loading: the status goes straight to playing, without a
      // transient ready or paused that would clear the intent to play.
      if (_playIntent && _isCurrent(engine)) await engine.play();
    } on KitoPlayerException catch (error) {
      if (_isCurrent(engine)) _fail(error);
      return;
    } on Object catch (error) {
      if (_isCurrent(engine)) {
        _fail(KitoPlaybackException('$error', cause: error));
      }
      return;
    } finally {
      if (_isCurrent(engine)) _opening = false;
    }
    _logger.log(() => 'Loaded $source');
    _onEngineState();
  }

  void _setFullscreen({required bool fullscreen}) {
    if (_disposed || fullscreen == _value.isFullscreen) return;
    _logger.log(
      () => fullscreen ? 'Entering full screen' : 'Leaving full screen',
    );
    // Zooming only makes sense full screen: leaving it fits the video again.
    _setValue(
      _value.copyWith(
        isFullscreen: fullscreen,
        isZoomed: fullscreen && _value.isZoomed,
      ),
    );
  }

  void _setZoomed({required bool zoomed}) {
    if (_disposed || zoomed == _value.isZoomed) return;
    _logger.log(() => zoomed ? 'Zoomed to fill' : 'Zoomed to fit');
    _setValue(_value.copyWith(isZoomed: zoomed));
  }

  bool _isCurrent(PlayerEngine engine) =>
      !_disposed && identical(engine, _engine);

  void _release(PlayerEngine engine) {
    engine.state.removeListener(_onEngineState);
    unawaited(_disposeEngine(engine));
  }

  Future<void> _disposeEngine(PlayerEngine engine) async {
    try {
      await engine.dispose();
    } on Object catch (error) {
      _logger.log(() => 'Engine dispose failed: $error');
    }
  }

  void _fail(KitoPlayerException error) {
    _error ??= error;
    _opening = false;
    _onEngineState();
  }

  void _onEngineState() {
    final engine = _engine;
    if (_disposed || engine == null) return;
    final state = engine.state.value;
    _error ??= state.error;
    final previous = _value.status;
    final status = _statusFor(state);
    if (state.isInitialized && _error == null) _lastPosition = state.position;
    // While loading or after an error, keep the last known timeline.
    final current = state.isInitialized && _error == null;
    final next = _withCue(
      KitoPlayerValue(
        status: status,
        position: current ? state.position : _value.position,
        duration: current ? state.duration : _value.duration,
        buffered: current ? state.buffered : _value.buffered,
        speed: current ? state.speed : _value.speed,
        volume: current ? state.volume : _value.volume,
        size: current ? state.size : _value.size,
        error: _error,
        isFullscreen: _value.isFullscreen,
        isZoomed: _value.isZoomed,
        quality: _value.quality,
        subtitle: _value.subtitle,
      ),
    );
    if (next == _value) return;
    _value = next;
    // Side effects run before listeners hear about the change, so that a
    // listener driving the controller cannot interleave with them.
    if (status != previous) _onStatusChanged(previous, status);
    if (status == KitoPlayerStatus.playing) _saveIfMovedEnough();
    notifyListeners();
  }

  KitoPlayerStatus _statusFor(PlayerEngineState state) {
    if (_error != null) return KitoPlayerStatus.error;
    if (_opening || !state.isInitialized) return KitoPlayerStatus.loading;
    if (state.isCompleted) return KitoPlayerStatus.completed;
    if (state.isBuffering) return KitoPlayerStatus.buffering;
    if (state.isPlaying) return KitoPlayerStatus.playing;
    // Engines may report the end of a stall before playback restarts: a
    // stall only ends when playback goes on, or when the user pauses.
    if (_playIntent && _value.status == KitoPlayerStatus.buffering) {
      return KitoPlayerStatus.buffering;
    }
    return _hasStarted ? KitoPlayerStatus.paused : KitoPlayerStatus.ready;
  }

  void _onStatusChanged(KitoPlayerStatus previous, KitoPlayerStatus status) {
    _logger.log(() => 'Status ${previous.name} -> ${status.name}');
    if (previous == KitoPlayerStatus.buffering) {
      _bufferingWatch.stop();
      if (_inPlaySession) {
        _emit(
          KitoBufferingEvent(
            position: _value.position,
            duration: _bufferingWatch.elapsed,
          ),
        );
      }
    }
    switch (status) {
      case KitoPlayerStatus.playing:
        _hasStarted = true;
        _playIntent = true;
        if (!_inPlaySession) {
          _inPlaySession = true;
          _emit(
            KitoPlayEvent(position: _value.position, isFirstPlay: !_hasPlayed),
          );
          _hasPlayed = true;
        }
      case KitoPlayerStatus.buffering:
        _bufferingWatch
          ..reset()
          ..start();
      case KitoPlayerStatus.paused:
        _inPlaySession = false;
        _playIntent = false;
        _savePosition(_value.position);
      case KitoPlayerStatus.completed:
        _inPlaySession = false;
        _playIntent = false;
        _emit(KitoCompletedEvent(position: _value.position));
        _forgetPosition();
      case KitoPlayerStatus.error:
        _inPlaySession = false;
        final error = _error;
        if (error != null) {
          _logger.log(() => 'Error: $error');
          _emit(KitoErrorEvent(position: _lastPosition, error: error));
        }
      case KitoPlayerStatus.idle ||
          KitoPlayerStatus.loading ||
          KitoPlayerStatus.ready:
        _inPlaySession = false;
    }
  }

  Future<Duration?> _readSavedPosition(PlayerEngine engine) async {
    final store = positionStore;
    if (store == null) return null;
    try {
      final saved = await store.read(source.resumeKey);
      if (saved == null || saved <= Duration.zero) return null;
      final duration = engine.state.value.duration;
      if (duration > Duration.zero && saved >= duration) return null;
      _logger.log(() => 'Resuming at $saved');
      return saved;
    } on Object catch (error) {
      _logger.log(() => 'Position store read failed: $error');
      return null;
    }
  }

  void _saveIfMovedEnough() {
    if (positionStore == null) return;
    final moved = (_value.position - _lastSavedPosition).abs();
    if (moved >= config.positionSaveInterval) _savePosition(_value.position);
  }

  void _savePosition(Duration position) {
    final store = positionStore;
    if (store == null || !_hasStarted) return;
    _lastSavedPosition = position;
    final key = source.resumeKey;
    unawaited(_guardStore(() => store.write(key, position)));
  }

  void _forgetPosition() {
    final store = positionStore;
    if (store == null) return;
    _lastSavedPosition = Duration.zero;
    final key = source.resumeKey;
    unawaited(_guardStore(() => store.remove(key)));
  }

  Future<void> _guardStore(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      _logger.log(() => 'Position store failed: $error');
    }
  }

  Duration _clamp(Duration position, Duration duration) {
    if (position < Duration.zero) return Duration.zero;
    if (duration > Duration.zero && position > duration) return duration;
    return position;
  }

  void _emit(KitoPlayerEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  void _setValue(KitoPlayerValue value) {
    if (_disposed || value == _value) return;
    _value = value;
    notifyListeners();
  }
}
