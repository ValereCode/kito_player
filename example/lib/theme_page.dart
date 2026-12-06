import 'package:kito_player/kito_player.dart';
import 'package:kito_player_example/demo_media.dart';
import 'package:material_ui/material_ui.dart';

/// Les trois presets de `KitoPlayerTheme`, un thème à soi avec ses propres
/// icônes, et la langue du lecteur, à changer pendant la lecture.
class ThemePage extends StatefulWidget {
  /// Crée la page des thèmes et des traductions.
  const new({super.key});

  @override
  State<ThemePage> createState() => _ThemePageState();
}

enum _Look { youtube, minimal, cinematic, custom }

enum _Language { auto, english, french }

/// Un thème à soi : un preset ajusté par `copyWith`, avec les boutons ±10 s
/// remis et ses propres icônes.
final _custom = const KitoPlayerTheme.youtube(accent: Color(0xFF3EA6FF))
    .copyWith(
      sheetRadius: 28,
      showSeekButtons: true,
      icons: const KitoIcons(
        play: Icons.play_circle_fill_rounded,
        pause: Icons.pause_circle_filled_rounded,
        fullscreen: Icons.open_in_full_rounded,
        exitFullscreen: Icons.close_fullscreen_rounded,
        settings: Icons.tune_rounded,
      ),
    );

class _ThemePageState extends State<ThemePage> {
  late final KitoPlayerController _controller = KitoPlayerController(
    source: bigBuckBunny,
    config: const KitoPlayerConfig(autoPlay: true),
  );
  _Look _look = _Look.youtube;
  _Language _language = _Language.auto;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  KitoPlayerTheme get _theme => switch (_look) {
    _Look.youtube => const KitoPlayerTheme.youtube(),
    _Look.minimal => const KitoPlayerTheme.minimal(),
    _Look.cinematic => const KitoPlayerTheme.cinematic(),
    _Look.custom => _custom,
  };

  /// `null` : le lecteur prend la langue de l'app.
  KitoPlayerStrings? get _strings => switch (_language) {
    _Language.auto => null,
    _Language.english => KitoPlayerStrings.en,
    _Language.french => KitoPlayerStrings.fr,
  };

  (String, String) get _lookDetail => switch (_look) {
    _Look.youtube => (
      'KitoPlayerTheme.youtube()',
      'Le défaut : accent rouge, icônes blanches arrondies, dégradés noirs.',
    ),
    _Look.minimal => (
      'KitoPlayerTheme.minimal()',
      'Pour les lecteurs dans une liste : barre fine, curseur visible au '
          'toucher seulement, icônes plus petites.',
    ),
    _Look.cinematic => (
      'KitoPlayerTheme.cinematic()',
      'Menus translucides qui floutent la vidéo, bordure fine, accent néon. '
          'Ouvre ⚙ pour le voir.',
    ),
    _Look.custom => (
      'KitoPlayerTheme.youtube(accent: …)\n'
          '  .copyWith(\n'
          '    showSeekButtons: true,\n'
          '    icons: KitoIcons(…),\n'
          '  )',
      'Un preset ajusté : accent bleu, menus plus arrondis, boutons ±10 s '
          'remis, et ses propres icônes de lecture, de plein écran et de '
          'réglages.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (code, detail) = _lookDetail;
    final locale = Localizations.localeOf(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Thème et traductions')),
      body: ListView(
        children: [
          KitoPlayer(controller: _controller, theme: _theme, strings: _strings),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Thème', style: textTheme.titleSmall),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<_Look>(
              segments: const [
                ButtonSegment(value: _Look.youtube, label: Text('YouTube')),
                ButtonSegment(value: _Look.minimal, label: Text('Minimal')),
                ButtonSegment(value: _Look.cinematic, label: Text('Ciné')),
                ButtonSegment(value: _Look.custom, label: Text('À soi')),
              ],
              selected: {_look},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  setState(() => _look = selection.first),
            ),
          ),
          ListTile(
            title: Text(code, style: const TextStyle(fontFamily: 'monospace')),
            subtitle: Text(detail),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text('Langue du lecteur', style: textTheme.titleSmall),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<_Language>(
              segments: const [
                ButtonSegment(value: _Language.auto, label: Text('Auto')),
                ButtonSegment(value: _Language.english, label: Text('English')),
                ButtonSegment(value: _Language.french, label: Text('Français')),
              ],
              selected: {_language},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  setState(() => _language = selection.first),
            ),
          ),
          ListTile(
            title: Text(switch (_language) {
              _Language.auto => 'Langue de l’app : ${locale.languageCode}',
              _Language.english => 'strings: KitoPlayerStrings.en',
              _Language.french => 'strings: KitoPlayerStrings.fr',
            }),
            subtitle: const Text(
              'Sans `strings`, le lecteur parle la langue de l’app, ici celle '
              'du téléphone : français ou anglais. Toute autre langue passe '
              'par vos propres KitoPlayerStrings.',
            ),
          ),
        ],
      ),
    );
  }
}
