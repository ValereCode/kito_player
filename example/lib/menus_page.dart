import 'dart:async';

import 'package:kito_player/kito_player.dart';
import 'package:kito_player_example/demo_media.dart';
import 'package:kito_player_example/player_page.dart' show frenchStrings;
import 'package:material_ui/material_ui.dart';

/// Démo « Menus » : qualité, vitesse et sous-titres dans le menu des
/// réglages, avec le journal des changements.
class MenusPage extends StatefulWidget {
  /// Crée l'écran de la démo.
  const new({super.key});

  @override
  State<MenusPage> createState() => _MenusPageState();
}

class _MenusPageState extends State<MenusPage> {
  final _controller = KitoPlayerController(
    source: bigBuckBunny,
    config: const KitoPlayerConfig(autoPlay: true),
  );
  late final StreamSubscription<KitoPlayerEvent> _events;
  final List<String> _journal = <String>[];

  @override
  void initState() {
    super.initState();
    _events = _controller.events.listen(_onEvent);
  }

  @override
  void dispose() {
    unawaited(_events.cancel());
    _controller.dispose();
    super.dispose();
  }

  void _onEvent(KitoPlayerEvent event) {
    final line = switch (event) {
      KitoQualityChangeEvent(:final from, :final to, :final position) =>
        'Qualité ${from?.label ?? 'Auto'} → ${to?.label ?? 'Auto'} '
            'à ${_format(position)}',
      KitoErrorEvent(:final error) => 'Erreur : $error',
      _ => null,
    };
    if (line == null) return;
    setState(() {
      _journal.insert(0, line);
      if (_journal.length > 6) _journal.removeLast();
    });
  }

  static String _format(Duration duration) {
    final seconds = duration.inSeconds.remainder(60).toString();
    return '${duration.inMinutes}:${seconds.padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Menus')),
      body: ListView(
        children: [
          KitoPlayer(controller: _controller, strings: frenchStrings),
          ValueListenableBuilder<KitoPlayerValue>(
            valueListenable: _controller,
            builder: (context, value, _) => ListTile(
              title: const Text('Réglages en cours'),
              subtitle: Text(
                'Qualité ${value.quality?.label ?? 'Auto'} · '
                'vitesse ${frenchStrings.speedValue(value.speed)} · '
                'sous-titres ${value.subtitle?.label ?? 'désactivés'}',
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Le bouton ⚙ en haut à droite du lecteur ouvre les réglages. '
              '« Qualité » propose Auto (la résolution en cours entre '
              'parenthèses) et les cinq versions du flux ; « Vitesse », des '
              'valeurs et un curseur fin au pas de 0,05 ; « Sous-titres », '
              'les deux pistes.\n\n'
              'Changer de qualité garde la position, la vitesse et les '
              'sous-titres : l’image reste affichée pendant le chargement.',
            ),
          ),
          const ListTile(title: Text('Journal')),
          for (final line in _journal) ListTile(dense: true, title: Text(line)),
        ],
      ),
    );
  }
}
