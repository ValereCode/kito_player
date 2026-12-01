import 'package:flutter/widgets.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';

/// Gives the player widgets below it a [KitoPlayerTheme] and
/// [KitoPlayerStrings].
///
/// `KitoPlayer` inserts one with its `theme` and `strings`. Add one yourself
/// when you compose a player from Kito widgets:
///
/// ```dart
/// KitoPlayerScope(
///   theme: const KitoPlayerTheme(accent: Color(0xFF00E5FF)),
///   child: KitoVideoView(controller: controller),
/// );
/// ```
///
/// A `null` value falls back to the app's theme extension for the theme,
/// then to the defaults.
class KitoPlayerScope extends InheritedWidget {
  /// Provides [theme] and [strings] to [child] and its descendants.
  const new({required super.child, this.theme, this.strings, super.key});

  /// Theme for the player widgets below, or `null` for the fallbacks.
  final KitoPlayerTheme? theme;

  /// Texts for the player widgets below, or `null` for the defaults.
  final KitoPlayerStrings? strings;

  /// The nearest scope above [context], if any.
  static KitoPlayerScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KitoPlayerScope>();

  @override
  bool updateShouldNotify(KitoPlayerScope oldWidget) =>
      theme != oldWidget.theme || strings != oldWidget.strings;
}
