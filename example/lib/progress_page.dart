import 'dart:async';

import 'package:kito_player/kito_player.dart';
import 'package:kito_player_example/player_page.dart' show frenchStrings;
import 'package:material_ui/material_ui.dart';

const _butterflyMp4 =
    'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4';

/// Démo « Barre de progression » : un lecteur recomposé avec les pièces
/// publiques du package, sous un autre thème.
class ProgressPage extends StatefulWidget {
  /// Crée l'écran de la démo.
  const new({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  final _controller = KitoPlayerController(
    source: const VideoSource.network(_butterflyMp4),
    config: const KitoPlayerConfig(autoPlay: true),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.initialize());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Barre de progression')),
      body: KitoPlayerScope(
        theme: const KitoPlayerTheme(accent: Color(0xFF00BFA5)),
        strings: frenchStrings,
        child: ListView(
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ColoredBox(
                color: Colors.black,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    KitoVideoView(controller: _controller),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: KitoMiniProgressBar(controller: _controller),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  KitoPlayButton(controller: _controller),
                  const SizedBox(width: 12),
                  KitoTimeLabel(controller: _controller),
                ],
              ),
            ),
            KitoSeekBar(controller: _controller),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Ce lecteur est recomposé avec les pièces publiques du '
                'package : KitoVideoView, KitoPlayButton, KitoTimeLabel, '
                'KitoSeekBar et KitoMiniProgressBar, sous un thème à '
                'l’accent turquoise.\n\n'
                'Glissez le curseur : la barre s’épaissit et suit le doigt, '
                'la vidéo ne saute qu’au relâchement. Un simple toucher '
                'sur la barre déplace aussi la lecture.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
