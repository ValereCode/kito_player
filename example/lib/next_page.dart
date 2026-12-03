import 'package:kito_player/kito_player.dart';
import 'package:kito_player_example/player_page.dart' show frenchStrings;
import 'package:kito_player_example/sources_page.dart' show demoPositionStore;
import 'package:material_ui/material_ui.dart';

/// Courtes vidéos enchaînées par la démo.
const _playlist = [
  VideoSource.asset('assets/butterfly.mp4', title: 'Papillon'),
  VideoSource.network(
    'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    title: 'Abeille',
  ),
  VideoSource.network(
    'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
    title: 'Papillon, encore',
    id: 'papillon-reseau',
  ),
];

/// Démo « Reprise et vidéo suivante » : une liste de lecture où la fin de
/// chaque vidéo propose la suivante, et où chaque vidéo reprend là où elle
/// avait été laissée.
class NextPage extends StatefulWidget {
  /// Crée l'écran de la démo.
  const new({super.key});

  @override
  State<NextPage> createState() => _NextPageState();
}

class _NextPageState extends State<NextPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final hasNext = _index + 1 < _playlist.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Reprise et vidéo suivante')),
      body: ListView(
        children: [
          KitoPlayer(
            source: _playlist[_index],
            positionStore: demoPositionStore,
            config: const KitoPlayerConfig(autoPlay: true),
            strings: frenchStrings,
            onNext: hasNext ? () => setState(() => _index++) : null,
          ),
          for (var i = 0; i < _playlist.length; i++)
            ListTile(
              leading: Icon(
                i == _index ? Icons.play_circle : Icons.play_circle_outline,
              ),
              title: Text(_playlist[i].title ?? ''),
              subtitle: Text('Vidéo ${i + 1} sur ${_playlist.length}'),
              selected: i == _index,
              onTap: () => setState(() => _index = i),
            ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'À la fin d’une vidéo, la carte « À suivre » lance la suivante '
              'au bout de 5 s ; « Annuler » laisse le bouton « Revoir ». La '
              'dernière vidéo n’a pas de suite.\n\n'
              'Changez de vidéo en cours de lecture, puis revenez-y : elle '
              'reprend où vous l’aviez laissée (KitoPositionStore).',
            ),
          ),
        ],
      ),
    );
  }
}
