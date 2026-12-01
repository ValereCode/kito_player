import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:kito_player/src/ui/overlay/kito_state_views.dart';
import 'package:material_ui/material_ui.dart';

/// Temporary controls of `KitoPlayer`: a central play, pause or replay
/// button, replaced by a spinner while the video waits for data.
///
/// The full overlay (auto-hide, progress bar, ±10 s) replaces it.
class KitoMinimalOverlay extends StatelessWidget {
  /// Creates the controls for [controller].
  const new({required this.controller, super.key});

  /// The controller driven by the controls.
  final KitoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    return KitoValueSelector<KitoPlayerValue, KitoPlayerStatus>(
      listenable: controller,
      selector: (value) => value.status,
      builder: (context, status) {
        final strings = KitoPlayerStrings.of(context);
        final button = switch (status) {
          KitoPlayerStatus.playing => (Icons.pause_rounded, strings.pause),
          KitoPlayerStatus.completed => (Icons.replay_rounded, strings.replay),
          KitoPlayerStatus.ready ||
          KitoPlayerStatus.paused => (Icons.play_arrow_rounded, strings.play),
          KitoPlayerStatus.idle ||
          KitoPlayerStatus.loading ||
          KitoPlayerStatus.buffering ||
          KitoPlayerStatus.error => null,
        };
        if (button == null) {
          return status == KitoPlayerStatus.buffering
              ? const Center(child: KitoLoadingIndicator())
              : const SizedBox.shrink();
        }
        final theme = KitoPlayerTheme.of(context);
        final (icon, label) = button;
        return Center(
          child: IconButton(
            onPressed: () => unawaited(controller.togglePlay()),
            tooltip: label,
            iconSize: theme.centerIconSize,
            color: theme.iconColor,
            style: IconButton.styleFrom(
              backgroundColor: theme.centerButtonColor,
            ),
            icon: Icon(icon),
          ),
        );
      },
    );
  }
}
