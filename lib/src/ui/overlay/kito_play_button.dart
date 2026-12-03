import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_icons.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/overlay/kito_state_views.dart';
import 'package:material_ui/material_ui.dart';

/// Play / pause button of the YouTube kind: its icon morphs between play and
/// pause, a spinner takes its place while the video waits for data, and it
/// offers to start over at the end.
///
/// One of the pieces of the default controls. Use it to compose your own:
///
/// ```dart
/// Row(
///   children: [
///     KitoPlayButton(controller: controller),
///     Expanded(child: KitoSeekBar(controller: controller)),
///   ],
/// );
/// ```
class KitoPlayButton extends StatefulWidget {
  /// Creates the button for [controller].
  const new({required this.controller, super.key});

  /// The controller the button plays and pauses.
  final KitoPlayerController controller;

  @override
  State<KitoPlayButton> createState() => _KitoPlayButtonState();
}

class _KitoPlayButtonState extends State<KitoPlayButton>
    with SingleTickerProviderStateMixin {
  late KitoPlayerStatus _status = widget.controller.value.status;
  late final AnimationController _morph = AnimationController(
    vsync: this,
    value: _status == KitoPlayerStatus.playing ? 1 : 0,
  );
  late final Animation<double> _playOpacity = ReverseAnimation(_morph);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _morph.duration = KitoPlayerTheme.of(context).fadeDuration;
  }

  @override
  void didUpdateWidget(KitoPlayButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
      _onChanged();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _morph.dispose();
    super.dispose();
  }

  void _onChanged() {
    final status = widget.controller.value.status;
    if (status == _status) return;
    setState(() => _status = status);
    final playing = status == KitoPlayerStatus.playing;
    _morph.animateTo(playing ? 1 : 0, curve: KitoPlayerTheme.of(context).curve);
  }

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final strings = KitoPlayerStrings.of(context);
    switch (_status) {
      case KitoPlayerStatus.idle ||
          KitoPlayerStatus.loading ||
          KitoPlayerStatus.buffering:
        return Padding(
          padding: theme.buttonPadding,
          child: const KitoLoadingIndicator(),
        );
      case KitoPlayerStatus.error:
        return const SizedBox.shrink();
      case KitoPlayerStatus.completed:
        return _button(
          theme,
          label: strings.replay,
          icon: Icon(theme.icons.replay),
        );
      case KitoPlayerStatus.ready ||
          KitoPlayerStatus.playing ||
          KitoPlayerStatus.paused:
        return _button(
          theme,
          label: _status == KitoPlayerStatus.playing
              ? strings.pause
              : strings.play,
          icon: _playPause(theme.icons),
        );
    }
  }

  /// The Material play / pause morph with the default icons, else a fade
  /// between the theme's icons.
  Widget _playPause(KitoIcons icons) {
    const defaults = KitoIcons();
    if (icons.play == defaults.play && icons.pause == defaults.pause) {
      return AnimatedIcon(icon: AnimatedIcons.play_pause, progress: _morph);
    }
    return Stack(
      alignment: Alignment.center,
      children: [
        FadeTransition(opacity: _playOpacity, child: Icon(icons.play)),
        FadeTransition(opacity: _morph, child: Icon(icons.pause)),
      ],
    );
  }

  Widget _button(
    KitoPlayerTheme theme, {
    required String label,
    required Widget icon,
  }) {
    return IconButton(
      onPressed: () => unawaited(widget.controller.togglePlay()),
      tooltip: label,
      iconSize: theme.centerIconSize,
      color: theme.iconColor,
      padding: theme.buttonPadding,
      style: IconButton.styleFrom(backgroundColor: theme.centerButtonColor),
      icon: icon,
    );
  }
}
