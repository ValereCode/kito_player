import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:material_ui/material_ui.dart';

/// Enters or leaves full screen, with the matching icon.
///
/// ```dart
/// KitoFullscreenButton(controller: controller);
/// ```
class KitoFullscreenButton extends StatelessWidget {
  /// Creates the full-screen button of [controller].
  const new({required this.controller, super.key});

  /// The controller whose full screen the button toggles.
  final KitoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final strings = KitoPlayerStrings.of(context);
    return KitoValueSelector<KitoPlayerValue, bool>(
      listenable: controller,
      selector: (value) => value.isFullscreen,
      builder: (context, fullscreen) => IconButton(
        onPressed: controller.toggleFullscreen,
        tooltip: fullscreen ? strings.exitFullscreen : strings.enterFullscreen,
        iconSize: theme.iconSize,
        color: theme.iconColor,
        padding: theme.buttonPadding,
        icon: Icon(
          fullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
        ),
      ),
    );
  }
}
