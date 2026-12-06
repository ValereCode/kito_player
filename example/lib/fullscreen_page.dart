import 'package:flutter/services.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

const _bigBuckBunnyHls = 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8';

/// Démo « Plein écran » : rotation selon le format de la vidéo, mode
/// immersif, sortie qui restaure l'orientation, et un logo posé par-dessus
/// le plein écran avec `fullscreenBuilder`.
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
          KitoPlayer(
            controller: _controller,
            // Un logo par-dessus le plein écran, comme celui d'une chaîne. Il
            // est hors du Scaffold de la page : le Material transparent donne
            // à son texte le style du thème, et non celui de secours de
            // Flutter, souligné de jaune.
            fullscreenBuilder: (context, page) => Material(
              type: MaterialType.transparency,
              child: Stack(
                fit: StackFit.expand,
                children: [page, const _Logo()],
              ),
            ),
          ),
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
              'la lecture continue sans interruption.\n\n'
              'Le logo « kito_player » en haut du plein écran vient de '
              'fullscreenBuilder, qui enveloppe la page. Une app restée sur '
              'package:flutter/material.dart y mettrait son propre Scaffold, '
              '(context, page) => Scaffold(body: page) : ses snack bars '
              's’afficheraient alors par-dessus le plein écran.',
            ),
          ),
        ],
      ),
    );
  }
}

/// Le logo de l'app, discret, en haut et au centre du plein écran. Il laisse
/// passer les touchers vers le lecteur.
class _Logo extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.only(top: 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0x66000000),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Text(
                  'kito_player',
                  style: TextStyle(
                    color: Color(0xCCFFFFFF),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
