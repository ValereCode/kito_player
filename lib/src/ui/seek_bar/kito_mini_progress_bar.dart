import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_duration_format.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:material_ui/material_ui.dart';

/// Thin progress line in the accent color, shown at the bottom of the video
/// while the controls are hidden. See `KitoPlayerConfig.showMiniProgress`.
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
      child: SizedBox(
        height: theme.miniProgressHeight,
        width: double.infinity,
        child: KitoValueSelector<KitoPlayerValue, double>(
          listenable: controller,
          selector: (value) => progressFraction(value.position, value.duration),
          builder: (context, fraction) => Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: theme.trackColor),
              FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: fraction,
                child: ColoredBox(color: theme.accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
