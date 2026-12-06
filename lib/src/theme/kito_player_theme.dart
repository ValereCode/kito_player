import 'dart:ui' show FontFeature, lerpDouble;

import 'package:kito_player/src/theme/kito_icons.dart';
import 'package:kito_player/src/ui/kito_player_scope.dart';
import 'package:material_ui/material_ui.dart';

/// Appearance of the player: its colors, sizes, text styles, icons and
/// timings.
///
/// Every player widget takes its values from here, never from constants, so
/// one theme restyles all of them. [KitoPlayerTheme.of] returns the theme in
/// effect. Three presets are ready: [KitoPlayerTheme.youtube], the default,
/// [KitoPlayerTheme.minimal] for players in lists, and
/// [KitoPlayerTheme.cinematic]. Start from one and adjust it with
/// [copyWith]:
///
/// ```dart
/// KitoPlayer(
///   source: source,
///   theme: const KitoPlayerTheme.cinematic().copyWith(sheetRadius: 28),
/// );
/// ```
///
/// Provide a theme to a single player with `KitoPlayer.theme`, as above, or
/// to the whole app as a [ThemeExtension] of `package:material_ui`:
///
/// ```dart
/// import 'package:material_ui/material_ui.dart';
///
/// MaterialApp(
///   theme: ThemeData(
///     extensions: const [KitoPlayerTheme.youtube(accent: Color(0xFF3EA6FF))],
///   ),
/// );
/// ```
///
/// Apps still on `package:flutter/material.dart` cannot register it in their
/// `ThemeData`, whose classes differ: they pass it with `KitoPlayer.theme`
/// or a `KitoPlayerScope` instead.
@immutable
class KitoPlayerTheme extends ThemeExtension<KitoPlayerTheme> {
  /// Creates a theme. The defaults are those of [KitoPlayerTheme.youtube]:
  /// red accent, white rounded icons, black gradients over the video.
  const new({
    this.accent = const Color(0xFFFF0000),
    this.iconColor = const Color(0xFFFFFFFF),
    this.textColor = const Color(0xFFFFFFFF),
    this.backgroundColor = const Color(0xFF000000),
    this.centerButtonColor = const Color(0x66000000),
    this.trackColor = const Color(0x4DFFFFFF),
    this.bufferColor = const Color(0x80FFFFFF),
    this.scrimGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0x99000000),
        Color(0x00000000),
        Color(0x00000000),
        Color(0xB3000000),
      ],
      stops: [0, 0.3, 0.6, 1],
    ),
    this.rippleColor = const Color(0x33FFFFFF),
    this.sheetBackground = const Color(0xFF212121),
    this.sheetBarrierColor = const Color(0x80000000),
    this.sheetControlColor = const Color(0xFF3D3D3D),
    this.sheetBorder = BorderSide.none,
    this.subtitleBackgroundColor = const Color(0xBF000000),
    this.thumbnailBorderColor = const Color(0xFFFFFFFF),
    this.sideActionBackground = const Color(0x66000000),
    this.iconSize = 24,
    this.centerIconSize = 48,
    this.seekIconSize = 32,
    this.sideActionIconSize = 28,
    this.trackHeight = 3,
    this.trackHeightActive = 5,
    this.thumbRadius = 6,
    this.thumbRadiusActive = 9,
    this.miniProgressHeight = 2,
    this.gaugeLength = 120,
    this.gaugeThickness = 4,
    this.chapterGap = 2,
    this.sheetRadius = 16,
    this.sheetMaxWidth = 560,
    this.sheetHandleSize = const Size(36, 4),
    this.sheetBlurSigma = 0,
    this.subtitleRadius = 4,
    this.thumbnailWidth = 160,
    this.thumbnailBorderWidth = 2,
    this.thumbnailRadius = 4,
    this.spinnerStrokeWidth = 3,
    this.spacing = 12,
    this.buttonPadding = const EdgeInsets.all(8),
    this.barPadding = const EdgeInsets.symmetric(horizontal: 8),
    this.subtitlePadding = const EdgeInsets.symmetric(
      horizontal: 8,
      vertical: 2,
    ),
    this.timeTextStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 13,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    this.titleTextStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 16,
      fontWeight: FontWeight.w500,
    ),
    this.gestureLabelStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 14,
      fontWeight: FontWeight.w600,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    this.sheetTextStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 15,
    ),
    this.sheetValueTextStyle = const TextStyle(
      color: Color(0xB3FFFFFF),
      fontSize: 14,
    ),
    this.sheetHeadlineTextStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 24,
      fontWeight: FontWeight.w500,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    this.subtitleTextStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 16,
      height: 1.3,
    ),
    this.sideActionTextStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 12,
      fontWeight: FontWeight.w500,
      shadows: [Shadow(color: Color(0x99000000), blurRadius: 4)],
    ),
    this.sideInfoTextStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 14,
      height: 1.3,
      shadows: [Shadow(color: Color(0x99000000), blurRadius: 4)],
    ),
    this.fadeDuration = const Duration(milliseconds: 200),
    this.autoHideDelay = const Duration(seconds: 3),
    this.toastDuration = const Duration(seconds: 1),
    this.curve = Curves.easeOutCubic,
    this.showSeekButtons = false,
    this.icons = const KitoIcons(),
  });

  /// The YouTube look, and the default: white rounded icons, black gradients
  /// over the video, the play button alone in the middle, and an [accent],
  /// red unless set, on the progress bar.
  ///
  /// ```dart
  /// KitoPlayer(
  ///   source: source,
  ///   theme: const KitoPlayerTheme.youtube(accent: Color(0xFF3EA6FF)),
  /// );
  /// ```
  const new youtube({Color accent = const Color(0xFFFF0000)})
    : this(accent: accent);

  /// A light look for players embedded in lists and feeds: a thin progress
  /// bar whose thumb shows only while it is touched, smaller icons and softer
  /// gradients. The [accent] is white unless set.
  ///
  /// ```dart
  /// ListView(
  ///   children: [
  ///     for (final source in sources)
  ///       KitoPlayer(source: source, theme: const KitoPlayerTheme.minimal()),
  ///   ],
  /// );
  /// ```
  const new minimal({Color accent = const Color(0xFFFFFFFF)})
    : this(
        accent: accent,
        scrimGradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x66000000),
            Color(0x00000000),
            Color(0x00000000),
            Color(0x8C000000),
          ],
          stops: [0, 0.25, 0.65, 1],
        ),
        iconSize: 20,
        centerIconSize: 40,
        sideActionIconSize: 24,
        trackHeight: 2,
        trackHeightActive: 4,
        thumbRadius: 0,
        thumbRadiusActive: 7,
        titleTextStyle: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      );

  /// A glassy look with a neon [accent], cyan unless set: the menus blur the
  /// video behind them and get a thin light border, the central and side
  /// buttons turn translucent, deeper gradients frame the picture and the
  /// preview images take the accent as border.
  ///
  /// ```dart
  /// KitoPlayer(
  ///   source: source,
  ///   theme: const KitoPlayerTheme.cinematic(accent: Color(0xFFFF2BD6)),
  /// );
  /// ```
  const new cinematic({Color accent = const Color(0xFF00E5FF)})
    : this(
        accent: accent,
        centerButtonColor: const Color(0x33FFFFFF),
        scrimGradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xB3000000),
            Color(0x00000000),
            Color(0x00000000),
            Color(0xD9000000),
          ],
          stops: [0, 0.35, 0.55, 1],
        ),
        rippleColor: const Color(0x26FFFFFF),
        sheetBackground: const Color(0x8C16161E),
        sheetBarrierColor: const Color(0x26000000),
        sheetControlColor: const Color(0x1FFFFFFF),
        sheetBorder: const BorderSide(color: Color(0x40FFFFFF)),
        thumbnailBorderColor: accent,
        sideActionBackground: const Color(0x33FFFFFF),
        sheetRadius: 24,
        sheetBlurSigma: 24,
        titleTextStyle: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      );

  /// Theme in effect at [context]: the one of the nearest `KitoPlayerScope`
  /// (set by `KitoPlayer.theme`), else the app's theme extension, else the
  /// defaults.
  factory of(BuildContext context) =>
      KitoPlayerScope.maybeOf(context)?.theme ??
      Theme.of(context).extension<KitoPlayerTheme>() ??
      const KitoPlayerTheme();

  /// Accent color: progress, thumb, loading spinner.
  final Color accent;

  /// Color of the control icons.
  final Color iconColor;

  /// Color of the texts drawn over the video.
  final Color textColor;

  /// Color around the video, where it does not fill the player.
  final Color backgroundColor;

  /// Background of the central play button, so that it stays readable over
  /// light frames.
  final Color centerButtonColor;

  /// Color of the progress bar's track.
  final Color trackColor;

  /// Color of the loaded part of the progress bar.
  final Color bufferColor;

  /// Darkens the top and bottom of the video behind the controls, so that
  /// they stay readable without veiling the whole picture.
  final Gradient scrimGradient;

  /// Color of the half-circle ripple shown on the side of a double tap.
  final Color rippleColor;

  /// Background of the settings and chapters menus.
  final Color sheetBackground;

  /// Shade over the player while a menu is open.
  final Color sheetBarrierColor;

  /// Background of the buttons and choices inside a menu, such as the speed
  /// shortcuts.
  final Color sheetControlColor;

  /// Outline of the menus, none by default. The cinematic preset draws a
  /// thin light one.
  final BorderSide sheetBorder;

  /// Box behind the subtitles.
  final Color subtitleBackgroundColor;

  /// Border of the preview image above the progress bar.
  final Color thumbnailBorderColor;

  /// Round background of the `KitoSideAction` buttons, so that they stay
  /// readable over light frames.
  final Color sideActionBackground;

  /// Size of the control icons.
  final double iconSize;

  /// Size of the central play, pause and replay icon, and of the spinner.
  final double centerIconSize;

  /// Size of the backward and forward icons.
  final double seekIconSize;

  /// Size of the `KitoSideAction` icons.
  final double sideActionIconSize;

  /// Height of the progress bar's track at rest.
  final double trackHeight;

  /// Height of the progress bar's track while it is touched.
  final double trackHeightActive;

  /// Radius of the progress bar's thumb at rest.
  final double thumbRadius;

  /// Radius of the progress bar's thumb while it is dragged.
  final double thumbRadiusActive;

  /// Height of the progress line shown while the controls are hidden.
  final double miniProgressHeight;

  /// Length of the brightness and volume gauges.
  final double gaugeLength;

  /// Thickness of the brightness and volume gauges.
  final double gaugeThickness;

  /// Space between the chapters of the progress bar.
  final double chapterGap;

  /// Radius of the top corners of the menus.
  final double sheetRadius;

  /// Widest the menus get, on a wide screen.
  final double sheetMaxWidth;

  /// Size of the handle at the top of the menus.
  final Size sheetHandleSize;

  /// How much the menus blur what is behind them, as the standard deviation
  /// of the blur in logical pixels. `0`, the default, blurs nothing; with a
  /// blur, give [sheetBackground] some transparency so that it shows.
  final double sheetBlurSigma;

  /// Corner radius of the box behind the subtitles.
  final double subtitleRadius;

  /// Width of the preview image shown while seeking; its height follows the
  /// image's aspect ratio.
  final double thumbnailWidth;

  /// Width of the preview image's border.
  final double thumbnailBorderWidth;

  /// Corner radius of the preview image.
  final double thumbnailRadius;

  /// Width of the loading spinner's stroke.
  final double spinnerStrokeWidth;

  /// Space between stacked or neighboring elements.
  final double spacing;

  /// Padding inside the control buttons.
  final EdgeInsetsGeometry buttonPadding;

  /// Padding of the top and bottom bars of the controls.
  final EdgeInsetsGeometry barPadding;

  /// Padding inside the box behind the subtitles.
  final EdgeInsetsGeometry subtitlePadding;

  /// Style of the time, `1:23 / 10:45`. Tabular figures keep it from
  /// shaking as it changes.
  final TextStyle timeTextStyle;

  /// Style of the video title in the top bar.
  final TextStyle titleTextStyle;

  /// Style of the labels shown by gestures: seconds skipped, speed, target
  /// time, zoom.
  final TextStyle gestureLabelStyle;

  /// Style of the entries of the menus.
  final TextStyle sheetTextStyle;

  /// Style of the current values shown in the menus, such as `Auto (720p)`.
  final TextStyle sheetValueTextStyle;

  /// Style of a value a menu puts forward, such as the speed above its
  /// slider.
  final TextStyle sheetHeadlineTextStyle;

  /// Style of the subtitles.
  final TextStyle subtitleTextStyle;

  /// Style of the labels under the `KitoSideAction` buttons. Its shadow
  /// keeps them readable over light frames.
  final TextStyle sideActionTextStyle;

  /// Default style of the texts of `KitoPlayer.sideInfo`, at the bottom left
  /// of a tall player. Its shadow keeps them readable over light frames.
  final TextStyle sideInfoTextStyle;

  /// Duration of the controls' fade and of the progress bar's animations.
  final Duration fadeDuration;

  /// How long the controls stay visible during playback without a touch.
  /// They never hide while the video is paused.
  final Duration autoHideDelay;

  /// How long a short message, such as the zoom mode, stays on screen.
  final Duration toastDuration;

  /// Easing curve of the player's animations.
  final Curve curve;

  /// Whether the controls show backward and forward buttons, two
  /// `KitoSeekButton`s, around the play button. Off by default, as in the
  /// YouTube app, where a double tap on either side seeks instead; turn them
  /// on with `copyWith(showSeekButtons: true)`.
  final bool showSeekButtons;

  /// Icons of the player.
  final KitoIcons icons;

  @override
  KitoPlayerTheme copyWith({
    Color? accent,
    Color? iconColor,
    Color? textColor,
    Color? backgroundColor,
    Color? centerButtonColor,
    Color? trackColor,
    Color? bufferColor,
    Gradient? scrimGradient,
    Color? rippleColor,
    Color? sheetBackground,
    Color? sheetBarrierColor,
    Color? sheetControlColor,
    BorderSide? sheetBorder,
    Color? subtitleBackgroundColor,
    Color? thumbnailBorderColor,
    Color? sideActionBackground,
    double? iconSize,
    double? centerIconSize,
    double? seekIconSize,
    double? sideActionIconSize,
    double? trackHeight,
    double? trackHeightActive,
    double? thumbRadius,
    double? thumbRadiusActive,
    double? miniProgressHeight,
    double? gaugeLength,
    double? gaugeThickness,
    double? chapterGap,
    double? sheetRadius,
    double? sheetMaxWidth,
    Size? sheetHandleSize,
    double? sheetBlurSigma,
    double? subtitleRadius,
    double? thumbnailWidth,
    double? thumbnailBorderWidth,
    double? thumbnailRadius,
    double? spinnerStrokeWidth,
    double? spacing,
    EdgeInsetsGeometry? buttonPadding,
    EdgeInsetsGeometry? barPadding,
    EdgeInsetsGeometry? subtitlePadding,
    TextStyle? timeTextStyle,
    TextStyle? titleTextStyle,
    TextStyle? gestureLabelStyle,
    TextStyle? sheetTextStyle,
    TextStyle? sheetValueTextStyle,
    TextStyle? sheetHeadlineTextStyle,
    TextStyle? subtitleTextStyle,
    TextStyle? sideActionTextStyle,
    TextStyle? sideInfoTextStyle,
    Duration? fadeDuration,
    Duration? autoHideDelay,
    Duration? toastDuration,
    Curve? curve,
    bool? showSeekButtons,
    KitoIcons? icons,
  }) {
    return KitoPlayerTheme(
      accent: accent ?? this.accent,
      iconColor: iconColor ?? this.iconColor,
      textColor: textColor ?? this.textColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      centerButtonColor: centerButtonColor ?? this.centerButtonColor,
      trackColor: trackColor ?? this.trackColor,
      bufferColor: bufferColor ?? this.bufferColor,
      scrimGradient: scrimGradient ?? this.scrimGradient,
      rippleColor: rippleColor ?? this.rippleColor,
      sheetBackground: sheetBackground ?? this.sheetBackground,
      sheetBarrierColor: sheetBarrierColor ?? this.sheetBarrierColor,
      sheetControlColor: sheetControlColor ?? this.sheetControlColor,
      sheetBorder: sheetBorder ?? this.sheetBorder,
      subtitleBackgroundColor:
          subtitleBackgroundColor ?? this.subtitleBackgroundColor,
      thumbnailBorderColor: thumbnailBorderColor ?? this.thumbnailBorderColor,
      sideActionBackground: sideActionBackground ?? this.sideActionBackground,
      iconSize: iconSize ?? this.iconSize,
      centerIconSize: centerIconSize ?? this.centerIconSize,
      seekIconSize: seekIconSize ?? this.seekIconSize,
      sideActionIconSize: sideActionIconSize ?? this.sideActionIconSize,
      trackHeight: trackHeight ?? this.trackHeight,
      trackHeightActive: trackHeightActive ?? this.trackHeightActive,
      thumbRadius: thumbRadius ?? this.thumbRadius,
      thumbRadiusActive: thumbRadiusActive ?? this.thumbRadiusActive,
      miniProgressHeight: miniProgressHeight ?? this.miniProgressHeight,
      gaugeLength: gaugeLength ?? this.gaugeLength,
      gaugeThickness: gaugeThickness ?? this.gaugeThickness,
      chapterGap: chapterGap ?? this.chapterGap,
      sheetRadius: sheetRadius ?? this.sheetRadius,
      sheetMaxWidth: sheetMaxWidth ?? this.sheetMaxWidth,
      sheetHandleSize: sheetHandleSize ?? this.sheetHandleSize,
      sheetBlurSigma: sheetBlurSigma ?? this.sheetBlurSigma,
      subtitleRadius: subtitleRadius ?? this.subtitleRadius,
      thumbnailWidth: thumbnailWidth ?? this.thumbnailWidth,
      thumbnailBorderWidth: thumbnailBorderWidth ?? this.thumbnailBorderWidth,
      thumbnailRadius: thumbnailRadius ?? this.thumbnailRadius,
      spinnerStrokeWidth: spinnerStrokeWidth ?? this.spinnerStrokeWidth,
      spacing: spacing ?? this.spacing,
      buttonPadding: buttonPadding ?? this.buttonPadding,
      barPadding: barPadding ?? this.barPadding,
      subtitlePadding: subtitlePadding ?? this.subtitlePadding,
      timeTextStyle: timeTextStyle ?? this.timeTextStyle,
      titleTextStyle: titleTextStyle ?? this.titleTextStyle,
      gestureLabelStyle: gestureLabelStyle ?? this.gestureLabelStyle,
      sheetTextStyle: sheetTextStyle ?? this.sheetTextStyle,
      sheetValueTextStyle: sheetValueTextStyle ?? this.sheetValueTextStyle,
      sheetHeadlineTextStyle:
          sheetHeadlineTextStyle ?? this.sheetHeadlineTextStyle,
      subtitleTextStyle: subtitleTextStyle ?? this.subtitleTextStyle,
      sideActionTextStyle: sideActionTextStyle ?? this.sideActionTextStyle,
      sideInfoTextStyle: sideInfoTextStyle ?? this.sideInfoTextStyle,
      fadeDuration: fadeDuration ?? this.fadeDuration,
      autoHideDelay: autoHideDelay ?? this.autoHideDelay,
      toastDuration: toastDuration ?? this.toastDuration,
      curve: curve ?? this.curve,
      showSeekButtons: showSeekButtons ?? this.showSeekButtons,
      icons: icons ?? this.icons,
    );
  }

  @override
  KitoPlayerTheme lerp(covariant KitoPlayerTheme? other, double t) {
    // Blending gradients or text styles rebuilds them: return the end themes
    // themselves, so that an animation lands exactly on its target.
    if (other == null || t <= 0) return this;
    if (t >= 1) return other;
    Color color(Color a, Color b) => Color.lerp(a, b, t) ?? b;
    double size(double a, double b) => lerpDouble(a, b, t) ?? b;
    // Durations, curves, switches and icons cannot be blended: they switch
    // halfway.
    final second = t >= 0.5;
    return KitoPlayerTheme(
      accent: color(accent, other.accent),
      iconColor: color(iconColor, other.iconColor),
      textColor: color(textColor, other.textColor),
      backgroundColor: color(backgroundColor, other.backgroundColor),
      centerButtonColor: color(centerButtonColor, other.centerButtonColor),
      trackColor: color(trackColor, other.trackColor),
      bufferColor: color(bufferColor, other.bufferColor),
      scrimGradient:
          Gradient.lerp(scrimGradient, other.scrimGradient, t) ??
          other.scrimGradient,
      rippleColor: color(rippleColor, other.rippleColor),
      sheetBackground: color(sheetBackground, other.sheetBackground),
      sheetBarrierColor: color(sheetBarrierColor, other.sheetBarrierColor),
      sheetControlColor: color(sheetControlColor, other.sheetControlColor),
      sheetBorder: BorderSide.lerp(sheetBorder, other.sheetBorder, t),
      subtitleBackgroundColor: color(
        subtitleBackgroundColor,
        other.subtitleBackgroundColor,
      ),
      thumbnailBorderColor: color(
        thumbnailBorderColor,
        other.thumbnailBorderColor,
      ),
      sideActionBackground: color(
        sideActionBackground,
        other.sideActionBackground,
      ),
      iconSize: size(iconSize, other.iconSize),
      centerIconSize: size(centerIconSize, other.centerIconSize),
      seekIconSize: size(seekIconSize, other.seekIconSize),
      sideActionIconSize: size(sideActionIconSize, other.sideActionIconSize),
      trackHeight: size(trackHeight, other.trackHeight),
      trackHeightActive: size(trackHeightActive, other.trackHeightActive),
      thumbRadius: size(thumbRadius, other.thumbRadius),
      thumbRadiusActive: size(thumbRadiusActive, other.thumbRadiusActive),
      miniProgressHeight: size(miniProgressHeight, other.miniProgressHeight),
      gaugeLength: size(gaugeLength, other.gaugeLength),
      gaugeThickness: size(gaugeThickness, other.gaugeThickness),
      chapterGap: size(chapterGap, other.chapterGap),
      sheetRadius: size(sheetRadius, other.sheetRadius),
      sheetMaxWidth: size(sheetMaxWidth, other.sheetMaxWidth),
      sheetHandleSize:
          Size.lerp(sheetHandleSize, other.sheetHandleSize, t) ??
          other.sheetHandleSize,
      sheetBlurSigma: size(sheetBlurSigma, other.sheetBlurSigma),
      subtitleRadius: size(subtitleRadius, other.subtitleRadius),
      thumbnailWidth: size(thumbnailWidth, other.thumbnailWidth),
      thumbnailBorderWidth: size(
        thumbnailBorderWidth,
        other.thumbnailBorderWidth,
      ),
      thumbnailRadius: size(thumbnailRadius, other.thumbnailRadius),
      spinnerStrokeWidth: size(spinnerStrokeWidth, other.spinnerStrokeWidth),
      spacing: size(spacing, other.spacing),
      buttonPadding:
          EdgeInsetsGeometry.lerp(buttonPadding, other.buttonPadding, t) ??
          other.buttonPadding,
      barPadding:
          EdgeInsetsGeometry.lerp(barPadding, other.barPadding, t) ??
          other.barPadding,
      subtitlePadding:
          EdgeInsetsGeometry.lerp(subtitlePadding, other.subtitlePadding, t) ??
          other.subtitlePadding,
      timeTextStyle:
          TextStyle.lerp(timeTextStyle, other.timeTextStyle, t) ??
          other.timeTextStyle,
      titleTextStyle:
          TextStyle.lerp(titleTextStyle, other.titleTextStyle, t) ??
          other.titleTextStyle,
      gestureLabelStyle:
          TextStyle.lerp(gestureLabelStyle, other.gestureLabelStyle, t) ??
          other.gestureLabelStyle,
      sheetTextStyle:
          TextStyle.lerp(sheetTextStyle, other.sheetTextStyle, t) ??
          other.sheetTextStyle,
      sheetValueTextStyle:
          TextStyle.lerp(sheetValueTextStyle, other.sheetValueTextStyle, t) ??
          other.sheetValueTextStyle,
      sheetHeadlineTextStyle:
          TextStyle.lerp(
            sheetHeadlineTextStyle,
            other.sheetHeadlineTextStyle,
            t,
          ) ??
          other.sheetHeadlineTextStyle,
      subtitleTextStyle:
          TextStyle.lerp(subtitleTextStyle, other.subtitleTextStyle, t) ??
          other.subtitleTextStyle,
      sideActionTextStyle:
          TextStyle.lerp(sideActionTextStyle, other.sideActionTextStyle, t) ??
          other.sideActionTextStyle,
      sideInfoTextStyle:
          TextStyle.lerp(sideInfoTextStyle, other.sideInfoTextStyle, t) ??
          other.sideInfoTextStyle,
      fadeDuration: second ? other.fadeDuration : fadeDuration,
      autoHideDelay: second ? other.autoHideDelay : autoHideDelay,
      toastDuration: second ? other.toastDuration : toastDuration,
      curve: second ? other.curve : curve,
      showSeekButtons: second ? other.showSeekButtons : showSeekButtons,
      icons: second ? other.icons : icons,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is KitoPlayerTheme &&
      other.accent == accent &&
      other.iconColor == iconColor &&
      other.textColor == textColor &&
      other.backgroundColor == backgroundColor &&
      other.centerButtonColor == centerButtonColor &&
      other.trackColor == trackColor &&
      other.bufferColor == bufferColor &&
      other.scrimGradient == scrimGradient &&
      other.rippleColor == rippleColor &&
      other.sheetBackground == sheetBackground &&
      other.sheetBarrierColor == sheetBarrierColor &&
      other.sheetControlColor == sheetControlColor &&
      other.sheetBorder == sheetBorder &&
      other.subtitleBackgroundColor == subtitleBackgroundColor &&
      other.thumbnailBorderColor == thumbnailBorderColor &&
      other.sideActionBackground == sideActionBackground &&
      other.iconSize == iconSize &&
      other.centerIconSize == centerIconSize &&
      other.seekIconSize == seekIconSize &&
      other.sideActionIconSize == sideActionIconSize &&
      other.trackHeight == trackHeight &&
      other.trackHeightActive == trackHeightActive &&
      other.thumbRadius == thumbRadius &&
      other.thumbRadiusActive == thumbRadiusActive &&
      other.miniProgressHeight == miniProgressHeight &&
      other.gaugeLength == gaugeLength &&
      other.gaugeThickness == gaugeThickness &&
      other.chapterGap == chapterGap &&
      other.sheetRadius == sheetRadius &&
      other.sheetMaxWidth == sheetMaxWidth &&
      other.sheetHandleSize == sheetHandleSize &&
      other.sheetBlurSigma == sheetBlurSigma &&
      other.subtitleRadius == subtitleRadius &&
      other.thumbnailWidth == thumbnailWidth &&
      other.thumbnailBorderWidth == thumbnailBorderWidth &&
      other.thumbnailRadius == thumbnailRadius &&
      other.spinnerStrokeWidth == spinnerStrokeWidth &&
      other.spacing == spacing &&
      other.buttonPadding == buttonPadding &&
      other.barPadding == barPadding &&
      other.subtitlePadding == subtitlePadding &&
      other.timeTextStyle == timeTextStyle &&
      other.titleTextStyle == titleTextStyle &&
      other.gestureLabelStyle == gestureLabelStyle &&
      other.sheetTextStyle == sheetTextStyle &&
      other.sheetValueTextStyle == sheetValueTextStyle &&
      other.sheetHeadlineTextStyle == sheetHeadlineTextStyle &&
      other.subtitleTextStyle == subtitleTextStyle &&
      other.sideActionTextStyle == sideActionTextStyle &&
      other.sideInfoTextStyle == sideInfoTextStyle &&
      other.fadeDuration == fadeDuration &&
      other.autoHideDelay == autoHideDelay &&
      other.toastDuration == toastDuration &&
      other.curve == curve &&
      other.showSeekButtons == showSeekButtons &&
      other.icons == icons;

  @override
  int get hashCode => Object.hashAll([
    accent,
    iconColor,
    textColor,
    backgroundColor,
    centerButtonColor,
    trackColor,
    bufferColor,
    scrimGradient,
    rippleColor,
    sheetBackground,
    sheetBarrierColor,
    sheetControlColor,
    sheetBorder,
    subtitleBackgroundColor,
    thumbnailBorderColor,
    sideActionBackground,
    iconSize,
    centerIconSize,
    seekIconSize,
    sideActionIconSize,
    trackHeight,
    trackHeightActive,
    thumbRadius,
    thumbRadiusActive,
    miniProgressHeight,
    gaugeLength,
    gaugeThickness,
    chapterGap,
    sheetRadius,
    sheetMaxWidth,
    sheetHandleSize,
    sheetBlurSigma,
    subtitleRadius,
    thumbnailWidth,
    thumbnailBorderWidth,
    thumbnailRadius,
    spinnerStrokeWidth,
    spacing,
    buttonPadding,
    barPadding,
    subtitlePadding,
    timeTextStyle,
    titleTextStyle,
    gestureLabelStyle,
    sheetTextStyle,
    sheetValueTextStyle,
    sheetHeadlineTextStyle,
    subtitleTextStyle,
    sideActionTextStyle,
    sideInfoTextStyle,
    fadeDuration,
    autoHideDelay,
    toastDuration,
    curve,
    showSeekButtons,
    icons,
  ]);
}
