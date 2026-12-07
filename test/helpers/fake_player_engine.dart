import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:kito_player/kito_player.dart';

/// Moteur factice écrit à la main : aucune vidéo, aucun réseau.
///
/// Synchrone par défaut : [open] termine aussitôt avec un état initialisé.
/// [openGate] retient [open] jusqu'à ce que le test le complète ;
/// [openError] le fait échouer.
class FakePlayerEngine extends PlayerEngine {
  new({
    this.duration = const Duration(minutes: 2),
    this.size = const Size(1920, 1080),
    this.openGate,
    this.openError,
  });

  /// Clé du widget rendu par [buildView].
  static const Key viewKey = Key('fake-video-view');

  /// Durée annoncée une fois la source ouverte.
  Duration duration;

  /// Taille de la vidéo annoncée une fois la source ouverte.
  Size size;

  /// Retient [open] tant qu'il n'est pas complété.
  Completer<void>? openGate;

  /// Erreur levée par [open] (une [Exception] ou une [Error]). Une
  /// [KitoPlayerException] est aussi publiée dans [state], comme le fait le
  /// vrai moteur.
  Object? openError;

  /// Faux pour imiter `video_player` sur Android, qu'une recherche après la
  /// fin peut bloquer.
  @override
  bool canSeekAfterEnd = true;

  /// Dernier réglage reçu par [setLooping].
  bool looping = false;

  final _CountingNotifier _state = _CountingNotifier();

  /// Méthodes appelées, dans l'ordre.
  final List<String> calls = <String>[];

  /// Positions reçues par [seekTo].
  final List<Duration> seekTargets = <Duration>[];

  /// Source reçue par [open].
  VideoSource? openedSource;

  /// Nombre d'appels à [dispose].
  int disposeCount = 0;

  /// Nombre de constructions de la vue vidéo.
  int viewBuildCount = 0;

  /// Écouteurs encore abonnés à [state].
  int get listenerCount => _state.count;

  /// État publié en ce moment.
  PlayerEngineState get current => _state.value;

  @override
  ValueListenable<PlayerEngineState> get state => _state;

  @override
  Future<void> open(VideoSource source) async {
    calls.add('open');
    openedSource = source;
    final gate = openGate;
    if (gate != null) await gate.future;
    final error = openError;
    if (error is KitoPlayerException) {
      _state.value = current.copyWith(error: error);
    }
    if (error is Exception) throw error;
    if (error is Error) throw error;
    _state.value = current.copyWith(
      isInitialized: true,
      duration: duration,
      size: size,
    );
  }

  @override
  Future<void> play() async {
    calls.add('play');
    _state.value = current.copyWith(isPlaying: true, isCompleted: false);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    _state.value = current.copyWith(isPlaying: false);
  }

  @override
  Future<void> seekTo(Duration position) async {
    calls.add('seekTo');
    seekTargets.add(position);
    _state.value = current.copyWith(position: position, isCompleted: false);
  }

  @override
  Future<void> setSpeed(double speed) async {
    calls.add('setSpeed');
    _state.value = current.copyWith(speed: speed);
  }

  @override
  Future<void> setVolume(double volume) async {
    calls.add('setVolume');
    _state.value = current.copyWith(volume: volume);
  }

  @override
  Future<void> setLooping({required bool looping}) async {
    calls.add('setLooping');
    this.looping = looping;
  }

  @override
  Widget buildView(BuildContext context) {
    viewBuildCount++;
    return const SizedBox.expand(key: viewKey);
  }

  @override
  Future<void> dispose() async {
    calls.add('dispose');
    disposeCount++;
  }

  /// Publie une nouvelle position, et éventuellement la fin du tampon.
  void emitPosition(Duration position, {Duration? buffered}) =>
      _state.value = current.copyWith(position: position, buffered: buffered);

  /// Publie le début ou la fin d'une attente de données.
  void emitBuffering({required bool buffering}) =>
      _state.value = current.copyWith(isBuffering: buffering);

  /// Publie un changement de lecture venu du moteur lui-même.
  void emitPlaying({required bool playing}) =>
      _state.value = current.copyWith(isPlaying: playing);

  /// Publie la fin de la vidéo.
  void emitCompleted() => _state.value = current.copyWith(
    isCompleted: true,
    isPlaying: false,
    position: duration,
  );

  /// Publie une erreur survenue pendant la lecture.
  void emitError(KitoPlayerException error) =>
      _state.value = current.copyWith(error: error);
}

/// Fabrique de [FakePlayerEngine] qui garde chaque moteur créé, pour que les
/// tests atteignent celui d'un contrôleur.
class FakeEngineFactory {
  new({this.configure});

  /// Réglages appliqués à chaque moteur créé.
  final void Function(FakePlayerEngine engine)? configure;

  /// Moteurs créés, dans l'ordre.
  final List<FakePlayerEngine> engines = <FakePlayerEngine>[];

  /// Premier moteur créé.
  FakePlayerEngine get first => engines.first;

  /// Dernier moteur créé.
  FakePlayerEngine get last => engines.last;

  /// À passer comme `engineFactory`.
  PlayerEngine create() {
    final engine = FakePlayerEngine();
    configure?.call(engine);
    engines.add(engine);
    return engine;
  }
}

/// Laisse passer les microtâches et les événements des flux asynchrones.
Future<void> flushEvents() => Future<void>.delayed(Duration.zero);

/// Comme un `ValueNotifier`, en comptant les écouteurs abonnés.
class _CountingNotifier extends ChangeNotifier
    implements ValueListenable<PlayerEngineState> {
  PlayerEngineState _value = const PlayerEngineState();

  int count = 0;

  @override
  PlayerEngineState get value => _value;

  set value(PlayerEngineState next) {
    if (next == _value) return;
    _value = next;
    notifyListeners();
  }

  @override
  void addListener(VoidCallback listener) {
    count++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    count--;
    super.removeListener(listener);
  }
}
