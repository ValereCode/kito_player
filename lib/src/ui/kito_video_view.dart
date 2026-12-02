import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/engine/player_engine.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';

/// Displays the video of a [KitoPlayerController], centered and
/// letterboxed so that it keeps its aspect ratio.
///
/// `KitoPlayer` shows it under its controls. Use it alone to lay out your
/// own player:
///
/// ```dart
/// Stack(
///   fit: StackFit.expand,
///   children: [
///     KitoVideoView(controller: controller),
///     MyControls(controller: controller),
///   ],
/// );
/// ```
///
/// While the controller's `value.isZoomed` is true, the video grows to fill
/// the view, cropping its edges, in an animation of
/// `KitoPlayerTheme.fadeDuration`.
///
/// It shows nothing until the video is loaded. It rebuilds only when the
/// video is loaded again, changes size or zooms, never on position updates,
/// and paints the video in its own [RepaintBoundary].
class KitoVideoView extends StatelessWidget {
  /// Displays the video played by [controller].
  const new({required this.controller, super.key});

  /// The controller whose video is displayed.
  final KitoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    return KitoValueSelector<KitoPlayerValue, (PlayerEngine?, double?, bool)>(
      listenable: controller,
      selector: (value) => (
        value.isInitialized ? controller.engine : null,
        value.aspectRatio,
        value.isZoomed,
      ),
      builder: (context, selection) {
        final (engine, videoRatio, zoomed) = selection;
        if (engine == null) return const SizedBox.expand();
        final theme = KitoPlayerTheme.of(context);
        final aspectRatio = videoRatio ?? controller.config.aspectRatio;
        final video = Center(
          child: AspectRatio(
            aspectRatio: aspectRatio,
            child: RepaintBoundary(child: engine.buildView(context)),
          ),
        );
        return LayoutBuilder(
          builder: (context, constraints) => ClipRect(
            child: AnimatedScale(
              scale: zoomed ? _fillScale(constraints, aspectRatio) : 1,
              duration: theme.fadeDuration,
              curve: theme.curve,
              child: video,
            ),
          ),
        );
      },
    );
  }

  /// How much a video of [aspectRatio], letterboxed in [constraints], must
  /// grow to fill them.
  static double _fillScale(BoxConstraints constraints, double aspectRatio) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    if (!width.isFinite || !height.isFinite || width <= 0 || height <= 0) {
      return 1;
    }
    final viewRatio = width / height;
    return math.max(viewRatio / aspectRatio, aspectRatio / viewRatio);
  }
}
