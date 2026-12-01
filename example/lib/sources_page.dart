import 'dart:io';

import 'package:flutter/services.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player_example/player_page.dart';
import 'package:material_ui/material_ui.dart';

/// Positions mémorisées tant que l'app tourne : rouvrir une vidéo la reprend
/// là où on l'avait laissée.
final demoPositionStore = KitoMemoryPositionStore();

const _butterflyMp4 =
    'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4';
const _bigBuckBunnyHls = 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8';
const _butterflyAsset = 'assets/butterfly.mp4';

/// Démo « Sources vidéo » : une vidéo par type de source pris en charge.
class SourcesPage extends StatelessWidget {
  /// Crée l'écran de la démo.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sources vidéo')),
      body: ListView(
        children: [
          for (final demo in _sourceDemos)
            ListTile(
              leading: Icon(demo.icon),
              title: Text(demo.title),
              subtitle: Text(demo.detail),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(context, demo),
            ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, _SourceDemo demo) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final source = await demo.load();
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => PlayerPage(
            title: demo.title,
            source: source,
            positionStore: demoPositionStore,
          ),
        ),
      );
    } on Exception catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Impossible de préparer la vidéo : $error')),
      );
    }
  }
}

class _SourceDemo {
  const new({
    required this.icon,
    required this.title,
    required this.detail,
    required this.load,
  });

  final IconData icon;
  final String title;
  final String detail;

  /// Prépare la source au moment où on ouvre la démo.
  final Future<VideoSource> Function() load;
}

final _sourceDemos = <_SourceDemo>[
  _SourceDemo(
    icon: Icons.public,
    title: 'MP4 en réseau',
    detail: 'Lecture progressive d’un fichier MP4',
    load: () async =>
        const VideoSource.network(_butterflyMp4, title: 'MP4 en réseau'),
  ),
  _SourceDemo(
    icon: Icons.stream,
    title: 'HLS en réseau',
    detail: 'Flux adaptatif .m3u8 (Big Buck Bunny)',
    load: () async =>
        const VideoSource.network(_bigBuckBunnyHls, title: 'HLS en réseau'),
  ),
  _SourceDemo(
    icon: Icons.vpn_key_outlined,
    title: 'MP4 avec en-têtes HTTP',
    detail: 'Envoie un en-tête Authorization avec chaque requête',
    load: () async => const VideoSource.network(
      _butterflyMp4,
      headers: {'Authorization': 'Bearer jeton-de-demo'},
      title: 'MP4 avec en-têtes HTTP',
      id: 'butterfly-headers',
    ),
  ),
  _SourceDemo(
    icon: Icons.inventory_2_outlined,
    title: 'Asset de l’app',
    detail: 'assets/butterfly.mp4, embarqué dans l’app',
    load: () async =>
        const VideoSource.asset(_butterflyAsset, title: 'Asset de l’app'),
  ),
  _SourceDemo(
    icon: Icons.folder_outlined,
    title: 'Fichier local',
    detail: 'L’asset copié dans le stockage de l’app',
    load: _copyAssetToFile,
  ),
  _SourceDemo(
    icon: Icons.wifi_off,
    title: 'Erreur réseau',
    detail: 'Adresse injoignable : erreur typée et bouton Réessayer',
    load: () async => const VideoSource.network(
      'https://kito-player.invalid/video.mp4',
      title: 'Erreur réseau',
    ),
  ),
];

Future<VideoSource> _copyAssetToFile() async {
  final file = File('${Directory.systemTemp.path}/kito_player_butterfly.mp4');
  if (!file.existsSync()) {
    final data = await rootBundle.load(_butterflyAsset);
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
  }
  return VideoSource.file(file.path, title: 'Fichier local');
}
