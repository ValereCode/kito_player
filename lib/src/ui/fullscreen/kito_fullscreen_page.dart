import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_player.dart';
import 'package:kito_player/src/ui/kito_player_body.dart';
import 'package:kito_player/src/ui/kito_player_scope.dart';
import 'package:material_ui/material_ui.dart';

/// Page that a `KitoPlayer` opens for full screen: the same controller,
/// filling the screen, with the player's theme, texts and builders.
class KitoFullscreenPage extends StatelessWidget {
  /// Creates the full-screen page of [controller].
  const new({
    required this.controller,
    required this.theme,
    required this.strings,
    this.loadingBuilder,
    this.errorBuilder,
    this.controlsBuilder,
    this.topBarActions = const <Widget>[],
    this.bottomBarActions = const <Widget>[],
    super.key,
  });

  /// The controller shown full screen.
  final KitoPlayerController controller;

  /// Theme of the player that opened the page.
  final KitoPlayerTheme theme;

  /// Texts of the player that opened the page.
  final KitoPlayerStrings strings;

  /// See `KitoPlayer.loadingBuilder`.
  final KitoPlayerWidgetBuilder? loadingBuilder;

  /// See `KitoPlayer.errorBuilder`.
  final KitoPlayerWidgetBuilder? errorBuilder;

  /// See `KitoPlayer.controlsBuilder`.
  final KitoPlayerWidgetBuilder? controlsBuilder;

  /// See `KitoPlayer.topBarActions`.
  final List<Widget> topBarActions;

  /// See `KitoPlayer.bottomBarActions`.
  final List<Widget> bottomBarActions;

  @override
  Widget build(BuildContext context) {
    return KitoPlayerScope(
      theme: theme,
      strings: strings,
      child: ColoredBox(
        color: theme.backgroundColor,
        child: KitoPlayerBody(
          controller: controller,
          loadingBuilder: loadingBuilder,
          errorBuilder: errorBuilder,
          controlsBuilder: controlsBuilder,
          topBarActions: topBarActions,
          bottomBarActions: bottomBarActions,
        ),
      ),
    );
  }
}
