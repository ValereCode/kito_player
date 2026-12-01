import 'dart:ui' show lerpDouble;

import 'package:kito_player/src/ui/kito_player_scope.dart';
import 'package:material_ui/material_ui.dart';

/// Appearance of the player: its colors and sizes.
///
/// Every player widget takes its values from here, never from constants, so
/// one theme restyles all of them. [KitoPlayerTheme.of] returns the theme in
/// effect. Provide one to a single player with `KitoPlayer.theme`, or to the
/// whole app as a [ThemeExtension] of `package:material_ui`:
///
/// ```dart
/// import 'package:material_ui/material_ui.dart';
///
/// MaterialApp(
///   theme: ThemeData(
///     extensions: const [KitoPlayerTheme(accent: Color(0xFF00E5FF))],
///   ),
/// );
/// ```
///
/// Apps still on `package:flutter/material.dart` cannot register it in their
/// `ThemeData`, whose classes differ: they pass it with `KitoPlayer.theme`
/// or a `KitoPlayerScope` instead.
@immutable
class KitoPlayerTheme extends ThemeExtension<KitoPlayerTheme> {
  /// Creates a theme. The defaults follow the YouTube look: red accent,
  /// white icons, black background.
  const new({
    this.accent = const Color(0xFFFF0000),
    this.iconColor = const Color(0xFFFFFFFF),
    this.textColor = const Color(0xFFFFFFFF),
    this.backgroundColor = const Color(0xFF000000),
    this.centerButtonColor = const Color(0x66000000),
    this.iconSize = 24,
    this.centerIconSize = 48,
    this.spinnerStrokeWidth = 3,
    this.spacing = 12,
  });

  /// Theme in effect at [context]: the one of the nearest `KitoPlayerScope`
  /// (set by `KitoPlayer.theme`), else the app's theme extension, else the
  /// defaults.
  factory of(BuildContext context) =>
      KitoPlayerScope.maybeOf(context)?.theme ??
      Theme.of(context).extension<KitoPlayerTheme>() ??
      const KitoPlayerTheme();

  /// Accent color, used by the loading spinner.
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

  /// Size of the control icons.
  final double iconSize;

  /// Size of the central play, pause and replay icon, and of the spinner.
  final double centerIconSize;

  /// Width of the loading spinner's stroke.
  final double spinnerStrokeWidth;

  /// Space between stacked elements, such as an error message and its
  /// button.
  final double spacing;

  @override
  KitoPlayerTheme copyWith({
    Color? accent,
    Color? iconColor,
    Color? textColor,
    Color? backgroundColor,
    Color? centerButtonColor,
    double? iconSize,
    double? centerIconSize,
    double? spinnerStrokeWidth,
    double? spacing,
  }) {
    return KitoPlayerTheme(
      accent: accent ?? this.accent,
      iconColor: iconColor ?? this.iconColor,
      textColor: textColor ?? this.textColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      centerButtonColor: centerButtonColor ?? this.centerButtonColor,
      iconSize: iconSize ?? this.iconSize,
      centerIconSize: centerIconSize ?? this.centerIconSize,
      spinnerStrokeWidth: spinnerStrokeWidth ?? this.spinnerStrokeWidth,
      spacing: spacing ?? this.spacing,
    );
  }

  @override
  KitoPlayerTheme lerp(covariant KitoPlayerTheme? other, double t) {
    if (other == null) return this;
    return KitoPlayerTheme(
      accent: Color.lerp(accent, other.accent, t) ?? other.accent,
      iconColor: Color.lerp(iconColor, other.iconColor, t) ?? other.iconColor,
      textColor: Color.lerp(textColor, other.textColor, t) ?? other.textColor,
      backgroundColor:
          Color.lerp(backgroundColor, other.backgroundColor, t) ??
          other.backgroundColor,
      centerButtonColor:
          Color.lerp(centerButtonColor, other.centerButtonColor, t) ??
          other.centerButtonColor,
      iconSize: lerpDouble(iconSize, other.iconSize, t) ?? other.iconSize,
      centerIconSize:
          lerpDouble(centerIconSize, other.centerIconSize, t) ??
          other.centerIconSize,
      spinnerStrokeWidth:
          lerpDouble(spinnerStrokeWidth, other.spinnerStrokeWidth, t) ??
          other.spinnerStrokeWidth,
      spacing: lerpDouble(spacing, other.spacing, t) ?? other.spacing,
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
      other.iconSize == iconSize &&
      other.centerIconSize == centerIconSize &&
      other.spinnerStrokeWidth == spinnerStrokeWidth &&
      other.spacing == spacing;

  @override
  int get hashCode => Object.hash(
    accent,
    iconColor,
    textColor,
    backgroundColor,
    centerButtonColor,
    iconSize,
    centerIconSize,
    spinnerStrokeWidth,
    spacing,
  );
}
