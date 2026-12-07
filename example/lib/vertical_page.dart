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

/// Les statuts de la visionneuse tournent en boucle, comme des Shorts. Ils
/// n'ont pas les gestes du lecteur : il capterait sinon tout glissement sur
/// la vidéo (recherche, plein écran), et le balayage n'atteindrait plus la
/// page. Un toucher affiche les commandes.
const _statusConfig = KitoPlayerConfig(
  autoPlay: true,
  loop: true,
  orientationsAfterFullscreen: [DeviceOrientation.portraitUp],
  enableGestures: false,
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
              'statuts. On y passe d’un statut au suivant en balayant vers '
              'le haut, chacun avec son lecteur : l’écran reste allumé. '
              'Chaque statut y tourne en boucle (loop: true), sans écran '
              'de fin.\n\n'
              'Republier et Télécharger changent d’icône une fois touchés, '
              'et chaque action affiche une snack bar, plein écran compris.',
            ),
          ),
        ],
      ),
    );
  }
}

/// Un statut de la visionneuse : sa vidéo, son auteur et sa légende.
typedef _Status = ({VideoSource source, String author, String caption});

/// Les statuts de la visionneuse, dans l'ordre où on les fait défiler.
const List<_Status> _statuses = [
  (
    source: _bunny,
    author: '@blender',
    caption:
        'Un oiseau chante sur sa branche. Big Buck Bunny, recadré en 9:16.',
  ),
  (
    source: VideoSource.asset('assets/butterfly.mp4', title: 'Papillon'),
    author: '@flutter',
    caption: 'Un papillon sur un chardon, filmé en 16:9.',
  ),
];

/// La visionneuse d'une app de statuts : un lecteur plus haut que large par
/// page, sans plein écran, et un balayage vers le haut pour passer au statut
/// suivant. En quittant un statut qui joue, son lecteur disparaît pendant
/// que le suivant joue déjà : l'écran doit rester allumé.
class _ViewerPage extends StatelessWidget {
  const new();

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
        child: PageView.builder(
          scrollDirection: Axis.vertical,
          itemCount: _statuses.length,
          itemBuilder: (context, index) =>
              _StatusView(status: _statuses[index], index: index),
        ),
      ),
    );
  }
}

/// Un statut en pleine page, avec ses propres actions.
class _StatusView extends StatefulWidget {
  const new({required this.status, required this.index});

  final _Status status;
  final int index;

  @override
  State<_StatusView> createState() => _StatusViewState();
}

class _StatusViewState extends State<_StatusView> with _StatusActions {
  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    return KitoPlayer(
      source: status.source,
      config: _statusConfig,
      sideActions: statusActions,
      sideInfo: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            '${status.author} · ${widget.index + 1}/${_statuses.length}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(status.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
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
