import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Which way a [KitoSeekButton] moves playback.
enum KitoSeekDirection {
  /// Back in time.
  backward,

  /// Forward in time.
  forward,
}

/// Moves playback backward or forward by `KitoPlayerConfig.seekStep`,
/// 10 seconds by default.
///
/// ```dart
/// KitoSeekButton(
///   controller: controller,
///   direction: KitoSeekDirection.forward,
/// );
/// ```
class KitoSeekButton extends StatelessWidget {
  /// Creates a button that moves playback in [direction].
  const new({required this.controller, required this.direction, super.key});

  /// The controller whose playback the button moves.
  final KitoPlayerController controller;

  /// Which way the button moves playback.
  final KitoSeekDirection direction;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final strings = KitoPlayerStrings.of(context);
    final step = controller.config.seekStep;
    final forward = direction == KitoSeekDirection.forward;
    // Material has dedicated icons for the usual ten-second step.
    final tenSeconds = step.inSeconds == 10;
    final icon = switch ((forward, tenSeconds)) {
      (true, true) => Icons.forward_10_rounded,
      (false, true) => Icons.replay_10_rounded,
      (true, false) => Icons.fast_forward_rounded,
      (false, false) => Icons.fast_rewind_rounded,
    };
    return IconButton(
      onPressed: () => unawaited(controller.seekBy(forward ? step : -step)),
      tooltip: forward ? strings.seekForward : strings.seekBackward,
      iconSize: theme.seekIconSize,
      color: theme.iconColor,
      padding: theme.buttonPadding,
      icon: Icon(icon),
    );
  }
}
