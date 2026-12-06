import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_player.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:kito_player/src/ui/kito_video_view.dart';
import 'package:kito_player/src/ui/overlay/kito_controls.dart';
import 'package:kito_player/src/ui/overlay/kito_state_views.dart';
import 'package:kito_player/src/ui/seek_bar/kito_thumbnail.dart';
import 'package:material_ui/material_ui.dart';

/// Video, state screens and controls of a player, shared by `KitoPlayer`
/// and its full-screen page. It manages no controller.
class KitoPlayerBody extends StatelessWidget {
  /// Shows [controller]'s video and controls; with [showContent] false, only
  /// the background, at the same size.
  const new({
    required this.controller,
    this.showContent = true,
    this.loadingBuilder,
    this.errorBuilder,
    this.controlsBuilder,
    this.endScreenBuilder,
    this.topBarActions = const <Widget>[],
    this.bottomBarActions = const <Widget>[],
    this.sideActions = const <Widget>[],
    this.sideInfo,
    this.onNext,
    this.thumbnailBuilder,
    super.key,
  });

  /// The controller whose video is shown.
  final KitoPlayerController controller;

  /// Whether to show the video and its controls, or only the background.
  final bool showContent;

  /// See `KitoPlayer.loadingBuilder`.
  final KitoPlayerWidgetBuilder? loadingBuilder;

  /// See `KitoPlayer.errorBuilder`.
  final KitoPlayerWidgetBuilder? errorBuilder;

  /// See `KitoPlayer.controlsBuilder`.
  final KitoPlayerWidgetBuilder? controlsBuilder;

  /// See `KitoPlayer.endScreenBuilder`.
  final KitoPlayerWidgetBuilder? endScreenBuilder;

  /// See `KitoPlayer.onNext`.
  final VoidCallback? onNext;

  /// See `KitoPlayer.thumbnailBuilder`.
  final KitoThumbnailBuilder? thumbnailBuilder;

  /// See `KitoPlayer.topBarActions`.
  final List<Widget> topBarActions;

  /// See `KitoPlayer.bottomBarActions`.
  final List<Widget> bottomBarActions;

  /// See `KitoPlayer.sideActions`.
  final List<Widget> sideActions;

  /// See `KitoPlayer.sideInfo`.
  final Widget? sideInfo;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final body = ColoredBox(
      color: theme.backgroundColor,
      child: !showContent
          ? const SizedBox.expand()
          : Material(
              type: MaterialType.transparency,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  KitoVideoView(controller: controller),
                  KitoValueSelector<KitoPlayerValue, _Phase>(
                    listenable: controller,
                    selector: _phaseOf,
                    builder: (context, phase) => switch (phase) {
                      _Phase.ended when endScreenBuilder != null =>
                        endScreenBuilder!(context, controller),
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
                      _Phase.loaded || _Phase.ended =>
                        controlsBuilder?.call(context, controller) ??
                            KitoControls(
                              controller: controller,
                              topBarActions: topBarActions,
                              bottomBarActions: bottomBarActions,
                              sideActions: sideActions,
                              sideInfo: sideInfo,
                              onNext: onNext,
                              thumbnailBuilder: thumbnailBuilder,
                            ),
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
    KitoPlayerStatus.buffering => _Phase.loaded,
    KitoPlayerStatus.completed => _Phase.ended,
  };
}

enum _Phase { loading, error, loaded, ended }
