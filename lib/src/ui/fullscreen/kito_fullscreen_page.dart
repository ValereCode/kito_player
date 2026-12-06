import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_system_controls.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_drag.dart';
import 'package:kito_player/src/ui/kito_player.dart';
import 'package:kito_player/src/ui/kito_player_body.dart';
import 'package:kito_player/src/ui/kito_player_scope.dart';
import 'package:kito_player/src/ui/seek_bar/kito_thumbnail.dart';
import 'package:material_ui/material_ui.dart';

/// Page that a `KitoPlayer` opens for full screen: the same controller,
/// filling the screen, with the player's theme, texts and builders.
///
/// A swipe down moves the video with the finger: past
/// `KitoPlayerConfig.swipeFullscreenThreshold`, it slides out and full
/// screen closes; otherwise it goes back in place.
///
/// The page is a `material_ui` [Scaffold], which registers with the
/// `ScaffoldMessenger` of `material_ui`. In an app built on `material_ui`,
/// the app's snack bars, such as the one a side action shows, appear over
/// full screen too. In an app still on `package:flutter/material.dart`, the
/// framework's messenger knows nothing of this page: snack bars show on the
/// page underneath, hidden until full screen closes, unless
/// `KitoPlayer.fullscreenBuilder` wraps this page in a framework `Scaffold`.
class KitoFullscreenPage extends StatefulWidget {
  /// Creates the full-screen page of [controller].
  const new({
    required this.controller,
    required this.theme,
    required this.strings,
    this.systemControls = KitoSystemControls.platform,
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

  /// The controller shown full screen.
  final KitoPlayerController controller;

  /// Theme of the player that opened the page.
  final KitoPlayerTheme theme;

  /// Texts of the player that opened the page.
  final KitoPlayerStrings strings;

  /// Device services of the player that opened the page.
  final KitoSystemControls systemControls;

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
  State<KitoFullscreenPage> createState() => _KitoFullscreenPageState();
}

class _KitoFullscreenPageState extends State<KitoFullscreenPage>
    with SingleTickerProviderStateMixin
    implements KitoFullscreenDrag {
  late final AnimationController _offset = AnimationController.unbounded(
    vsync: this,
  );

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  @override
  void update(double offset) {
    _offset
      ..stop()
      ..value = offset;
  }

  @override
  void end({required bool close}) {
    final theme = widget.theme;
    if (!close) {
      _offset.animateTo(0, duration: theme.fadeDuration, curve: theme.curve);
      return;
    }
    final height = MediaQuery.sizeOf(context).height;
    final controller = widget.controller;
    // Full screen closes once the video has left the screen. The future
    // never completes if the animation stops first: when a new swipe
    // catches the video, or when the page closes some other way.
    unawaited(
      _offset
          .animateTo(height, duration: theme.fadeDuration, curve: theme.curve)
          .then((_) {
            if (mounted) controller.exitFullscreen();
          }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return KitoPlayerScope(
      theme: theme,
      strings: widget.strings,
      systemControls: widget.systemControls,
      // A Scaffold of its own, on which the snack bars of a material_ui app
      // show, since the page hides those of the app's pages. The framework's
      // ScaffoldMessenger does not know it: see the class documentation.
      child: Scaffold(
        backgroundColor: theme.backgroundColor,
        body: KitoFullscreenDragScope(
          drag: this,
          child: ColoredBox(
            color: theme.backgroundColor,
            child: AnimatedBuilder(
              animation: _offset,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, _offset.value),
                child: child,
              ),
              child: KitoPlayerBody(
                controller: widget.controller,
                loadingBuilder: widget.loadingBuilder,
                errorBuilder: widget.errorBuilder,
                controlsBuilder: widget.controlsBuilder,
                endScreenBuilder: widget.endScreenBuilder,
                topBarActions: widget.topBarActions,
                bottomBarActions: widget.bottomBarActions,
                sideActions: widget.sideActions,
                sideInfo: widget.sideInfo,
                onNext: widget.onNext,
                thumbnailBuilder: widget.thumbnailBuilder,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
