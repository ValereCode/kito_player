import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_duration_format.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:material_ui/material_ui.dart';

/// Progress bar of the YouTube kind: a thin track that thickens under the
/// finger, the loaded part in a lighter shade, and a round thumb that grows
/// while dragged.
///
/// While the thumb is dragged, the bar follows the finger; playback only
/// moves when it is released. A tap moves playback to the tapped point.
///
/// ```dart
/// KitoSeekBar(controller: controller);
/// ```
class KitoSeekBar extends StatefulWidget {
  /// Creates the progress bar of [controller]'s video.
  const new({
    required this.controller,
    this.onDragStart,
    this.onDragEnd,
    super.key,
  });

  /// The controller whose progress is shown and moved.
  final KitoPlayerController controller;

  /// Called when the user starts dragging the thumb.
  final VoidCallback? onDragStart;

  /// Called when the user lets go of the thumb.
  final VoidCallback? onDragEnd;

  @override
  State<KitoSeekBar> createState() => _KitoSeekBarState();
}

class _KitoSeekBarState extends State<KitoSeekBar> {
  double? _dragFraction;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final strings = KitoPlayerStrings.of(context);
    final step = widget.controller.config.seekStep;
    return KitoValueSelector<KitoPlayerValue, (Duration, Duration, Duration)>(
      listenable: widget.controller,
      selector: (value) => (value.position, value.buffered, value.duration),
      builder: (context, timeline) {
        final (position, buffered, duration) = timeline;
        return Semantics(
          slider: true,
          label: strings.seekBar,
          value: formatKitoDuration(position),
          increasedValue: formatKitoDuration(position + step),
          decreasedValue: formatKitoDuration(position - step),
          onIncrease: () => unawaited(widget.controller.seekBy(step)),
          onDecrease: () => unawaited(widget.controller.seekBy(-step)),
          child: LayoutBuilder(
            builder: (context, constraints) {
              double fractionAt(Offset point) {
                final inset = theme.thumbRadiusActive;
                final width = constraints.maxWidth - 2 * inset;
                if (width <= 0) return 0;
                return ((point.dx - inset) / width).clamp(0, 1).toDouble();
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) =>
                    _seek(fractionAt(details.localPosition), duration),
                onHorizontalDragStart: (details) {
                  setState(
                    () => _dragFraction = fractionAt(details.localPosition),
                  );
                  widget.onDragStart?.call();
                },
                onHorizontalDragUpdate: (details) => setState(
                  () => _dragFraction = fractionAt(details.localPosition),
                ),
                onHorizontalDragEnd: (_) => _endDrag(duration, seek: true),
                onHorizontalDragCancel: () => _endDrag(duration, seek: false),
                child: SizedBox(
                  height: kMinInteractiveDimension,
                  width: double.infinity,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: _dragFraction == null ? 0 : 1),
                    duration: theme.fadeDuration,
                    curve: theme.curve,
                    builder: (context, active, _) => CustomPaint(
                      painter: _SeekBarPainter(
                        progress:
                            _dragFraction ??
                            progressFraction(position, duration),
                        buffered: progressFraction(buffered, duration),
                        active: active,
                        theme: theme,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _seek(double fraction, Duration duration) =>
      unawaited(widget.controller.seekTo(duration * fraction));

  void _endDrag(Duration duration, {required bool seek}) {
    final fraction = _dragFraction;
    if (fraction == null) return;
    if (seek) _seek(fraction, duration);
    setState(() => _dragFraction = null);
    widget.onDragEnd?.call();
  }
}

class _SeekBarPainter extends CustomPainter {
  new({
    required this.progress,
    required this.buffered,
    required this.active,
    required this.theme,
  });

  final double progress;
  final double buffered;

  /// 0 at rest, 1 while dragged.
  final double active;
  final KitoPlayerTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = theme.thumbRadiusActive;
    final width = size.width - 2 * inset;
    if (width <= 0) return;
    final height = _blend(theme.trackHeight, theme.trackHeightActive);
    final centerY = size.height / 2;
    final top = centerY - height / 2;
    final radius = Radius.circular(height / 2);
    RRect bar(double fraction) => RRect.fromLTRBR(
      inset,
      top,
      inset + width * fraction,
      top + height,
      radius,
    );

    canvas
      ..drawRRect(bar(1), Paint()..color = theme.trackColor)
      ..drawRRect(bar(buffered), Paint()..color = theme.bufferColor)
      ..drawRRect(bar(progress), Paint()..color = theme.accent)
      ..drawCircle(
        Offset(inset + width * progress, centerY),
        _blend(theme.thumbRadius, theme.thumbRadiusActive),
        Paint()..color = theme.accent,
      );
  }

  double _blend(double rest, double dragged) =>
      rest + (dragged - rest) * active;

  @override
  bool shouldRepaint(_SeekBarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.buffered != buffered ||
      oldDelegate.active != active ||
      oldDelegate.theme != theme;
}
