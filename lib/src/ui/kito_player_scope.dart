import 'package:flutter/widgets.dart';
import 'package:kito_player/src/core/kito_system_controls.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';

/// Gives the player widgets below it a [KitoPlayerTheme], the
/// [KitoPlayerStrings] and the [KitoSystemControls] they use.
///
/// `KitoPlayer` inserts one with its `theme`, `strings` and
/// `systemControls`. Add one yourself when you compose a player from Kito
/// widgets:
///
/// ```dart
/// KitoPlayerScope(
///   theme: const KitoPlayerTheme(accent: Color(0xFF00E5FF)),
///   child: KitoVideoView(controller: controller),
/// );
/// ```
///
/// A `null` value falls back to the app's theme extension for the theme, to
/// the built-in texts of the app's language for the strings, and to the
/// platform for the system controls.
class KitoPlayerScope extends InheritedWidget {
  /// Provides [theme], [strings] and [systemControls] to [child] and its
  /// descendants.
  const new({
    required super.child,
    this.theme,
    this.strings,
    this.systemControls,
    super.key,
  });

  /// Theme for the player widgets below, or `null` for the fallbacks.
  final KitoPlayerTheme? theme;

  /// Texts for the player widgets below, or `null` for the built-in texts of
  /// the app's language.
  final KitoPlayerStrings? strings;

  /// Device services for the player widgets below, or `null` for
  /// [KitoSystemControls.platform].
  final KitoSystemControls? systemControls;

  /// The nearest scope above [context], if any.
  static KitoPlayerScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KitoPlayerScope>();

  /// Device services in effect at [context].
  static KitoSystemControls systemControlsOf(BuildContext context) =>
      maybeOf(context)?.systemControls ?? KitoSystemControls.platform;

  @override
  bool updateShouldNotify(KitoPlayerScope oldWidget) =>
      theme != oldWidget.theme ||
      strings != oldWidget.strings ||
      systemControls != oldWidget.systemControls;
}
