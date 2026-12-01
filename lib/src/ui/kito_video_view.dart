import 'package:flutter/widgets.dart';
import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/engine/player_engine.dart';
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
/// It shows nothing until the video is loaded. It rebuilds only when the
/// video is loaded again or changes size, never on position updates, and
/// paints the video in its own [RepaintBoundary].
class KitoVideoView extends StatelessWidget {
  /// Displays the video played by [controller].
  const new({required this.controller, super.key});

  /// The controller whose video is displayed.
  final KitoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    return KitoValueSelector<KitoPlayerValue, (PlayerEngine?, double?)>(
      listenable: controller,
      selector: (value) =>
          (value.isInitialized ? controller.engine : null, value.aspectRatio),
      builder: (context, selection) {
        final (engine, aspectRatio) = selection;
        if (engine == null) return const SizedBox.expand();
        return Center(
          child: AspectRatio(
            aspectRatio: aspectRatio ?? controller.config.aspectRatio,
            child: RepaintBoundary(child: engine.buildView(context)),
          ),
        );
      },
    );
  }
}
