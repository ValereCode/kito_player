import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_duration_format.dart';
import 'package:kito_player/src/ui/kito_pixel_steps.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:material_ui/material_ui.dart';

/// Thin progress line in the accent color, shown at the bottom of the video
/// while the controls are hidden. See `KitoPlayerConfig.showMiniProgress`.
///
/// It rebuilds only when the line grows by a device pixel, and paints in its
/// own layer.
///
/// ```dart
/// Align(
///   alignment: Alignment.bottomCenter,
///   child: KitoMiniProgressBar(controller: controller),
/// );
/// ```
class KitoMiniProgressBar extends StatelessWidget {
  /// Shows the progress of [controller]'s video.
  const new({required this.controller, super.key});

  /// The controller whose progress is shown.
  final KitoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          height: theme.miniProgressHeight,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final steps = kitoPixelSteps(context, constraints.maxWidth);
              return KitoValueSelector<KitoPlayerValue, int>(
                listenable: controller,
                selector: (value) =>
                    (progressFraction(value.position, value.duration) * steps)
                        .round(),
                builder: (context, _) {
                  final value = controller.value;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: theme.trackColor),
                      FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: progressFraction(
                          value.position,
                          value.duration,
                        ),
                        child: ColoredBox(color: theme.accent),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
