import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/subtitles/kito_subtitle_view.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_button.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_drag.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_orientation.dart';
import 'package:kito_player/src/ui/gestures/kito_gesture_layer.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:kito_player/src/ui/menus/kito_chapters_sheet.dart';
import 'package:kito_player/src/ui/menus/kito_settings_sheet.dart';
import 'package:kito_player/src/ui/menus/kito_subtitle_button.dart';
import 'package:kito_player/src/ui/overlay/kito_play_button.dart';
import 'package:kito_player/src/ui/overlay/kito_seek_button.dart';
import 'package:kito_player/src/ui/overlay/kito_state_views.dart';
import 'package:kito_player/src/ui/overlay/kito_time_label.dart';
import 'package:kito_player/src/ui/overlay/kito_up_next.dart';
import 'package:kito_player/src/ui/seek_bar/kito_mini_progress_bar.dart';
import 'package:kito_player/src/ui/seek_bar/kito_seek_bar.dart';
import 'package:kito_player/src/ui/seek_bar/kito_thumbnail.dart';
import 'package:material_ui/material_ui.dart';

/// The default controls of `KitoPlayer`, assembled from the public pieces:
/// title, actions, subtitles and settings buttons at the top, the play
/// button in the middle, time, chapter, full-screen button and progress bar
/// at the bottom, over black gradients. Subtitles show above the bottom
/// bar. With `KitoPlayerTheme.showSeekButtons`, ±10 s buttons surround the
/// play button.
///
/// A tap on the video shows or hides them; during playback they fade out
/// after `KitoPlayerTheme.autoHideDelay` without a touch, and they stay
/// visible while the video is paused. Once faded out, the buttons leave the
/// tree, so that nothing in them works during playback; a thin progress line
/// remains (see `KitoPlayerConfig.showMiniProgress`), and a spinner while
/// the video waits for data. They never hide while a screen reader is on.
///
/// Under the buttons, a `KitoGestureLayer` handles the gestures on the
/// video; the controls hide while a gesture shows its own feedback. At the
/// end of the video, with [onNext], a `KitoUpNext` countdown replaces the
/// play button until the user cancels it.
///
/// In a player taller than wide, as for a vertical video in full screen,
/// [sideActions] stack on the right above the bottom bar and [sideInfo]
/// sits at their left, as in YouTube Shorts, with the subtitles above them.
/// They stay while the controls fade out, and make way for the preview while
/// the progress bar is dragged.
///
/// Wrap them to add your own layer, with `KitoPlayer.controlsBuilder`:
///
/// ```dart
/// KitoPlayer(
///   source: source,
///   controlsBuilder: (context, controller) => Stack(
///     children: [KitoControls(controller: controller), const MyBadge()],
///   ),
/// );
/// ```
class KitoControls extends StatefulWidget {
  /// Creates the controls of [controller].
  const new({
    required this.controller,
    this.topBarActions = const <Widget>[],
    this.bottomBarActions = const <Widget>[],
    this.sideActions = const <Widget>[],
    this.sideInfo,
    this.onNext,
    this.thumbnailBuilder,
    super.key,
  });

  /// The controller the controls drive.
  final KitoPlayerController controller;

  /// Buttons added at the right of the top bar, after the title.
  final List<Widget> topBarActions;

  /// Buttons added at the right of the bottom bar, before the full-screen
  /// button.
  final List<Widget> bottomBarActions;

  /// Buttons stacked on the right of a tall player, usually
  /// `KitoSideAction`s. See `KitoPlayer.sideActions`.
  final List<Widget> sideActions;

  /// Shown at the bottom left of a tall player, beside [sideActions]. See
  /// `KitoPlayer.sideInfo`.
  final Widget? sideInfo;

  /// Starts the next video, at the end of a countdown once this one ends.
  final VoidCallback? onNext;

  /// Builds the preview images shown while seeking; without it, the
  /// source's `thumbnails` sprite is used, if any.
  final KitoThumbnailBuilder? thumbnailBuilder;

  @override
  State<KitoControls> createState() => _KitoControlsState();
}

