import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_duration_format.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:material_ui/material_ui.dart';

/// Playback position and length of the video, as `1:23 / 10:45`.
///
/// It rebuilds once per second of playback, when its text changes, paints in
/// its own layer, and listens to nothing else.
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
    return RepaintBoundary(
      child: KitoValueSelector<KitoPlayerValue, (int, int)>(
        listenable: controller,
        // Whole seconds: the text shows nothing finer.
        selector: (value) =>
            (value.position.inSeconds, value.duration.inSeconds),
        builder: (context, time) {
          final position = Duration(seconds: time.$1);
          final duration = Duration(seconds: time.$2);
          final withHours = duration.inHours > 0;
          return Text(
            '${formatKitoDuration(position, withHours: withHours)} / '
            '${formatKitoDuration(duration)}',
            style: style,
          );
        },
      ),
    );
  }
}
