import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_button.dart';
import 'package:kito_player/src/ui/gestures/kito_gesture_layer.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:kito_player/src/ui/overlay/kito_play_button.dart';
import 'package:kito_player/src/ui/overlay/kito_seek_button.dart';
import 'package:kito_player/src/ui/overlay/kito_state_views.dart';
import 'package:kito_player/src/ui/overlay/kito_time_label.dart';
import 'package:kito_player/src/ui/seek_bar/kito_mini_progress_bar.dart';
import 'package:kito_player/src/ui/seek_bar/kito_seek_bar.dart';
import 'package:material_ui/material_ui.dart';

/// The default controls of `KitoPlayer`, assembled from the public pieces:
/// title and actions at the top, play and ±10 s buttons in the middle, time,
/// full-screen button and progress bar at the bottom, over black gradients.
///
/// A tap on the video shows or hides them; during playback they fade out
/// after `KitoPlayerTheme.autoHideDelay` without a touch, and they stay
/// visible while the video is paused. While hidden, a thin progress line
/// remains (see `KitoPlayerConfig.showMiniProgress`). They never hide while
/// a screen reader is on.
///
/// Under the buttons, a `KitoGestureLayer` handles the gestures on the
/// video; the controls hide while a gesture shows its own feedback.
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
    super.key,
  });

  /// The controller the controls drive.
  final KitoPlayerController controller;

  /// Buttons added at the right of the top bar, after the title.
  final List<Widget> topBarActions;

  /// Buttons added at the right of the bottom bar, before the full-screen
  /// button.
  final List<Widget> bottomBarActions;

  @override
  State<KitoControls> createState() => _KitoControlsState();
}

class _KitoControlsState extends State<KitoControls> {
  late KitoPlayerStatus _status = widget.controller.value.status;
  late Duration _autoHideDelay;
  bool _visible = true;
  bool _dragging = false;
  bool _alwaysVisible = false;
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
    _status = status;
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
        if (!_visible) setState(() => _visible = true);
    }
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
      if (mounted) setState(() => _visible = false);
    });
  }

  void _toggle() {
    setState(() => _visible = !_visible);
    _scheduleHide();
  }

  /// A gesture shows its own feedback: get out of the way.
  void _hide() {
    _hideTimer?.cancel();
    _hideTimer = null;
    if (_visible && !_alwaysVisible) setState(() => _visible = false);
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_visible) _scheduleHide();
  }

  void _onDragStart() {
    _dragging = true;
    _hideTimer?.cancel();
  }

  void _onDragEnd() {
    _dragging = false;
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final controller = widget.controller;
    return Listener(
      onPointerDown: _onPointerDown,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Under everything else: the buttons keep their touches, and the
          // rest of the video belongs to the gestures.
          KitoGestureLayer(
            controller: controller,
            onTap: _toggle,
            onGestureStart: _hide,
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
          AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: theme.fadeDuration,
            curve: theme.curve,
            child: IgnorePointer(
              ignoring: !_visible,
              child: ExcludeSemantics(
                excluding: !_visible,
                // Hidden controls run no animation.
                child: TickerMode(
                  enabled: _visible,
                  child: _ControlsLayout(
                    controller: controller,
                    topBarActions: widget.topBarActions,
                    bottomBarActions: widget.bottomBarActions,
                    onDragStart: _onDragStart,
                    onDragEnd: _onDragEnd,
                  ),
                ),
              ),
            ),
          ),
        ],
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
  });

  final KitoPlayerController controller;
  final List<Widget> topBarActions;
  final List<Widget> bottomBarActions;
  final VoidCallback onDragStart;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final title = controller.source.title;
    final hasTopBar = title != null || topBarActions.isNotEmpty;
    final layout = Column(
      children: [
        if (hasTopBar)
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
                ],
              ),
            ),
          ),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: theme.spacing * 2,
                children: [
                  KitoSeekButton(
                    controller: controller,
                    direction: KitoSeekDirection.backward,
                  ),
                  KitoPlayButton(controller: controller),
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
                const Spacer(),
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
        ),
      ],
    );
    final minHeight =
        (hasTopBar ? kMinInteractiveDimension : 0) +
        theme.centerIconSize +
        theme.buttonPadding.vertical +
        2 * kMinInteractiveDimension;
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