class _KitoControlsState extends State<KitoControls> {
  late KitoPlayerStatus _status = widget.controller.value.status;
  late Duration _autoHideDelay;
  bool _visible = true;

  /// Whether the buttons are in the tree: while visible and while they fade
  /// out. Hidden, they leave it, and nothing in them rebuilds on position
  /// updates.
  bool _layoutMounted = true;
  bool _dragging = false;
  bool _alwaysVisible = false;
  bool _upNextCancelled = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _autoHideDelay = KitoPlayerTheme.of(context).autoHideDelay;
    _alwaysVisible = MediaQuery.maybeAccessibleNavigationOf(context) ?? false;
    _scheduleHide();
  }

  @override
  void didUpdateWidget(KitoControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
      _status = widget.controller.value.status;
      _scheduleHide();
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final status = widget.controller.value.status;
    if (status == _status) return;
    final ended = _status == KitoPlayerStatus.completed;
    _status = status;
    if (widget.onNext != null &&
        (ended || status == KitoPlayerStatus.completed)) {
      // The « Up next » card comes with the end, and a new end brings it
      // back after a cancel.
      setState(() => _upNextCancelled = false);
    }
    switch (status) {
      case KitoPlayerStatus.playing:
        _scheduleHide();
      case KitoPlayerStatus.buffering:
        break;
      case KitoPlayerStatus.idle ||
          KitoPlayerStatus.loading ||
          KitoPlayerStatus.ready ||
          KitoPlayerStatus.paused ||
          KitoPlayerStatus.completed ||
          KitoPlayerStatus.error:
        _hideTimer?.cancel();
        if (!_visible) _setVisible(visible: true);
    }
  }

  void _setVisible({required bool visible}) {
    setState(() {
      _visible = visible;
      if (visible) _layoutMounted = true;
    });
  }

  /// Faded out: the buttons leave the tree until the controls show again.
  void _onFadeEnd() {
    if (!_visible && _layoutMounted) setState(() => _layoutMounted = false);
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = null;
    final canHide =
        _visible &&
        !_dragging &&
        !_alwaysVisible &&
        _status == KitoPlayerStatus.playing;
    if (!canHide) return;
    _hideTimer = Timer(_autoHideDelay, () {
      if (mounted) _setVisible(visible: false);
    });
  }

  void _toggle() {
    _setVisible(visible: !_visible);
    _scheduleHide();
  }

  /// A gesture shows its own feedback: get out of the way.
  void _hide() {
    _hideTimer?.cancel();
    _hideTimer = null;
    if (_visible && !_alwaysVisible) _setVisible(visible: false);
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_visible) _scheduleHide();
  }

  void _onDragStart() {
    _hideTimer?.cancel();
    // The side actions make way for the preview.
    setState(() => _dragging = true);
  }

  void _onDragEnd() {
    if (!mounted) return;
    setState(() => _dragging = false);
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final controller = widget.controller;
    final onNext = widget.onNext;
    final upNext =
        onNext != null &&
            !_upNextCancelled &&
            _status == KitoPlayerStatus.completed
        ? KitoUpNext(
            controller: controller,
            onNext: onNext,
            onCancel: () => setState(() => _upNextCancelled = true),
          )
        : null;
    return Listener(
      onPointerDown: _onPointerDown,
      child: _SideMode(
        controller: controller,
        enabled: widget.sideActions.isNotEmpty || widget.sideInfo != null,
        builder: (context, side) => Stack(
          fit: StackFit.expand,
          children: [
            // Under everything else: the buttons keep their touches, and the
            // rest of the video belongs to the gestures.
            KitoGestureLayer(
              controller: controller,
              onTap: _toggle,
              onGestureStart: _hide,
              thumbnailBuilder: widget.thumbnailBuilder,
            ),
            if (!_visible)
              IgnorePointer(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    KitoValueSelector<KitoPlayerValue, bool>(
                      listenable: controller,
                      selector: (value) =>
                          value.status == KitoPlayerStatus.buffering,
                      builder: (context, buffering) => buffering
                          ? const Center(child: KitoLoadingIndicator())
                          : const SizedBox.shrink(),
                    ),
                    if (controller.config.showMiniProgress)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: KitoMiniProgressBar(controller: controller),
                      ),
                  ],
                ),
              ),
            // Above the bottom bar while the controls show, near the bottom
            // edge otherwise. Beside side actions, the side layer shows them.
            Align(
              alignment: Alignment.bottomCenter,
              child: side
                  ? null
                  : AnimatedPadding(
                      duration: theme.fadeDuration,
                      curve: theme.curve,
                      padding: EdgeInsets.fromLTRB(
                        theme.spacing,
                        0,
                        theme.spacing,
                        _visible
                            ? 2 * kMinInteractiveDimension + theme.spacing / 2
                            : theme.spacing,
                      ),
                      child: SafeArea(
                        top: false,
                        child: KitoSubtitleView(controller: controller),
                      ),
                    ),
            ),
            AnimatedOpacity(
              opacity: _visible ? 1 : 0,
              duration: theme.fadeDuration,
              curve: theme.curve,
              onEnd: _onFadeEnd,
              child: _visible || _layoutMounted
                  ? IgnorePointer(
                      ignoring: !_visible,
                      child: ExcludeSemantics(
                        excluding: !_visible,
                        // Fading out, the controls run no animation.
                        child: TickerMode(
                          enabled: _visible,
                          child: _ControlsLayout(
                            controller: controller,
                            topBarActions: widget.topBarActions,
                            bottomBarActions: widget.bottomBarActions,
                            onDragStart: _onDragStart,
                            onDragEnd: _onDragEnd,
                            thumbnailBuilder: widget.thumbnailBuilder,
                            center: upNext,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            // Over the controls' gradient, which would darken it, and last
            // in the stack, so that the controls keep their state when it
            // comes and goes.
            if (side)
              _SideLayer(
                controller: controller,
                actions: widget.sideActions,
                info: widget.sideInfo,
                seeking: _dragging,
              ),
          ],
        ),
      ),
    );
  }
}

/// Height under which the controls shrink to fit: top bar, central button,
/// bottom bar and progress bar.
double _controlsMinHeight(KitoPlayerTheme theme) =>
    kMinInteractiveDimension +
    theme.centerIconSize +
    theme.buttonPadding.vertical +
    2 * kMinInteractiveDimension;

/// Tells [builder] whether the controls show their side actions and info,
/// when [enabled]: in a player taller than wide, where the controls keep
/// their full size, and in full screen for a vertical video.
class _SideMode extends StatelessWidget {
  const new({
    required this.controller,
    required this.enabled,
    required this.builder,
  });

  final KitoPlayerController controller;
  final bool enabled;
  final Widget Function(BuildContext context, bool side) builder;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return builder(context, false);
    final theme = KitoPlayerTheme.of(context);
    final config = controller.config;
    final fullscreen = KitoFullscreenDrag.maybeOf(context) != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final tall =
            constraints.maxHeight > constraints.maxWidth &&
            constraints.maxHeight >= _controlsMinHeight(theme);
        return KitoValueSelector<KitoPlayerValue, bool>(
          listenable: controller,
          // In full screen, the device turns to suit the video: follow the
          // video rather than a screen that may still be turning.
          selector: (value) =>
              fullscreen ? !kitoFullscreenIsLandscape(value, config) : tall,
          builder: builder,
        );
      },
    );
  }
}

