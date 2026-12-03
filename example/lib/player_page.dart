import 'dart:async';

import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

/// Lit [source] avec un contrôleur géré par la page, et affiche son statut et
/// ses derniers événements.
class PlayerPage extends StatefulWidget {
  /// Crée la page de lecture.
  const new({
    required this.title,
    required this.source,
    required this.positionStore,
    super.key,
  });

  /// Titre de la page.
  final String title;

  /// Vidéo à lire.
  final VideoSource source;

  /// Mémorise la position pour la reprise.
  final KitoPositionStore positionStore;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late final KitoPlayerController _controller = KitoPlayerController(
    source: widget.source,
    config: const KitoPlayerConfig(autoPlay: true, debugLogs: true),
    positionStore: widget.positionStore,
  );
  late final StreamSubscription<KitoPlayerEvent> _events;
  final List<String> _journal = <String>[];

  @override
  void initState() {
    super.initState();
    _events = _controller.events.listen((event) {
      setState(() {
        _journal.insert(0, _describe(event));
        if (_journal.length > 8) _journal.removeLast();
      });
    });
  }

  @override
  void dispose() {
    unawaited(_events.cancel());
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        children: [
          KitoPlayer(controller: _controller),
          ListTile(
            title: const Text('Source'),
            subtitle: Text('${widget.source}'),
          ),
          ValueListenableBuilder<KitoPlayerValue>(
            valueListenable: _controller,
            builder: (context, value, _) => ListTile(
              title: const Text('Statut'),
              subtitle: Text(
                '${value.status.name} · ${_format(value.position)} / '
                '${_format(value.duration)}',
              ),
            ),
          ),
          const ListTile(title: Text('Événements')),
          for (final line in _journal) ListTile(dense: true, title: Text(line)),
        ],
      ),
    );
  }

  static String _describe(KitoPlayerEvent event) => switch (event) {
    KitoPlayEvent(:final position, isFirstPlay: true) =>
      'Lecture lancée à ${_format(position)}',
    KitoPlayEvent(:final position) => 'Lecture reprise à ${_format(position)}',
    KitoSeekEvent(:final from, :final to) =>
      'Recherche ${_format(from)} → ${_format(to)}',
    KitoQualityChangeEvent(:final from, :final to) =>
      'Qualité ${from?.label ?? 'Auto'} → ${to?.label ?? 'Auto'}',
    KitoCompletedEvent() => 'Fin de la vidéo',
    KitoErrorEvent(:final error) => 'Erreur : $error',
    KitoBufferingEvent(:final duration) =>
      'Attente de données : ${duration.inMilliseconds} ms',
  };

  static String _format(Duration duration) {
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '${duration.inMinutes}:$seconds';
  }
}
