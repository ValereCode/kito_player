import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/subtitles/subtitle_cue.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:material_ui/material_ui.dart';

/// The subtitle showing now: white text on a rounded black box, as styled
/// by [KitoPlayerTheme.subtitleTextStyle] and its neighbors.
///
/// It rebuilds only when the subtitle changes, and lets touches through.
/// `KitoControls` places it above its bottom bar while the controls show;
/// place it yourself in your own controls:
///
/// ```dart
/// Align(
///   alignment: Alignment.bottomCenter,
///   child: KitoSubtitleView(controller: controller),
/// );
/// ```
class KitoSubtitleView extends StatelessWidget {
  /// Shows the subtitles of [controller]'s video.
  const new({required this.controller, super.key});

  /// The controller whose subtitles are shown.
  final KitoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    return KitoValueSelector<KitoPlayerValue, SubtitleCue?>(
      listenable: controller,
      selector: (value) => value.subtitleCue,
      builder: (context, cue) {
        if (cue == null) return const SizedBox.shrink();
        return IgnorePointer(
          child: Semantics(
            liveRegion: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.subtitleBackgroundColor,
                borderRadius: BorderRadius.circular(theme.subtitleRadius),
              ),
              child: Padding(
                padding: theme.subtitlePadding,
                child: Text(
                  cue.text,
                  style: theme.subtitleTextStyle,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
