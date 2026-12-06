import 'package:flutter/services.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

/// Un extrait de Big Buck Bunny recadré en 9:16, comme un statut filmé au
/// téléphone.
const _bunny = VideoSource.asset(
  'assets/bunny_vertical.mp4',
  title: 'Big Buck Bunny',
);

/// L'auteur et la légende, en bas à gauche de la vidéo.
const _info = Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  spacing: 2,
  children: [
    Text('@blender', style: TextStyle(fontWeight: FontWeight.w600)),
    Text(
      'Un oiseau chante sur sa branche. Big Buck Bunny, recadré en 9:16.',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    ),
  ],
);

/// L'exemple reste en portrait hors du plein écran.
const _config = KitoPlayerConfig(
  autoPlay: true,
  orientationsAfterFullscreen: [DeviceOrientation.portraitUp],
);

/// Démo « Vidéos verticales » : en plein écran, une vidéo 9:16 reste en
/// portrait, avec des actions à droite et un texte en bas à gauche, comme
/// les Shorts de YouTube ou une app de statuts.
class VerticalPage extends StatefulWidget {
  /// Crée l'écran de la démo.
  const new({super.key});

  @override
  State<VerticalPage> createState() => _VerticalPageState();
}

class _VerticalPageState extends State<VerticalPage> with _StatusActions {
  final _controller = KitoPlayerController(source: _bunny, config: _config);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openViewer() async {
    await _controller.pause();
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => const _ViewerPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vidéos verticales')),
      body: ListView(
        children: [
          KitoPlayer(
            controller: _controller,
            sideActions: statusActions,
            sideInfo: _info,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _controller.enterFullscreen,
                  icon: const Icon(Icons.fullscreen),
                  label: const Text('Plein écran'),
                ),
                OutlinedButton.icon(
                  onPressed: _openViewer,
                  icon: const Icon(Icons.smartphone),
                  label: const Text('Visionneuse'),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'En plein écran, une vidéo verticale reste en portrait. Les '
              'actions s’empilent à droite et le texte s’affiche en bas à '
              'gauche, comme dans les Shorts de YouTube. Ils restent '
              'visibles quand les autres commandes s’effacent.\n\n'
              'Ils n’apparaissent que si le lecteur est plus haut que large : '
              'pas dans le lecteur 16:9 ci-dessus, mais dans la visionneuse, '
              'pleine page et sans plein écran, comme dans une app de '
              'statuts.\n\n'
              'Republier et Télécharger changent d’icône une fois touchés, '
              'et chaque action affiche une snack bar, plein écran compris.',
            ),
          ),
        ],
      ),
    );
  }
}

/// La visionneuse d'une app de statuts : un lecteur plus haut que large qui
/// remplit la page, sans plein écran.
class _ViewerPage extends StatefulWidget {
  const new();

  @override
  State<_ViewerPage> createState() => _ViewerPageState();
}

class _ViewerPageState extends State<_ViewerPage> with _StatusActions {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Visionneuse'),
      ),
      body: SafeArea(
        top: false,
        child: KitoPlayer(
          source: _bunny,
          config: _config,
          sideActions: statusActions,
          sideInfo: _info,
        ),
      ),
    );
  }
}

/// Les actions d'une app de statuts, avec leur état : republier, partager
/// et télécharger. Chacune répond par une snack bar.
mixin _StatusActions<T extends StatefulWidget> on State<T> {
  bool _reposted = false;
  bool _saved = false;

  void _tell(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  List<Widget> get statusActions => [
    KitoSideAction(
      icon: Icon(_reposted ? Icons.repeat_on_rounded : Icons.repeat_rounded),
      label: 'Republier',
      onPressed: () {
        setState(() => _reposted = !_reposted);
        _tell(
          _reposted ? 'Republié sur votre statut' : 'Republication annulée',
        );
      },
    ),
    KitoSideAction(
      icon: const Icon(Icons.share_rounded),
      label: 'Partager',
      onPressed: () => _tell('Ici, votre app ouvre sa feuille de partage'),
    ),
    KitoSideAction(
      icon: Icon(_saved ? Icons.download_done_rounded : Icons.download_rounded),
      label: _saved ? 'Enregistré' : 'Télécharger',
      onPressed: () {
        final already = _saved;
        setState(() => _saved = true);
        _tell(already ? 'Déjà dans la galerie' : 'Enregistré dans la galerie');
      },
    ),
  ];
}
