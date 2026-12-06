import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:kito_player/src/core/kito_player_config.dart';
import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_system_controls.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_icons.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_drag.dart';
import 'package:kito_player/src/ui/kito_duration_format.dart';
import 'package:kito_player/src/ui/kito_player_scope.dart';
import 'package:kito_player/src/ui/seek_bar/kito_thumbnail.dart';
import 'package:material_ui/material_ui.dart';

/// Gestures on the video, YouTube style, each with its visual feedback:
///
/// * double tap on the left or right half: −/+ `seekStep`, with a ripple on
///   that side; every tap within `doubleTapWindow` adds a step (20 s,
///   30 s…);
/// * long press during playback: `longPressSpeed` until the finger lifts,
///   with a `2x` pill at the top;
/// * horizontal swipe: moves playback, previewing the target time;
/// * vertical swipe on the left third: brightness, on the right third:
///   volume, with a gauge. Full screen only, unless
///   `volumeBrightnessInline`;
/// * other vertical swipes: up enters full screen, down leaves it;
/// * pinch in full screen: the video fills the screen, or fits it again.
///
/// A single tap calls [onTap], once it is clear that no double tap
/// follows. The settings come from the controller's `KitoPlayerConfig`, the
/// looks from `KitoPlayerTheme`, the texts from `KitoPlayerStrings`, and
/// the brightness, volume and haptic feedback from the `KitoSystemControls`
/// of the nearest `KitoPlayerScope`. The brightness goes back to the system
/// setting when the layer goes away, as when full screen closes.
///
/// The layer takes every touch in its area: put buttons above it. It also
/// takes every drag that starts there, in any direction, before a
/// scrollable around it can: in a `PageView` of players, turn
/// `KitoPlayerConfig.enableGestures` off, or the pages will not move from
/// the video. `KitoControls` includes one; add it under your own controls:
///
/// ```dart
/// Stack(
///   fit: StackFit.expand,
///   children: [
///     KitoVideoView(controller: controller),
///     KitoGestureLayer(controller: controller, onTap: toggleMyControls),
///     MyControls(controller: controller),
///   ],
/// );
/// ```
class KitoGestureLayer extends StatefulWidget {
  /// Creates the gestures that drive [controller].
  const new({
    required this.controller,
    this.onTap,
    this.onGestureStart,
    this.thumbnailBuilder,
    super.key,
  });

  /// The controller the gestures drive.
  final KitoPlayerController controller;

  /// Builds the preview image of the seek swipe; without it, the source's
  /// `thumbnails` sprite is used, if any.
  final KitoThumbnailBuilder? thumbnailBuilder;

  /// Called on a single tap, once no double tap can follow.
  final VoidCallback? onTap;

  /// Called when a gesture starts that shows its own feedback: a double
  /// tap, a long press, a swipe or a pinch. `KitoControls` hides its
  /// buttons then.
  final VoidCallback? onGestureStart;

  @override
  State<KitoGestureLayer> createState() => _KitoGestureLayerState();
}

enum _Side { backward, forward }

enum _Drag { ignored, seek, brightness, volume, swipe, pinch }

