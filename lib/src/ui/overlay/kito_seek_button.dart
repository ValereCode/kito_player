import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Which way a [KitoSeekButton] moves playback.
///
/// ```dart
/// Row(
///   children: [
///     KitoSeekButton(
///       controller: controller,
///       direction: KitoSeekDirection.backward,
///     ),
///     KitoPlayButton(controller: controller),
///     KitoSeekButton(
///       controller: controller,
///       direction: KitoSeekDirection.forward,
///     ),
///   ],
/// );
/// ```
enum KitoSeekDirection {
  /// Back in time.
  backward,

  /// Forward in time.
  forward,
}

/// Moves playback backward or forward by `KitoPlayerConfig.seekStep`,
/// 10 seconds by default.
///
/// `KitoControls` shows a pair of them around the play button when
/// `KitoPlayerTheme.showSeekButtons` is on; it is off by default.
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
    // The usual ten-second step has dedicated icons.
    final tenSeconds = step.inSeconds == 10;
    final icons = theme.icons;
    final icon = switch ((forward, tenSeconds)) {
      (true, true) => icons.seekForward10,
      (false, true) => icons.seekBackward10,
      (true, false) => icons.seekForward,
      (false, false) => icons.seekBackward,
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
