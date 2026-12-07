import 'dart:async';

import 'package:kito_player/src/core/kito_player_config.dart';
import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/core/kito_position_store.dart';
import 'package:kito_player/src/core/kito_system_controls.dart';
import 'package:kito_player/src/core/video_source.dart';
import 'package:kito_player/src/engine/player_engine.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_orientation.dart';
import 'package:kito_player/src/ui/fullscreen/kito_fullscreen_page.dart';
import 'package:kito_player/src/ui/kito_player_body.dart';
import 'package:kito_player/src/ui/kito_player_scope.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:kito_player/src/ui/seek_bar/kito_thumbnail.dart';
import 'package:material_ui/material_ui.dart';

/// Builds part of a player from its controller, such as
/// [KitoPlayer.loadingBuilder] or [KitoPlayer.controlsBuilder].
///
/// ```dart
/// KitoPlayer(
///   controller: controller,
///   loadingBuilder: (context, controller) => Stack(
///     fit: StackFit.expand,
///     children: [
///       Image.network(posterUrl, fit: BoxFit.cover),
///       const Center(child: KitoLoadingIndicator()),
///     ],
///   ),
/// );
/// ```
typedef KitoPlayerWidgetBuilder = Widget Function(
  BuildContext context,
  KitoPlayerController controller,
);

/// Wraps the full-screen page of a player: see [KitoPlayer.fullscreenBuilder].
///
/// ```dart
/// KitoPlayer(
///   source: source,
///   fullscreenBuilder: (context, page) => Material(
///     type: MaterialType.transparency,
///     child: Stack(
///       fit: StackFit.expand,
///       children: [page, const ChannelLogo()],
///     ),
///   ),
/// );
/// ```
typedef KitoFullscreenBuilder = Widget Function(
  BuildContext context,
  Widget page,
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
///
/// It keeps the screen on while the video plays, and as long as any player
/// plays: several players, as in a feed of pages, share the screen lock. Its
/// controller pauses the video when the app goes to the background, and the
/// player shows it full screen when the controller asks for it, turning the
/// device to suit the video. See [KitoPlayerConfig.keepScreenOn] and
/// [KitoPlayerConfig.pauseInBackground].
///
/// It speaks the language of the app's `Localizations`, English or French,
/// unless given [strings]. Its look comes from [theme], or the theme in
/// effect: try the presets of [KitoPlayerTheme].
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
    this.controlsBuilder,
    this.endScreenBuilder,
    this.topBarActions = const <Widget>[],
    this.bottomBarActions = const <Widget>[],
    this.sideActions = const <Widget>[],
    this.sideInfo,
    this.onNext,
    this.thumbnailBuilder,
    this.fullscreenBuilder,
    this.systemControls = KitoSystemControls.platform,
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

  /// Replaces the controls shown over the loaded video, `KitoControls` by
  /// default. The gestures on the video come with `KitoControls`: add a
  /// `KitoGestureLayer` under your own controls to keep them.
  final KitoPlayerWidgetBuilder? controlsBuilder;

  /// Replaces the controls once the video has ended, instead of the replay
  /// button and the [onNext] countdown. Never shown while
  /// `KitoPlayerConfig.loop` plays the video in a loop.
  final KitoPlayerWidgetBuilder? endScreenBuilder;

  /// Buttons added to the top bar of the default controls.
  final List<Widget> topBarActions;

  /// Buttons added to the bottom bar of the default controls.
  final List<Widget> bottomBarActions;

  /// Buttons stacked on the right of the video, as in YouTube Shorts, when
  /// the player is taller than wide: in full screen for a vertical video, or
  /// a tall player in your page. Usually `KitoSideAction`s, for actions such
  /// as repost, share or download:
  ///
  /// ```dart
  /// KitoPlayer(
  ///   source: VideoSource.file(status.path),
  ///   sideActions: [
  ///     KitoSideAction(
  ///       icon: const Icon(Icons.repeat_rounded),
  ///       label: 'Repost',
  ///       onPressed: () => repost(status),
  ///     ),
  ///     KitoSideAction(
  ///       icon: const Icon(Icons.download_rounded),
  ///       label: 'Download',
  ///       onPressed: () => download(status),
  ///     ),
  ///   ],
  ///   sideInfo: Text(status.author),
  /// );
  /// ```
  ///
  /// They stay on screen while the video plays and the other controls fade
  /// out, and make way for the preview while the progress bar is dragged.
  /// Rebuild the player with new ones to show a state, such as a check once
  /// the video is saved: the full-screen page follows. The default controls
  /// show them; pass them to `KitoControls` if you wrap it with
  /// [controlsBuilder].
  final List<Widget> sideActions;

  /// Shown at the bottom left of the video when the player is taller than
  /// wide, beside [sideActions]: an author, a caption, a date. Its texts take
  /// `KitoPlayerTheme.sideInfoTextStyle` unless styled otherwise.
  ///
  /// It keeps its own height, even as a `Column`, and is cut at the top when
  /// taller than the room above the bottom bar: give long captions a
  /// `maxLines`.
  final Widget? sideInfo;

  /// Starts the next video. When set, the end of the video shows an
  /// « Up next » countdown of `KitoPlayerConfig.nextCountdown` that calls
  /// it, unless the user cancels it.
  ///
  /// A video that `KitoPlayerConfig.loop` plays in a loop never ends, so it
  /// never calls it: the loop wins, as YouTube's « Loop video » turns
  /// autoplay off.
  ///
  /// Typically, rebuild the player with the next source:
  ///
  /// ```dart
  /// KitoPlayer(
  ///   source: playlist[index],
  ///   onNext: index + 1 < playlist.length
  ///       ? () => setState(() => index++)
  ///       : null,
  /// );
  /// ```
  final VoidCallback? onNext;

  /// Builds the preview image of a time while seeking, instead of the
  /// source's `thumbnails` sprite.
  final KitoThumbnailBuilder? thumbnailBuilder;

  /// Wraps the page that full screen shows, given as `page`. It runs each
  /// time the page builds, with this player's current parameters.
  ///
  /// The page is a `material_ui` `Scaffold`, which only the
  /// `ScaffoldMessenger` of `material_ui` knows. In an app still on
  /// `package:flutter/material.dart`, the app's snack bars therefore stay
  /// hidden under full screen: wrap the page in a `Scaffold` of the
  /// framework, and they show over it.
  ///
  /// ```dart
  /// // In an app on package:flutter/material.dart, with its own Scaffold.
  /// KitoPlayer(
  ///   source: source,
  ///   fullscreenBuilder: (context, page) => Scaffold(body: page),
  /// );
  /// ```
  ///
  /// It can also lay your own widgets over full screen, such as a logo.
  /// They sit outside the page's `Scaffold`: put them in a
  /// `Material(type: MaterialType.transparency)`, as in the example of
  /// [KitoFullscreenBuilder], or their texts take Flutter's fallback style,
  /// underlined in yellow.
  final KitoFullscreenBuilder? fullscreenBuilder;

  /// Keeps the screen on, drives full screen, and changes the brightness
  /// and volume for the gestures. The default uses the platform; replace it
  /// to customize these or in tests.
  final KitoSystemControls systemControls;

  @override
  State<KitoPlayer> createState() => _KitoPlayerState();
}

