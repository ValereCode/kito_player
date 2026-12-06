import 'dart:math' as math;

import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A button of the column that `KitoPlayer.sideActions` stacks on the right
/// of a tall player, as in YouTube Shorts: an icon on a round background,
/// and its [label] underneath.
///
/// Status savers and short-video apps put their actions there, such as
/// repost, share or download:
///
/// ```dart
/// KitoPlayer(
///   source: VideoSource.file(status.path),
///   sideActions: [
///     KitoSideAction(
///       icon: const Icon(Icons.share_rounded),
///       label: 'Share',
///       onPressed: () => share(status),
///     ),
///     KitoSideAction(
///       icon: const Icon(Icons.download_rounded),
///       label: 'Download',
///       onPressed: () => download(status),
///     ),
///   ],
/// );
/// ```
///
/// Its look comes from [KitoPlayerTheme.sideActionBackground],
/// [KitoPlayerTheme.sideActionIconSize] and
/// [KitoPlayerTheme.sideActionTextStyle]. Every side action has the same
/// width, the round background and [KitoPlayerTheme.spacing] on each side:
/// the column keeps its place when a label changes, such as « Download »
/// turning into « Saved », and a longer label ends with an ellipsis.
class KitoSideAction extends StatelessWidget {
  /// Creates a side button showing [icon] above [label].
  const new({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  /// The icon on the round background, usually an [Icon]. It takes the
  /// theme's icon color and [KitoPlayerTheme.sideActionIconSize].
  ///
  /// Change it to show a state, such as a check once a video is saved.
  final Widget icon;

  /// The text under the icon, such as « Share » or a count. Screen readers
  /// announce it as the button's name.
  final String label;

  /// Called when the button is tapped. When `null`, the button is disabled
  /// and dimmed.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final diameter = math.max(
      kMinInteractiveDimension,
      theme.sideActionIconSize + theme.buttonPadding.horizontal,
    );
    final labelStyle = onPressed == null
        ? theme.sideActionTextStyle.copyWith(color: theme.trackColor)
        : theme.sideActionTextStyle;
    // The same width whatever the label: the buttons never move under the
    // finger when one of them changes its label.
    return SizedBox(
      width: diameter + 2 * theme.spacing,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: theme.spacing / 3,
        children: [
          IconButton(
            onPressed: onPressed,
            tooltip: label,
            iconSize: theme.sideActionIconSize,
            color: theme.iconColor,
            disabledColor: theme.trackColor,
            padding: theme.buttonPadding,
            style: IconButton.styleFrom(
              backgroundColor: theme.sideActionBackground,
              disabledBackgroundColor: theme.sideActionBackground,
            ),
            icon: icon,
          ),
          // The button already bears the label for screen readers.
          ExcludeSemantics(
            child: Text(
              label,
              style: labelStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
