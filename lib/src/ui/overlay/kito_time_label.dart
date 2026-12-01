import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_duration_format.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:material_ui/material_ui.dart';

/// Playback position and length of the video, as `1:23 / 10:45`.
///
/// It is one of the few widgets that rebuild as the position moves; it
/// listens to nothing else.
///
/// ```dart
/// KitoTimeLabel(controller: controller);
/// ```
class KitoTimeLabel extends StatelessWidget {
  /// Shows the time of [controller]'s video.
  const new({required this.controller, super.key});

  /// The controller whose time is shown.
  final KitoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    final style = KitoPlayerTheme.of(context).timeTextStyle;
    return KitoValueSelector<KitoPlayerValue, (Duration, Duration)>(
      listenable: controller,
      selector: (value) => (value.position, value.duration),
      builder: (context, time) {
        final (position, duration) = time;
        final withHours = duration.inHours > 0;
        return Text(
          '${formatKitoDuration(position, withHours: withHours)} / '
          '${formatKitoDuration(duration)}',
          style: style,
        );
      },
    );
  }
}
