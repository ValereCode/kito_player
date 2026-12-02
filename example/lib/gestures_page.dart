import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player_example/player_page.dart' show frenchStrings;
import 'package:material_ui/material_ui.dart';

const _bigBuckBunnyHls = 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8';

/// Démo « Gestes » : double-tap cumulatif, appui long ×2, glissements de
/// recherche, de luminosité et de volume, pincement et plein écran par
/// glissement, avec le journal des recherches.
class GesturesPage extends StatefulWidget {
  /// Crée l'écran de la démo.
  const new({super.key});

  @override
  State<GesturesPage> createState() => _GesturesPageState();
}

class _GesturesPageState extends State<GesturesPage> {
  late KitoPlayerController _controller;
  StreamSubscription<KitoPlayerEvent>? _events;
  final List<String> _seeks = <String>[];
  bool _levelsInline = false;

  @override
  void initState() {
    super.initState();
    _controller = _createController();
  }

  @override
  void dispose() {
    unawaited(_events?.cancel());
    _controller.dispose();
    super.dispose();
  }

  KitoPlayerController _createController({Duration? startAt}) {
    final controller = KitoPlayerController(
      source: const VideoSource.network(
        _bigBuckBunnyHls,
        title: 'Big Buck Bunny',
      ),
      config: KitoPlayerConfig(
        autoPlay: true,
        startAt: startAt,
        volumeBrightnessInline: _levelsInline,
        // L'exemple reste en portrait hors du plein écran.
        orientationsAfterFullscreen: const [DeviceOrientation.portraitUp],
      ),
    );
    _events = controller.events.listen(_onEvent);
    return controller;
  }

  void _onEvent(KitoPlayerEvent event) {
    if (event is! KitoSeekEvent) return;
    setState(() {
      _seeks.insert(0, '${_format(event.from)} → ${_format(event.to)}');
      if (_seeks.length > 5) _seeks.removeLast();
    });
  }

  void _setLevelsInline(bool value) {
    final previous = _controller;
    unawaited(_events?.cancel());
    setState(() {
      _levelsInline = value;
      // La configuration d'un contrôleur est fixe : on en crée un autre, qui
      // reprend là où en était le premier.
      _controller = _createController(startAt: previous.value.position);
    });
    // Le lecteur passe au nouveau contrôleur pendant cette frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
  }

  static String _format(Duration duration) {
    final seconds = duration.inSeconds.remainder(60).toString();
    return '${duration.inMinutes}:${seconds.padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Gestes')),
      body: ListView(
        children: [
          KitoPlayer(controller: _controller, strings: frenchStrings),
          SwitchListTile(
            title: const Text('Luminosité et volume hors plein écran'),
            subtitle: const Text('KitoPlayerConfig.volumeBrightnessInline'),
            value: _levelsInline,
            onChanged: _setLevelsInline,
          ),
          ValueListenableBuilder<KitoPlayerValue>(
            valueListenable: _controller,
            builder: (context, value, _) => ListTile(
              title: const Text('Vitesse et cadrage'),
              subtitle: Text(
                '${frenchStrings.speedValue(value.speed)} · '
                '${value.isZoomed ? 'zoom pour remplir' : 'vidéo entière'}',
              ),
            ),
          ),
          for (final (icon, gesture, effect) in _gestures)
            ListTile(
              leading: Icon(icon),
              title: Text(gesture),
              subtitle: Text(effect),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Dernières recherches', style: textTheme.titleSmall),
          ),
          if (_seeks.isEmpty)
            const ListTile(dense: true, title: Text('Aucune pour l’instant'))
          else
            for (final seek in _seeks) ListTile(dense: true, title: Text(seek)),
        ],
      ),
    );
  }
}

/// Chaque geste, et ce qu'il fait.
const _gestures = <(IconData, String, String)>[
  (
    Icons.fast_forward,
    'Double-tap à gauche ou à droite',
    '−10 s ou +10 s ; chaque tap suivant ajoute 10 s (20 s, 30 s…)',
  ),
  (Icons.speed, 'Appui long', 'Vitesse ×2 tant que le doigt reste posé'),
  (
    Icons.swap_horiz,
    'Glisser horizontalement',
    'Recherche : temps cible et écart, au relâchement',
  ),
  (
    Icons.brightness_6,
    'Glisser verticalement, tiers gauche',
    'Luminosité, en plein écran',
  ),
  (
    Icons.volume_up,
    'Glisser verticalement, tiers droit',
    'Volume, en plein écran',
  ),
  (Icons.open_in_full, 'Glisser vers le haut', 'Entre en plein écran'),
  (
    Icons.close_fullscreen,
    'Glisser vers le bas, en plein écran',
    'La vidéo suit le doigt, puis sort ou revient',
  ),
  (Icons.pinch, 'Pincer, en plein écran', 'Ajuster ou remplir l’écran'),
];