class _KitoGestureLayerState extends State<KitoGestureLayer>
    with TickerProviderStateMixin {
  late final AnimationController _chevrons = AnimationController(vsync: this);
  late final AnimationController _ripple = AnimationController(vsync: this);
  late KitoSystemControls _system;

  // Where the first finger went down, and how many fingers are down.
  Offset _down = Offset.zero;
  int _pointers = 0;

  // A swipe or pinch ended while fingers stayed down, as when one finger of
  // a pinch lifts: the others do nothing more until they all lift.
  bool _finished = false;

  // Double taps.
  Timer? _tapTimer;
  _Side? _tapSide;
  Timer? _seekTimer;
  _Side? _seekSide;
  int _seekSteps = 0;
  Offset _rippleCenter = Offset.zero;

  // Long press.
  double? _speedBeforeBoost;

  // Swipes and pinch.
  _Drag? _drag;
  Offset _anchor = Offset.zero;
  Duration _seekFrom = Duration.zero;
  Duration? _seekTarget;
  double? _levelStart;
  double? _level;
  double _swipe = 0;
  double _scale = 1;
  bool _brightnessChanged = false;

  // Short message, such as the zoom mode.
  String? _toast;
  Timer? _toastTimer;

  KitoPlayerController get _controller => widget.controller;
  KitoPlayerConfig get _config => _controller.config;
  Size get _size => context.size ?? Size.zero;

  bool get _active => _config.enableGestures && _controller.value.isInitialized;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _system = KitoPlayerScope.systemControlsOf(context);
    final fade = KitoPlayerTheme.of(context).fadeDuration;
    // The three chevrons light up in turn, one fade each; the ripple spreads
    // over two.
    _chevrons.duration = fade * 3;
    _ripple.duration = fade * 2;
  }

  @override
  void didUpdateWidget(KitoGestureLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final speed = _speedBeforeBoost;
    if (speed != null && !identical(oldWidget.controller, _controller)) {
      _speedBeforeBoost = null;
      unawaited(oldWidget.controller.setSpeed(speed));
    }
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
    _seekTimer?.cancel();
    _toastTimer?.cancel();
    _chevrons.dispose();
    _ripple.dispose();
    final speed = _speedBeforeBoost;
    if (speed != null) unawaited(_controller.setSpeed(speed));
    if (_brightnessChanged) unawaited(_system.resetBrightness());
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_pointers == 0) {
      _down = event.localPosition;
      _finished = false;
    }
    _pointers++;
  }

  void _onPointerEnd(PointerEvent event) {
    if (_pointers > 0) _pointers--;
  }

  // ---------------------------------------------------------------- Taps

  void _onTapUp(TapUpDetails details) {
    if (!_active) {
      widget.onTap?.call();
      return;
    }
    final position = details.localPosition;
    final side = position.dx < _size.width / 2 ? _Side.backward : _Side.forward;
    if (_seekSide != null) {
      // Right after a double tap, every tap seeks again.
      _seek(side, position);
      return;
    }
    final pending = _tapTimer;
    _tapTimer = null;
    if (pending != null) {
      pending.cancel();
      if (_tapSide == side) {
        widget.onGestureStart?.call();
        _seek(side, position);
        return;
      }
      // A tap on the other half: the first one was a single tap.
      widget.onTap?.call();
    }
    _tapSide = side;
    _tapTimer = Timer(kDoubleTapTimeout, () {
      _tapTimer = null;
      widget.onTap?.call();
    });
  }

  void _seek(_Side side, Offset position) {
    final forward = side == _Side.forward;
    if (_seekSide != side) _seekSteps = 0;
    _seekSteps++;
    final step = _config.seekStep;
    unawaited(_controller.seekBy(forward ? step : -step));
    _seekTimer?.cancel();
    _seekTimer = Timer(_config.doubleTapWindow, _endSeek);
    if (!_chevrons.isAnimating) _chevrons.repeat();
    _ripple.forward(from: 0);
    setState(() {
      _seekSide = side;
      // The ripple spreads from the finger, within the half it paints.
      _rippleCenter = forward
          ? position - Offset(_size.width / 2, 0)
          : position;
    });
  }

  void _endSeek() {
    _seekTimer = null;
    _chevrons.stop();
    setState(() => _seekSide = null);
  }

  // ---------------------------------------------------------- Long press

  void _onLongPressStart(LongPressStartDetails details) {
    final value = _controller.value;
    if (!_active || !value.isPlaying) return;
    widget.onGestureStart?.call();
    setState(() => _speedBeforeBoost = value.speed);
    unawaited(_controller.setSpeed(_config.longPressSpeed));
    unawaited(_system.hapticFeedback());
  }

  void _onLongPressEnd(LongPressEndDetails details) => _endBoost();

  void _endBoost() {
    final speed = _speedBeforeBoost;
    if (speed == null) return;
    setState(() => _speedBeforeBoost = null);
    unawaited(_controller.setSpeed(speed));
  }

  // ---------------------------------------------------- Swipes and pinch

  void _onScaleStart(ScaleStartDetails details) {
    _drag = _finished ? _Drag.ignored : null;
    _scale = 1;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (!_active) return;
    final drag = _drag ??= _classify(details);
    final moved = details.localFocalPoint - _anchor;
    switch (drag) {
      case _Drag.ignored:
        break;
      case _Drag.pinch:
        _scale = details.scale;
      case _Drag.seek:
        setState(() => _seekTarget = _targetFor(moved.dx));
      case _Drag.brightness || _Drag.volume:
        _updateLevel(drag, moved.dy);
      case _Drag.swipe:
        _swipe = moved.dy;
        if (_controller.value.isFullscreen) {
          KitoFullscreenDrag.maybeOf(context)?.update(_swipe > 0 ? _swipe : 0);
        }
    }
  }

  /// Picks the gesture from its first movement. The recognizer reports a
  /// swipe once the finger has moved `dragStartDistance`: the direction is
  /// measured from where the finger went down.
  _Drag _classify(ScaleUpdateDetails details) {
    final value = _controller.value;
    _anchor = details.localFocalPoint;
    if (details.pointerCount > 1) {
      return value.isFullscreen && _config.pinchToZoom
          ? _begin(_Drag.pinch)
          : _Drag.ignored;
    }
    final moved = details.localFocalPoint - _down;
    if (moved.dx.abs() > moved.dy.abs()) {
      _seekFrom = value.position;
      return _begin(_Drag.seek);
    }
    final width = _size.width;
    final levels = value.isFullscreen || _config.volumeBrightnessInline;
    if (levels && _down.dx < width / 3) return _beginLevel(_Drag.brightness);
    if (levels && _down.dx > width * 2 / 3) return _beginLevel(_Drag.volume);
    return _config.swipeToToggleFullscreen
        ? _begin(_Drag.swipe)
        : _Drag.ignored;
  }

  _Drag _begin(_Drag drag) {
    widget.onGestureStart?.call();
    return drag;
  }

  _Drag _beginLevel(_Drag drag) {
    _levelStart = null;
    final level = drag == _Drag.brightness
        ? _system.brightness()
        : _system.volume();
    unawaited(
      level.then((start) {
        // The swipe may have ended before the platform answered.
        if (!mounted || _drag != drag) return;
        setState(() {
          _levelStart = start;
          _level = start;
        });
      }),
    );
    return _begin(drag);
  }

  Duration _targetFor(double dx) {
    final width = _size.width;
    final share = width > 0 ? dx / width : 0.0;
    final target = _seekFrom + _config.dragSeekRange * share;
    final duration = _controller.value.duration;
    if (target < Duration.zero) return Duration.zero;
    if (duration > Duration.zero && target > duration) return duration;
    return target;
  }

  void _updateLevel(_Drag drag, double dy) {
    final start = _levelStart;
    final height = _size.height;
    if (start == null || height <= 0) return;
    // A swipe over the whole height goes from 0 to 1.
    final level = (start - dy / height).clamp(0.0, 1.0);
    if (level == _level) return;
    setState(() => _level = level);
    if (drag == _Drag.brightness) {
      _brightnessChanged = true;
      unawaited(_system.setBrightness(level));
    } else {
      unawaited(_system.setVolume(level));
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    final drag = _drag;
    _drag = null;
    // The listener above counts lifted fingers before the recognizer ends.
    _finished = _pointers > 0;
    switch (drag) {
      case null || _Drag.ignored:
        break;
      case _Drag.pinch:
        _endPinch();
      case _Drag.seek:
        final target = _seekTarget;
        if (target != null) unawaited(_controller.seekTo(target));
        setState(() => _seekTarget = null);
      case _Drag.brightness || _Drag.volume:
        setState(() {
          _levelStart = null;
          _level = null;
        });
      case _Drag.swipe:
        _endSwipe();
    }
  }

  void _endPinch() {
    final strings = KitoPlayerStrings.of(context);
    final zoomed = _controller.value.isZoomed;
    if (_scale > 1 && !zoomed) {
      _controller.zoomToFill();
      _showToast(strings.zoomToFill);
    } else if (_scale < 1 && zoomed) {
      _controller.zoomToFit();
      _showToast(strings.zoomToFit);
    }
  }

  void _endSwipe() {
    final swipe = _swipe;
    _swipe = 0;
    final threshold = _size.height * _config.swipeFullscreenThreshold;
    if (_controller.value.isFullscreen) {
      final close = swipe > threshold;
      final page = KitoFullscreenDrag.maybeOf(context);
      if (page != null) {
        page.end(close: close);
      } else if (close) {
        _controller.exitFullscreen();
      }
    } else if (swipe < -threshold) {
      _controller.enterFullscreen();
    }
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    _toastTimer = Timer(KitoPlayerTheme.of(context).toastDuration, () {
      _toastTimer = null;
      setState(() => _toast = null);
    });
    setState(() => _toast = message);
  }

  // --------------------------------------------------------------- Build

  Map<Type, GestureRecognizerFactory> _gestures(BuildContext context) {
    final settings = MediaQuery.maybeGestureSettingsOf(context);
    return {
      TapGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
            () => TapGestureRecognizer(debugOwner: this),
            (recognizer) => recognizer
              ..onTapUp = _onTapUp
              ..gestureSettings = settings,
          ),
      if (_config.enableGestures) ...{
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(debugOwner: this),
              (recognizer) => recognizer
                ..onLongPressStart = _onLongPressStart
                ..onLongPressEnd = _onLongPressEnd
                ..onLongPressCancel = _endBoost
                ..gestureSettings = settings,
            ),
        ScaleGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<ScaleGestureRecognizer>(
              () => ScaleGestureRecognizer(debugOwner: this),
              (recognizer) => recognizer
                ..onStart = _onScaleStart
                ..onUpdate = _onScaleUpdate
                ..onEnd = _onScaleEnd
                // A swipe starts after twice the touch slop.
                ..gestureSettings = DeviceGestureSettings(
                  touchSlop: _config.dragStartDistance / 2,
                ),
            ),
      },
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final strings = KitoPlayerStrings.of(context);
    final seekSide = _seekSide;
    final boost = _speedBeforeBoost == null ? null : _config.longPressSpeed;
    final drag = _drag;
    final level = _level;
    final seekTarget = _seekTarget;
    final toast = _toast;
    final top = EdgeInsets.only(top: theme.spacing);
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerEnd,
      onPointerCancel: _onPointerEnd,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: _gestures(context),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _fade(
              theme,
              seekSide == null
                  ? null
                  : _SeekRipple(
                      key: ValueKey(seekSide),
                      forward: seekSide == _Side.forward,
                      center: _rippleCenter,
                      label: strings.seekSeconds(
                        _seekSteps *
                            _config.seekStep.inSeconds *
                            (seekSide == _Side.forward ? 1 : -1),
                      ),
                      chevrons: _chevrons,
                      ripple: _ripple,
                      theme: theme,
                    ),
            ),
            SafeArea(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _fade(
                    theme,
                    boost == null
                        ? null
                        : Align(
                            alignment: Alignment.topCenter,
                            child: Padding(
                              padding: top,
                              child: _Pill(
                                theme: theme,
                                children: [
                                  Text(
                                    strings.speedValue(boost),
                                    style: theme.gestureLabelStyle,
                                  ),
                                  Icon(
                                    theme.icons.speedBoost,
                                    color: theme.iconColor,
                                    size: theme.iconSize,
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                  _fade(
                    theme,
                    level == null
                        ? null
                        : Align(
                            key: ValueKey(drag),
                            alignment: drag == _Drag.brightness
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            child: _Gauge(
                              level: level,
                              icon: drag == _Drag.brightness
                                  ? _brightnessIcon(theme.icons, level)
                                  : _volumeIcon(theme.icons, level),
                              theme: theme,
                            ),
                          ),
                  ),
                  _fade(
                    theme,
                    seekTarget == null
                        ? null
                        : Center(
                            child: _SeekPreview(
                              target: seekTarget,
                              delta: seekTarget - _seekFrom,
                              withHours: _controller.value.duration.inHours > 0,
                              theme: theme,
                              thumbnail:
                                  KitoThumbnail.isAvailable(
                                    _controller,
                                    widget.thumbnailBuilder,
                                  )
                                  ? KitoThumbnail(
                                      controller: _controller,
                                      position: seekTarget,
                                      builder: widget.thumbnailBuilder,
                                    )
                                  : null,
                            ),
                          ),
                  ),
                  _fade(
                    theme,
                    toast == null
                        ? null
                        : Align(
                            key: ValueKey(toast),
                            alignment: Alignment.topCenter,
                            child: Padding(
                              padding: top,
                              child: _Pill(
                                theme: theme,
                                children: [
                                  Text(toast, style: theme.gestureLabelStyle),
                                ],
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Fades [child] in, and out once it becomes null.
  static Widget _fade(KitoPlayerTheme theme, Widget? child) =>
      _Fade(theme: theme, child: child);

  static IconData _brightnessIcon(KitoIcons icons, double level) =>
      switch (level) {
        < 1 / 3 => icons.brightnessLow,
        < 2 / 3 => icons.brightnessMedium,
        _ => icons.brightnessHigh,
      };

  static IconData _volumeIcon(KitoIcons icons, double level) => switch (level) {
    <= 0 => icons.volumeOff,
    < 0.5 => icons.volumeDown,
    _ => icons.volumeUp,
  };
}

/// One feedback slot: fades [child] in, and keeps the last one while it fades
/// out once [child] becomes null.
///
/// Unlike an `AnimatedSwitcher`, it never holds two children: a gesture that
/// starts again during the fade out takes the slot over at once.
class _Fade extends StatefulWidget {
  const new({required this.theme, required this.child});

  final KitoPlayerTheme theme;
  final Widget? child;

  @override
  State<_Fade> createState() => _FadeState();
}

class _FadeState extends State<_Fade> with SingleTickerProviderStateMixin {
  late final AnimationController _opacity = AnimationController(vsync: this)
    ..addStatusListener(_onStatus);
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _opacity,
    curve: widget.theme.curve,
  );
  Widget? _shown;

  @override
  void initState() {
    super.initState();
    _show(widget.child);
  }

  @override
  void didUpdateWidget(_Fade oldWidget) {
    super.didUpdateWidget(oldWidget);
    _curved.curve = widget.theme.curve;
    _show(widget.child);
  }

  @override
  void dispose() {
    _curved.dispose();
    _opacity.dispose();
    super.dispose();
  }

  void _show(Widget? child) {
    _opacity.duration = widget.theme.fadeDuration;
    if (child != null) {
      _shown = child;
      if (!_opacity.isForwardOrCompleted) _opacity.forward();
    } else if (_opacity.isForwardOrCompleted) {
      _opacity.reverse();
    }
  }

  void _onStatus(AnimationStatus status) {
    // Faded out: drop the child, so that nothing hidden stays in the tree.
    if (status.isDismissed && _shown != null) setState(() => _shown = null);
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    return FadeTransition(opacity: _curved, child: shown);
  }
}

/// Half-oval ripple on the side of a double tap: three chevrons light up in
/// turn above the time skipped, and a circle spreads from the finger.
class _SeekRipple extends StatelessWidget {
  const new({
    required this.forward,
    required this.center,
    required this.label,
    required this.chevrons,
    required this.ripple,
    required this.theme,
    super.key,
  });

  final bool forward;
  final Offset center;
  final String label;
  final Animation<double> chevrons;
  final Animation<double> ripple;
  final KitoPlayerTheme theme;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: forward ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: 0.5,
        heightFactor: 1,
        // The oval overflows the player above and below, for a gentle
        // curve: the rectangle keeps the ripple inside the player.
        child: ClipRect(
          child: ClipPath(
            clipper: _HalfOvalClipper(forward: forward),
            child: ColoredBox(
              color: theme.rippleColor,
              child: CustomPaint(
                painter: _RipplePainter(
                  center: center,
                  progress: ripple,
                  color: theme.rippleColor,
                  curve: theme.curve,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: theme.spacing / 2,
                    children: [
                      _Chevrons(
                        forward: forward,
                        cycle: chevrons,
                        theme: theme,
                      ),
                      Text(label, style: theme.gestureLabelStyle),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three arrows pointing the way of the seek, brightest in turn.
class _Chevrons extends AnimatedWidget {
  const new({
    required this.forward,
    required Animation<double> cycle,
    required this.theme,
  }) : super(listenable: cycle);

  final bool forward;
  final KitoPlayerTheme theme;

  @override
  Widget build(BuildContext context) {
    final cycle = (listenable as Animation<double>).value;
    final color = theme.iconColor;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Transform.flip(
            flipX: !forward,
            child: Icon(
              theme.icons.seekChevron,
              size: theme.iconSize,
              color: color.withValues(
                alpha: color.a * _strength(forward ? i : 2 - i, cycle),
              ),
            ),
          ),
      ],
    );
  }

  /// Each arrow is brightest a third of a cycle after the previous one,
  /// then dims.
  static double _strength(int index, double cycle) {
    final phase = (cycle - index / 3) % 1;
    return 1 - phase * 0.7;
  }
}

/// Clips a half of the video to an oval bulging toward the center.
class _HalfOvalClipper extends CustomClipper<Path> {
  const new({required this.forward});

  final bool forward;

  @override
  Path getClip(Size size) {
    // Twice as wide as the half and overflowing above and below, so that
    // the edge curves gently.
    final overflow = size.height / 4;
    final left = forward ? 0.0 : -size.width;
    return Path()..addOval(
      Rect.fromLTWH(
        left,
        -overflow,
        size.width * 2,
        size.height + overflow * 2,
      ),
    );
  }

  @override
  bool shouldReclip(_HalfOvalClipper oldClipper) =>
      oldClipper.forward != forward;
}

/// A circle spreading from [center] while [progress] runs, fading out.
class _RipplePainter extends CustomPainter {
  new({
    required this.center,
    required this.progress,
    required this.color,
    required this.curve,
  }) : super(repaint: progress);

  final Offset center;
  final Animation<double> progress;
  final Color color;
  final Curve curve;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    canvas.drawCircle(
      center,
      size.longestSide * curve.transform(t),
      Paint()..color = color.withValues(alpha: color.a * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_RipplePainter oldDelegate) =>
      oldDelegate.center != center ||
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.curve != curve;
}

/// Rounded label over the video: the long-press speed, or a short message.
class _Pill extends StatelessWidget {
  const new({required this.theme, required this.children});

  final KitoPlayerTheme theme;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: theme.centerButtonColor,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: theme.buttonPadding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: theme.spacing / 2,
          children: children,
        ),
      ),
    );
  }
}

/// Vertical gauge of the brightness or the volume.
class _Gauge extends StatelessWidget {
  const new({required this.level, required this.icon, required this.theme});

  final double level;
  final IconData icon;
  final KitoPlayerTheme theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: theme.spacing * 2),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: theme.centerButtonColor,
          shape: const StadiumBorder(),
        ),
        child: Padding(
          padding: theme.buttonPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: theme.spacing,
            children: [
              Icon(icon, color: theme.iconColor, size: theme.iconSize),
              SizedBox(
                width: theme.gaugeThickness,
                height: theme.gaugeLength,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: theme.trackColor),
                    FractionallySizedBox(
                      alignment: Alignment.bottomCenter,
                      heightFactor: level,
                      child: ColoredBox(color: theme.iconColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Preview of a horizontal swipe: image when available, target time, and
/// distance, `1:23` over `+0:45`.
class _SeekPreview extends StatelessWidget {
  const new({
    required this.target,
    required this.delta,
    required this.withHours,
    required this.theme,
    this.thumbnail,
  });

  final Duration target;
  final Duration delta;
  final bool withHours;
  final KitoPlayerTheme theme;
  final Widget? thumbnail;

  @override
  Widget build(BuildContext context) {
    final sign = delta.isNegative ? '−' : '+';
    final thumbnail = this.thumbnail;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.centerButtonColor,
        borderRadius: BorderRadius.circular(theme.spacing),
      ),
      child: Padding(
        padding: theme.buttonPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: theme.spacing / 4,
          children: [
            ?thumbnail,
            Text(
              formatKitoDuration(target, withHours: withHours),
              style: theme.titleTextStyle,
            ),
            Text(
              '$sign${formatKitoDuration(delta.abs())}',
              style: theme.gestureLabelStyle,
            ),
          ],
        ),
      ),
    );
  }
}
