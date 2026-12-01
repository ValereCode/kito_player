import 'package:flutter/services.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player_example/player_page.dart' show frenchStrings;
import 'package:material_ui/material_ui.dart';

const _bigBuckBunnyHls = 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8';

/// Démo « Plein écran » : rotation selon le format de la vidéo, mode
/// immersif, et sortie qui restaure l'orientation.
class FullscreenPage extends StatefulWidget {
  /// Crée l'écran de la démo.
  const new({super.key});

  @override
  State<FullscreenPage> createState() => _FullscreenPageState();
}

class _FullscreenPageState extends State<FullscreenPage> {
  final _controller = KitoPlayerController(
    source: const VideoSource.network(
      _bigBuckBunnyHls,
      title: 'Big Buck Bunny',
    ),
    config: const KitoPlayerConfig(
      autoPlay: true,
      // L'exemple reste en portrait hors du plein écran.
      orientationsAfterFullscreen: [DeviceOrientation.portraitUp],
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plein écran')),
      body: ListView(
        children: [
          KitoPlayer(controller: _controller, strings: frenchStrings),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: _controller.enterFullscreen,
              icon: const Icon(Icons.fullscreen),
              label: const Text('controller.enterFullscreen()'),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Le bouton en bas à droite du lecteur, ou celui ci-dessus, '
              'passe en plein écran : l’appareil tourne en paysage pour '
              'une vidéo horizontale, et les barres système se masquent.\n\n'
              'Pour sortir : le bouton du lecteur ou le retour du téléphone. '
              'L’orientation portrait et les barres système reviennent, et '
              'la lecture continue sans interruption.',
            ),
          ),
        ],
      ),
    );
  }
}
