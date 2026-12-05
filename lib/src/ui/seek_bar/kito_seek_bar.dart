import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:kito_player/src/core/chapter.dart';
import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/core/video_source.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_duration_format.dart';
import 'package:kito_player/src/ui/kito_pixel_steps.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:kito_player/src/ui/seek_bar/kito_thumbnail.dart';
import 'package:material_ui/material_ui.dart';

/// Progress bar of the YouTube kind: a thin track that thickens under the
/// finger, the loaded part in a lighter shade, and a round thumb that grows
/// while dragged.
///
/// While the thumb is dragged, the bar follows the finger and a bubble above
/// it previews the target: image (see [thumbnailBuilder]), time and chapter.
/// Playback only moves when the finger lifts. A tap moves playback to the
/// tapped point. With chapters, the track splits into segments.
///
/// During playback it rebuilds only when the bar moves by a device pixel,
/// and once a second for its spoken value; it paints in its own layer.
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
    this.thumbnailBuilder,
    super.key,
  });

  /// The controller whose progress is shown and moved.
  final KitoPlayerController controller;

  /// Called when the user starts dragging the thumb.
  final VoidCallback? onDragStart;

  /// Called when the user lets go of the thumb.
  final VoidCallback? onDragEnd;

  /// Builds the preview above the finger; without it, the source's
  /// `thumbnails` sprite is used, if any.
  final KitoThumbnailBuilder? thumbnailBuilder;

  @override
  State<KitoSeekBar> createState() => _KitoSeekBarState();
}

class _KitoSeekBarState extends State<KitoSeekBar> {
  double? _dragFraction;
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precacheSprite();
  }

  /// Loads the sprite ahead, so that the first drag previews at once.
  void _precacheSprite() {
    final source = widget.controller.source;
    final sprite = source.thumbnails;
    if (_precached || sprite == null || widget.thumbnailBuilder != null) {
      return;
    }
    _precached = true;
    final headers = source is NetworkVideoSource
        ? source.headers
        : const <String, String>{};
    unawaited(
      precacheImage(
        sprite.image(headers: headers),
        context,
        // Without a sprite, the bubble shows the time alone.
        onError: (_, _) {},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final strings = KitoPlayerStrings.of(context);
    final controller = widget.controller;
    final step = controller.config.seekStep;
    final chapters = controller.source.chapters;
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final inset = theme.thumbRadiusActive;
          final width = constraints.maxWidth - 2 * inset;
          final steps = kitoPixelSteps(context, width);
          double fractionAt(Offset point) {
            if (width <= 0) return 0;
            return ((point.dx - inset) / width).clamp(0, 1).toDouble();
          }

          return KitoValueSelector<KitoPlayerValue, (int, int, Duration, int)>(
            listenable: controller,
            // Rebuilds when the bar moves by a device pixel, when the length
            // changes, and once a second for the slider's spoken value.
            selector: (value) => (
              (progressFraction(value.position, value.duration) * steps)
                  .round(),
              (progressFraction(value.buffered, value.duration) * steps)
                  .round(),
              value.duration,
              value.position.inSeconds,
            ),
            builder: (context, _) {
              final KitoPlayerValue(:position, :buffered, :duration) =
                  controller.value;
              final dragFraction = _dragFraction;
              return Semantics(
                slider: true,
                label: strings.seekBar,
                value: formatKitoDuration(position),
                increasedValue: formatKitoDuration(position + step),
                decreasedValue: formatKitoDuration(position - step),
                onIncrease: () => unawaited(controller.seekBy(step)),
                onDecrease: () => unawaited(controller.seekBy(-step)),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) =>
                          _seek(fractionAt(details.localPosition), duration),
                      onHorizontalDragStart: (details) {
                        setState(
                          () =>
                              _dragFraction = fractionAt(details.localPosition),
                        );
                        widget.onDragStart?.call();
                      },
                      onHorizontalDragUpdate: (details) => setState(
                        () => _dragFraction = fractionAt(details.localPosition),
                      ),
                      onHorizontalDragEnd: (_) =>
                          _endDrag(duration, seek: true),
                      onHorizontalDragCancel: () =>
                          _endDrag(duration, seek: false),
                      child: SizedBox(
                        height: kMinInteractiveDimension,
                        width: double.infinity,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            end: dragFraction == null ? 0 : 1,
                          ),
                          duration: theme.fadeDuration,
                          curve: theme.curve,
                          builder: (context, active, _) => CustomPaint(
                            painter: _SeekBarPainter(
                              progress:
                                  dragFraction ??
                                  progressFraction(position, duration),
                              buffered: progressFraction(buffered, duration),
                              chapters: [
                                for (final chapter in chapters)
                                  progressFraction(chapter.start, duration),
                              ],
                              active: active,
                              theme: theme,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (dragFraction != null)
                      _bubble(
                        target: duration * dragFraction,
                        withHours: duration.inHours > 0,
                        centerX: inset + width * dragFraction,
                        barWidth: constraints.maxWidth,
                        theme: theme,
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Preview of the target above the finger, kept within the bar's width.
  Widget _bubble({
    required Duration target,
    required bool withHours,
    required double centerX,
    required double barWidth,
    required KitoPlayerTheme theme,
  }) {
    final controller = widget.controller;
    final bubbleWidth = theme.thumbnailWidth;
    final chapter = Chapter.at(controller.source.chapters, target);
    return Positioned(
      left: (centerX - bubbleWidth / 2).clamp(
        0,
        math.max(0, barWidth - bubbleWidth),
      ),
      width: bubbleWidth,
      bottom: kMinInteractiveDimension / 2 + theme.thumbRadiusActive,
      child: IgnorePointer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: theme.spacing / 4,
          children: [
            if (KitoThumbnail.isAvailable(controller, widget.thumbnailBuilder))
              KitoThumbnail(
                controller: controller,
                position: target,
                builder: widget.thumbnailBuilder,
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.centerButtonColor,
                borderRadius: BorderRadius.circular(theme.thumbnailRadius),
              ),
              child: Padding(
                padding: theme.subtitlePadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (chapter != null)
                      Text(
                        chapter.title,
                        style: theme.timeTextStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    Text(
                      formatKitoDuration(target, withHours: withHours),
                      style: theme.timeTextStyle,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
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
    required this.chapters,
    required this.active,
    required this.theme,
  });

  final double progress;
  final double buffered;

  /// Where chapters start, as shares of the video.
  final List<double> chapters;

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
    // One segment per chapter, apart by the chapter gap.
    final bounds = <double>[
      0,
      ...chapters.where((start) => start > 0 && start < 1),
      1,
    ];
    final gap = theme.chapterGap / 2;
    for (var i = 0; i < bounds.length - 1; i++) {
      final from = inset + width * bounds[i] + (i == 0 ? 0 : gap);
      final to =
          inset + width * bounds[i + 1] - (i == bounds.length - 2 ? 0 : gap);
      if (to <= from) continue;
      void layer(double fraction, Color color) {
        final end = math.min(to, inset + width * fraction);
        if (end <= from) return;
        canvas.drawRRect(
          RRect.fromLTRBR(from, top, end, top + height, radius),
          Paint()..color = color,
        );
      }

      layer(1, theme.trackColor);
      layer(buffered, theme.bufferColor);
      layer(progress, theme.accent);
    }
    canvas.drawCircle(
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
      !listEquals(oldDelegate.chapters, chapters) ||
      oldDelegate.theme != theme;
}
