import 'dart:async';

import 'package:kito_player/src/core/kito_player_config.dart';
import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/core/kito_position_store.dart';
import 'package:kito_player/src/core/video_source.dart';
import 'package:kito_player/src/engine/player_engine.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_player_scope.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:kito_player/src/ui/kito_video_view.dart';
import 'package:kito_player/src/ui/overlay/kito_minimal_overlay.dart';
import 'package:kito_player/src/ui/overlay/kito_state_views.dart';
import 'package:material_ui/material_ui.dart';

/// Builds part of a player from its controller, such as
/// [KitoPlayer.loadingBuilder] or [KitoPlayer.errorBuilder].
typedef KitoPlayerWidgetBuilder = Widget Function(
  BuildContext context,
  KitoPlayerController controller,
);

/// A complete video player, in one line:
///
/// ```dart
/// KitoPlayer(source: VideoSource.network('https://example.com/video.m3u8'));
/// ```
///
/// Given a [source], the player creates, initializes and disposes its own
/// [KitoPlayerController], configured by [config], [positionStore] and
/// [engineFactory]. To drive playback from your code, create the controller
/// yourself and pass it as [controller]: you then dispose it.
///
/// The player fills the space its parent gives it. When the parent does not
/// bound its height, as in a `Column`, it takes the width and sizes itself
/// with [KitoPlayerConfig.aspectRatio]. The video keeps its own ratio
/// inside, on the [KitoPlayerTheme.backgroundColor].
class KitoPlayer extends StatefulWidget {
  /// Creates a player for [source], or driven by [controller]: pass exactly
  /// one of them.
  const new({
    super.key,
    this.source,
    this.controller,
    this.config = const KitoPlayerConfig(),
    this.positionStore,
    this.engineFactory,
    this.theme,
    this.strings,
    this.loadingBuilder,
    this.errorBuilder,
  }) : assert(
         (source == null) != (controller == null),
         'Pass either a source or a controller to KitoPlayer, not both.',
       );

  /// The video to play, with a controller managed by the player.
  ///
  /// Rebuilding the player with a different source loads the new video.
  final VideoSource? source;

  /// A controller created and disposed by your code.
  final KitoPlayerController? controller;

  /// Behavior of the controller created for [source]. Ignored when a
  /// [controller] is given: it carries its own configuration.
  final KitoPlayerConfig config;

  /// Remembers positions for the controller created for [source]. Ignored
  /// when a [controller] is given.
  final KitoPositionStore? positionStore;

  /// Playback engine of the controller created for [source]. Ignored when a
  /// [controller] is given.
  final PlayerEngineFactory? engineFactory;

  /// Appearance of this player. Defaults to the theme in effect: see
  /// [KitoPlayerTheme.of].
  final KitoPlayerTheme? theme;

  /// Texts of this player. Defaults to the texts in effect: see
  /// [KitoPlayerStrings.of].
  final KitoPlayerStrings? strings;

  /// Replaces the spinner shown while the video loads.
  final KitoPlayerWidgetBuilder? loadingBuilder;

  /// Replaces the error screen. The failure is in the controller's
  /// `value.error`; call its `retry` method to try again.
  final KitoPlayerWidgetBuilder? errorBuilder;

  @override
  State<KitoPlayer> createState() => _KitoPlayerState();
}

class _KitoPlayerState extends State<KitoPlayer> {
  late KitoPlayerController _controller;
  bool _ownsController = false;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  @override
  void didUpdateWidget(KitoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerChanged = widget.controller != oldWidget.controller;
    final sourceChanged =
        widget.controller == null && widget.source != oldWidget.source;
    if (controllerChanged || sourceChanged) {
      _detach();
      _attach();
    }
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  void _attach() {
    final external = widget.controller;
    if (external != null) {
      _controller = external;
      _ownsController = false;
    } else {
      _controller = KitoPlayerController(
        source: widget.source!,
        config: widget.config,
        positionStore: widget.positionStore,
        engineFactory: widget.engineFactory,
      );
      _ownsController = true;
    }
    unawaited(_controller.initialize());
  }

  void _detach() {
    if (_ownsController) _controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outer = KitoPlayerScope.maybeOf(context);
    return KitoPlayerScope(
      theme: widget.theme ?? outer?.theme,
      strings: widget.strings ?? outer?.strings,
      child: _PlayerBody(
        controller: _controller,
        loadingBuilder: widget.loadingBuilder,
        errorBuilder: widget.errorBuilder,
      ),
    );
  }
}

enum _Phase { loading, error, loaded }

class _PlayerBody extends StatelessWidget {
  const new({
    required this.controller,
    required this.loadingBuilder,
    required this.errorBuilder,
  });

  final KitoPlayerController controller;
  final KitoPlayerWidgetBuilder? loadingBuilder;
  final KitoPlayerWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final body = ColoredBox(
      color: theme.backgroundColor,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          fit: StackFit.expand,
          children: [
            KitoVideoView(controller: controller),
            KitoValueSelector<KitoPlayerValue, _Phase>(
              listenable: controller,
              selector: _phaseOf,
              builder: (context, phase) => switch (phase) {
                _Phase.loading =>
                  loadingBuilder?.call(context, controller) ??
                      const Center(child: KitoLoadingIndicator()),
                _Phase.error =>
                  errorBuilder?.call(context, controller) ??
                      KitoErrorView(
                        error:
                            controller.value.error ??
                            const KitoPlaybackException('Unknown error'),
                        onRetry: () => unawaited(controller.retry()),
                      ),
                _Phase.loaded => KitoMinimalOverlay(controller: controller),
              },
            ),
          ],
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.hasBoundedWidth && constraints.hasBoundedHeight
          ? body
          : AspectRatio(
              aspectRatio: controller.config.aspectRatio,
              child: body,
            ),
    );
  }

  static _Phase _phaseOf(KitoPlayerValue value) => switch (value.status) {
    KitoPlayerStatus.idle || KitoPlayerStatus.loading => _Phase.loading,
    KitoPlayerStatus.error => _Phase.error,
    KitoPlayerStatus.ready ||
    KitoPlayerStatus.playing ||
    KitoPlayerStatus.paused ||
    KitoPlayerStatus.buffering ||
    KitoPlayerStatus.completed => _Phase.loaded,
  };
}
