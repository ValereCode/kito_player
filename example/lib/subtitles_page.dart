import 'package:kito_player/kito_player.dart';
import 'package:kito_player_example/demo_media.dart';
import 'package:kito_player_example/player_page.dart' show frenchStrings;
import 'package:material_ui/material_ui.dart';

/// Démo « Sous-titres » : une piste WebVTT, une piste SubRip, et leur style
/// tiré du thème.
class SubtitlesPage extends StatefulWidget {
  /// Crée l'écran de la démo.
  const new({super.key});

  @override
  State<SubtitlesPage> createState() => _SubtitlesPageState();
}

/// Sous-titres plus grands, en jaune, sur un fond plus léger.
const _customStyle = KitoPlayerTheme(
  subtitleTextStyle: TextStyle(
    color: Color(0xFFFFEB3B),
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
  ),
  subtitleBackgroundColor: Color(0x80000000),
  subtitleRadius: 12,
);

class _SubtitlesPageState extends State<SubtitlesPage> {
  final _controller = KitoPlayerController(
    source: bigBuckBunny,
    config: const KitoPlayerConfig(autoPlay: true),
  );
  bool _custom = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sous-titres')),
      body: ListView(
        children: [
          KitoPlayer(
            controller: _controller,
            strings: frenchStrings,
            theme: _custom ? _customStyle : null,
          ),
          ValueListenableBuilder<KitoPlayerValue>(
            valueListenable: _controller,
            builder: (context, value, _) => Column(
              children: [
                for (final track in [null, ...bigBuckBunnySubtitles])
                  ListTile(
                    leading: Icon(
                      track == value.subtitle
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                    ),
                    title: Text(switch (track) {
                      null => 'Aucun',
                      AssetSubtitleTrack(:final name) =>
                        '${track.label} (${name.split('.').last})',
                      _ => track.label,
                    }),
                    onTap: () => _controller.setSubtitle(track),
                  ),
                ListTile(
                  title: const Text('Sous-titre affiché'),
                  subtitle: Text(value.subtitleCue?.text ?? '—'),
                ),
              ],
            ),
          ),
          SwitchListTile(
            title: const Text('Style personnalisé'),
            subtitle: const Text(
              'KitoPlayerTheme.subtitleTextStyle et ses voisins',
            ),
            value: _custom,
            onChanged: (value) => setState(() => _custom = value),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Choisissez une piste ici, avec le bouton CC du lecteur, ou dans '
              'le menu ⚙. Les balises (<i>, <c.yellow>, {\\an8}) sont '
              'retirées : le style vient du thème. Les sous-titres passent '
              'au-dessus de la barre quand les commandes s’affichent.\n\n'
              'Le film n’a pas de dialogue : ces sous-titres décrivent la '
              'scène, à titre de démonstration.',
            ),
          ),
        ],
      ),
    );
  }
}
