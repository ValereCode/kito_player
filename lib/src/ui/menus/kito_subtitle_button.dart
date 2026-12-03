import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/subtitles/subtitle_track.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:material_ui/material_ui.dart';

/// « CC » button: turns subtitles off, or back on with the last track shown
/// (the first track at first).
///
/// It shows nothing when the source has no subtitles. Pick another track in
/// the `KitoSettingsSheet`.
///
/// ```dart
/// KitoSubtitleButton(controller: controller);
/// ```
class KitoSubtitleButton extends StatefulWidget {
  /// Creates the subtitles button of [controller].
  const new({required this.controller, super.key});

  /// The controller whose subtitles are toggled.
  final KitoPlayerController controller;

  @override
  State<KitoSubtitleButton> createState() => _KitoSubtitleButtonState();
}

class _KitoSubtitleButtonState extends State<KitoSubtitleButton> {
  SubtitleTrack? _last;

  @override
  Widget build(BuildContext context) {
    final tracks = widget.controller.source.subtitles;
    if (tracks.isEmpty) return const SizedBox.shrink();
    final theme = KitoPlayerTheme.of(context);
    return KitoValueSelector<KitoPlayerValue, SubtitleTrack?>(
      listenable: widget.controller,
      selector: (value) => value.subtitle,
      builder: (context, subtitle) {
        if (subtitle != null) _last = subtitle;
        return IconButton(
          onPressed: () => unawaited(
            widget.controller.setSubtitle(
              subtitle == null ? _last ?? tracks.first : null,
            ),
          ),
          tooltip: KitoPlayerStrings.of(context).subtitles,
          isSelected: subtitle != null,
          color: theme.iconColor,
          iconSize: theme.iconSize,
          padding: theme.buttonPadding,
          icon: const Icon(Icons.closed_caption_off_outlined),
          selectedIcon: const Icon(Icons.closed_caption),
        );
      },
    );
  }
}