class _KitoPlayerState extends State<KitoPlayer> {
  late KitoPlayerController _controller;
  bool _ownsController = false;
  bool _playing = false;
  bool _fullscreen = false;
  _FullscreenRoute? _fullscreenRoute;

  /// The controls this player keeps the screen on with, while it does.
  KitoSystemControls? _screenOnControls;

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
      return;
    }
    if (!identical(widget.systemControls, oldWidget.systemControls)) {
      // Keep the screen on with the new controls from now on.
      _keepScreenOn(enabled: false);
      _updateScreen();
    }
    if (_fullscreenRoute case final route?) {
      // The full-screen page shows this player's actions and builders:
      // rebuild it with the new ones. It is no child of this player, so
      // after this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => route.refresh());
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
    _playing = _controller.value.isPlaying;
    _fullscreen = _controller.value.isFullscreen;
    _controller.addListener(_onControllerChanged);
    _updateScreen();
    unawaited(_controller.initialize());
  }

  void _detach() {
    final controller = _controller;
    final owned = _ownsController;
    final route = _fullscreenRoute;
    controller.removeListener(_onControllerChanged);
    _keepScreenOn(enabled: false);
    _fullscreenRoute = null;
    if (route == null) {
      if (owned) controller.dispose();
      return;
    }
    _restoreSystemUi(controller);
    // The navigator cannot change while this player is updated or disposed:
    // close the full-screen page after this frame, then release the
    // controller it still shows.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
      controller.exitFullscreen();
      if (owned) controller.dispose();
    });
  }

  void _onControllerChanged() {
    final value = _controller.value;
    if (value.isPlaying != _playing) {
      _playing = value.isPlaying;
      _updateScreen();
    }
    if (value.isFullscreen != _fullscreen) {
      _fullscreen = value.isFullscreen;
      if (_fullscreen) {
        _openFullscreen();
      } else {
        _closeFullscreen();
      }
    }
  }

  void _updateScreen() =>
      _keepScreenOn(enabled: _playing && _controller.config.keepScreenOn);

  void _keepScreenOn({required bool enabled}) {
    final held = _screenOnControls;
    if (enabled == (held != null)) return;
    if (held != null) {
      _screenOnControls = null;
      _ScreenOnRequests.release(held);
    } else {
      final controls = widget.systemControls;
      _screenOnControls = controls;
      _ScreenOnRequests.acquire(controls);
    }
  }

  void _openFullscreen() {
    if (_fullscreenRoute != null) return;
    final controller = _controller;
    final theme = widget.theme ?? KitoPlayerTheme.of(context);
    final strings = widget.strings ?? KitoPlayerStrings.of(context);
    unawaited(
      widget.systemControls.enterFullscreen(
        landscape: kitoFullscreenIsLandscape(
          controller.value,
          controller.config,
        ),
      ),
    );
    final route = _FullscreenRoute(
      transitionDuration: theme.fadeDuration,
      reverseTransitionDuration: theme.fadeDuration,
      // Reads this player's parameters each time the page builds.
      pageBuilder: (context, animation, secondaryAnimation) {
        final page = KitoFullscreenPage(
          controller: controller,
          theme: theme,
          strings: strings,
          systemControls: widget.systemControls,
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
        );
        return widget.fullscreenBuilder?.call(context, page) ?? page;
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    );
    _fullscreenRoute = route;
    unawaited(
      Navigator.of(
        context,
        rootNavigator: true,
      ).push(route).then((_) => _onFullscreenPopped(route)),
    );
  }

  /// The page was closed from outside, by the back button for instance.
  void _onFullscreenPopped(Route<void> route) {
    if (!identical(_fullscreenRoute, route)) return;
    _fullscreenRoute = null;
    _restoreSystemUi(_controller);
    _controller.exitFullscreen();
  }

  /// The controller left full screen: close the page.
  void _closeFullscreen() {
    final route = _fullscreenRoute;
    if (route == null) return;
    _fullscreenRoute = null;
    _restoreSystemUi(_controller);
    if (route.isActive) route.navigator?.removeRoute(route);
  }

  void _restoreSystemUi(KitoPlayerController controller) => unawaited(
    widget.systemControls.exitFullscreen(
      orientations: controller.config.orientationsAfterFullscreen,
      uiMode: controller.config.systemUiModeAfterFullscreen,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final outer = KitoPlayerScope.maybeOf(context);
    return KitoPlayerScope(
      theme: widget.theme ?? outer?.theme,
      strings: widget.strings ?? outer?.strings,
      systemControls: widget.systemControls,
      child: KitoValueSelector<KitoPlayerValue, bool>(
        listenable: _controller,
        selector: (value) => value.isFullscreen,
        // While full screen, the page shows the video: keep only the place.
        builder: (context, fullscreen) => KitoPlayerBody(
          controller: _controller,
          showContent: !fullscreen,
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
    );
  }
}

/// The players that want the screen kept on, counted per
/// [KitoSystemControls].
///
/// The screen lock belongs to the whole window, not to one player: when one
/// player leaves while another one plays, as when swiping from a video to
/// the next one, it must not let the screen sleep. Only the first request
/// turns the lock on and only the last release turns it off. Each
/// [KitoSystemControls] has its own count, so that custom controls, such as
/// those of a test, do not share it with [KitoSystemControls.platform].
abstract final class _ScreenOnRequests {
  static final Expando<int> _counts = Expando<int>('kito screen-on requests');

  static void acquire(KitoSystemControls controls) {
    final count = _counts[controls] ?? 0;
    _counts[controls] = count + 1;
    if (count == 0) unawaited(controls.keepScreenOn(enabled: true));
  }

  static void release(KitoSystemControls controls) {
    final count = _counts[controls] ?? 0;
    if (count == 0) return;
    _counts[controls] = count == 1 ? null : count - 1;
    if (count == 1) unawaited(controls.keepScreenOn(enabled: false));
  }
}

/// Route of the full-screen page, which [refresh] rebuilds with the current
/// parameters of the player that opened it.
class _FullscreenRoute extends PageRouteBuilder<void> {
  new({
    required super.pageBuilder,
    required super.transitionsBuilder,
    required super.transitionDuration,
    required super.reverseTransitionDuration,
  });

  /// Builds the page again, unless it has closed meanwhile.
  void refresh() {
    if (isActive) changedExternalState();
  }
}
