import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:material_ui/material_ui.dart';

/// « Up next » card of the end screen: a ring fills during
/// `KitoPlayerConfig.nextCountdown`, then [onNext] is called.
///
/// A tap on the ring calls [onNext] at once; « Cancel » stops the countdown
/// and calls [onCancel]. `KitoControls` shows it at the end of the video
/// when `KitoPlayer.onNext` is set.
///
/// ```dart
/// KitoUpNext(controller: controller, onNext: playNextEpisode);
/// ```
class KitoUpNext extends StatefulWidget {
  /// Counts down to [onNext] for [controller]'s player.
  const new({
    required this.controller,
    required this.onNext,
    this.onCancel,
    super.key,
  });

  /// The controller whose configuration sets the countdown.
  final KitoPlayerController controller;

  /// Starts the next video.
  final VoidCallback onNext;

  /// Called when the user cancels the countdown.
  final VoidCallback? onCancel;

  @override
  State<KitoUpNext> createState() => _KitoUpNextState();
}

class _KitoUpNextState extends State<KitoUpNext>
    with SingleTickerProviderStateMixin {
  late final AnimationController _countdown = AnimationController(
    vsync: this,
    duration: widget.controller.config.nextCountdown,
  )..addStatusListener(_onStatus);
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _countdown.forward();
  }

  @override
  void dispose() {
    _countdown.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status.isCompleted) _next();
  }

  void _next() {
    if (_done) return;
    _done = true;
    _countdown.stop();
    widget.onNext();
  }

  void _cancel() {
    _countdown.stop();
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final strings = KitoPlayerStrings.of(context);
    final ring = theme.centerIconSize + theme.buttonPadding.vertical;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: theme.spacing / 2,
      children: [
        Text(strings.upNext, style: theme.titleTextStyle),
        SizedBox.square(
          dimension: ring,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedBuilder(
                animation: _countdown,
                builder: (context, _) => CircularProgressIndicator(
                  value: _countdown.value,
                  strokeWidth: theme.spinnerStrokeWidth,
                  color: theme.accent,
                  backgroundColor: theme.trackColor,
                ),
              ),
              IconButton(
                onPressed: _next,
                tooltip: strings.playNext,
                color: theme.iconColor,
                iconSize: theme.centerIconSize,
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.skip_next_rounded),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: _cancel,
          style: TextButton.styleFrom(foregroundColor: theme.textColor),
          child: Text(strings.cancel, style: theme.timeTextStyle),
        ),
      ],
    );
  }
}
