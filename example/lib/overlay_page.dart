import 'package:kito_player/kito_player.dart';
import 'package:kito_player_example/player_page.dart' show frenchStrings;
import 'package:material_ui/material_ui.dart';

const _bigBuckBunnyHls = 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8';

/// Démo « Overlay de contrôles » : les commandes par défaut du lecteur.
class OverlayPage extends StatelessWidget {
  /// Crée l'écran de la démo.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Overlay de contrôles')),
      body: ListView(
        children: [
          KitoPlayer(
            source: const VideoSource.network(
              _bigBuckBunnyHls,
              title: 'Big Buck Bunny',
            ),
            config: const KitoPlayerConfig(autoPlay: true),
            strings: frenchStrings,
            topBarActions: [
              IconButton(
                tooltip: 'Partager',
                color: Colors.white,
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Action ajoutée en haut')),
                ),
                icon: const Icon(Icons.share),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Touchez la vidéo pour afficher ou masquer les commandes. '
              'Pendant la lecture, elles s’effacent après 3 secondes sans '
              'toucher et laissent une fine ligne de progression ; en pause, '
              'elles restent affichées.\n\n'
              'Au centre : lecture/pause animée et ±10 s. En bas : le temps, '
              'le plein écran et la barre de progression. En haut : le titre '
              'de la vidéo et une action ajoutée par l’app (Partager).',
            ),
          ),
        ],
      ),
    );
  }
}