/// The side actions on the right and the side info on their left, above the
/// bottom bar, with the subtitles above them. They keep their place while
/// the controls show or hide, and make way while the progress bar is
/// dragged.
class _SideLayer extends StatelessWidget {
  const new({
    required this.controller,
    required this.actions,
    required this.info,
    required this.seeking,
  });

  final KitoPlayerController controller;
  final List<Widget> actions;
  final Widget? info;
  final bool seeking;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final info = this.info;
    return SafeArea(
      child: Padding(
        // Between the top bar and the bottom bar, whose places stay free
        // while the controls hide: the buttons never move under the finger.
        padding: EdgeInsets.only(
          top: kMinInteractiveDimension,
          bottom: 2 * kMinInteractiveDimension + theme.spacing / 2,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: theme.spacing,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: theme.spacing),
                child: KitoSubtitleView(controller: controller),
              ),
              Flexible(
                child: IgnorePointer(
                  ignoring: seeking,
                  child: AnimatedOpacity(
                    opacity: seeking ? 0 : 1,
                    duration: theme.fadeDuration,
                    curve: theme.curve,
                    child: Padding(
                      padding: theme.barPadding,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: theme.spacing,
                        children: [
                          Expanded(
                            child: info == null
                                ? const SizedBox.shrink()
                                // At its own height, beside the actions,
                                // even a Column that would fill the space;
                                // cut at the top if too tall.
                                : UnconstrainedBox(
                                    constrainedAxis: Axis.horizontal,
                                    alignment: AlignmentDirectional.bottomStart,
                                    clipBehavior: Clip.hardEdge,
                                    child: DefaultTextStyle.merge(
                                      style: theme.sideInfoTextStyle,
                                      child: info,
                                    ),
                                  ),
                          ),
                          if (actions.isNotEmpty)
                            // Smaller rather than cut, if a short player
                            // lacks room for all of them.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.bottomEnd,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                spacing: theme.spacing,
                                children: actions,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ControlsLayout extends StatelessWidget {
  const new({
    required this.controller,
    required this.topBarActions,
    required this.bottomBarActions,
    required this.onDragStart,
    required this.onDragEnd,
    this.thumbnailBuilder,
    this.center,
  });

  final KitoPlayerController controller;
  final List<Widget> topBarActions;
  final List<Widget> bottomBarActions;
  final VoidCallback onDragStart;
  final VoidCallback onDragEnd;
  final KitoThumbnailBuilder? thumbnailBuilder;

  /// Replaces the play and seek buttons, as the « Up next » card does.
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final title = controller.source.title;
    final layout = Column(
      children: [
        SizedBox(
          height: kMinInteractiveDimension,
          child: Padding(
            padding: theme.barPadding,
            child: Row(
              children: [
                Expanded(
                  child: title == null
                      ? const SizedBox.shrink()
                      : IgnorePointer(
                          child: Text(
                            title,
                            style: theme.titleTextStyle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                ),
                ...topBarActions,
                KitoSubtitleButton(controller: controller),
                KitoSettingsButton(controller: controller),
              ],
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child:
                  center ??
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: theme.spacing * 2,
                    children: [
                      if (theme.showSeekButtons)
                        KitoSeekButton(
                          controller: controller,
                          direction: KitoSeekDirection.backward,
                        ),
                      KitoPlayButton(controller: controller),
                      if (theme.showSeekButtons)
                        KitoSeekButton(
                          controller: controller,
                          direction: KitoSeekDirection.forward,
                        ),
                    ],
                  ),
            ),
          ),
        ),
        SizedBox(
          height: kMinInteractiveDimension,
          child: Padding(
            padding: theme.barPadding,
            child: Row(
              children: [
                IgnorePointer(child: KitoTimeLabel(controller: controller)),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: KitoChapterLabel(controller: controller),
                  ),
                ),
                ...bottomBarActions,
                KitoFullscreenButton(controller: controller),
              ],
            ),
          ),
        ),
        KitoSeekBar(
          controller: controller,
          onDragStart: onDragStart,
          onDragEnd: onDragEnd,
          thumbnailBuilder: thumbnailBuilder,
        ),
      ],
    );
    final minHeight = _controlsMinHeight(theme);
    // Only the buttons and the bar take touches: the gradient and the texts
    // let them through to the gestures below.
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: theme.scrimGradient),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (!constraints.hasBoundedHeight ||
                  constraints.maxHeight >= minHeight) {
                return layout;
              }
              // In a small player, scale the controls down rather than
              // letting them overflow.
              return FittedBox(
                child: SizedBox(
                  width:
                      constraints.maxWidth * minHeight / constraints.maxHeight,
                  height: minHeight,
                  child: layout,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
