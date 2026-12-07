import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

import '../../helpers/fake_player_engine.dart';

const _source = VideoSource.network('https://example.com/video.mp4');

void main() {
  // Une fois initialisé, le contrôleur écoute le cycle de vie de l'app.
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late FakeEngineFactory engines;
  late List<KitoPlayerEvent> events;

  setUp(() {
    engines = FakeEngineFactory();
    events = <KitoPlayerEvent>[];
  });

  KitoPlayerController create({
    VideoSource source = _source,
    KitoPlayerConfig config = const KitoPlayerConfig(),
    KitoPositionStore? positionStore,
  }) {
    final controller = KitoPlayerController(
      source: source,
      config: config,
      positionStore: positionStore,
      engineFactory: engines.create,
    );
    controller.events.listen(events.add);
    addTearDown(controller.dispose);
    return controller;
  }

  List<KitoPlayerStatus> recordStatuses(KitoPlayerController controller) {
    final statuses = <KitoPlayerStatus>[];
    controller.addListener(() {
      final status = controller.value.status;
      if (statuses.isEmpty || statuses.last != status) statuses.add(status);
    });
    return statuses;
  }

  group('initialize', () {
    test('passe par loading puis ready, sans lecture automatique', () async {
      final controller = create();
      final statuses = recordStatuses(controller);
      expect(controller.value.status, KitoPlayerStatus.idle);

      await controller.initialize();

      expect(statuses, [KitoPlayerStatus.loading, KitoPlayerStatus.ready]);
      final engine = engines.last;
      expect(engine.openedSource, _source);
      expect(engine.calls, isNot(contains('play')));
      expect(controller.engine, same(engine));
      expect(controller.value.duration, const Duration(minutes: 2));
      expect(controller.value.size, const Size(1920, 1080));
      expect(controller.value.isInitialized, isTrue);
    });

    test('lance la lecture quand autoPlay est actif', () async {
      final controller = create(config: const KitoPlayerConfig(autoPlay: true));

      await controller.initialize();
      await flushEvents();

      expect(controller.value.status, KitoPlayerStatus.playing);
      expect(events, [
        isA<KitoPlayEvent>().having((e) => e.isFirstPlay, 'isFirstPlay', true),
      ]);
    });

    test('reste en loading tant que le moteur ouvre la source', () async {
      final gate = Completer<void>();
      engines = FakeEngineFactory(
        configure: (engine) => engine.openGate = gate,
      );
      final controller = create();

      final initialization = controller.initialize();
      expect(controller.value.status, KitoPlayerStatus.loading);
      gate.complete();
      await initialization;

      expect(controller.value.status, KitoPlayerStatus.ready);
    });

    test('renvoie le même future et ne crée qu’un moteur', () async {
      final controller = create();

      final first = controller.initialize();
      final second = controller.initialize();
      await first;

      expect(second, same(first));
      expect(engines.engines, hasLength(1));
    });

    test('démarre à startAt', () async {
      final controller = create(
        config: const KitoPlayerConfig(startAt: Duration(seconds: 42)),
      );

      await controller.initialize();

      expect(engines.last.seekTargets, [const Duration(seconds: 42)]);
      expect(controller.value.position, const Duration(seconds: 42));
    });

    test('play pendant le chargement lit dès que la vidéo est prête', () async {
      final gate = Completer<void>();
      engines = FakeEngineFactory(
        configure: (engine) => engine.openGate = gate,
      );
      final controller = create();

      final initialization = controller.initialize();
      await controller.play();
      expect(controller.value.status, KitoPlayerStatus.loading);
      gate.complete();
      await initialization;

      expect(controller.value.status, KitoPlayerStatus.playing);
    });

    test('play avant initialize charge puis lit', () async {
      final controller = create();

      await controller.play();

      expect(engines.engines, hasLength(1));
      expect(controller.value.status, KitoPlayerStatus.playing);
    });

    test('pause pendant le chargement annule la lecture automatique', () async {
      final gate = Completer<void>();
      engines = FakeEngineFactory(
        configure: (engine) => engine.openGate = gate,
      );
      final controller = create(config: const KitoPlayerConfig(autoPlay: true));

      final initialization = controller.initialize();
      await controller.pause();
      gate.complete();
      await initialization;

      expect(controller.value.status, KitoPlayerStatus.ready);
      expect(engines.last.calls, isNot(contains('play')));
    });

    test(
      'applique la vitesse et le volume choisis avant le chargement',
      () async {
        final controller = create();

        await controller.setSpeed(1.5);
        await controller.setVolume(0.5);
        await controller.initialize();

        expect(engines.last.current.speed, 1.5);
        expect(engines.last.current.volume, 0.5);
        expect(controller.value.speed, 1.5);
        expect(controller.value.volume, 0.5);
      },
    );
  });

  group('lecture', () {
    test('play et pause publient statuts et événements', () async {
      final controller = create();
      await controller.initialize();

      await controller.play();
      expect(controller.value.status, KitoPlayerStatus.playing);
      expect(controller.value.isPlaying, isTrue);
      await controller.pause();
      expect(controller.value.status, KitoPlayerStatus.paused);
      await controller.play();
      await flushEvents();

      expect(events, [
        isA<KitoPlayEvent>().having((e) => e.isFirstPlay, 'isFirstPlay', true),
        isA<KitoPlayEvent>().having((e) => e.isFirstPlay, 'isFirstPlay', false),
      ]);
    });

    test('togglePlay alterne lecture et pause', () async {
      final controller = create();
      await controller.initialize();

      await controller.togglePlay();
      expect(controller.value.status, KitoPlayerStatus.playing);
      await controller.togglePlay();
      expect(controller.value.status, KitoPlayerStatus.paused);
    });

    test('une attente de données passe par buffering puis reprend', () async {
      final controller = create();
      await controller.initialize();
      await controller.play();
      final engine = engines.last..emitBuffering(buffering: true);
      expect(controller.value.status, KitoPlayerStatus.buffering);

      engine.emitBuffering(buffering: false);
      expect(controller.value.status, KitoPlayerStatus.playing);
      await flushEvents();

      expect(events.whereType<KitoBufferingEvent>(), hasLength(1));
      expect(events.whereType<KitoPlayEvent>(), hasLength(1));
    });

    test('la fin d’une attente ne repasse pas par pause', () async {
      // Android annonce la fin du buffering avant la reprise de la lecture.
      final controller = create();
      await controller.initialize();
      await controller.play();
      final engine = engines.last
        ..emitBuffering(buffering: true)
        ..emitPlaying(playing: false);
      expect(controller.value.status, KitoPlayerStatus.buffering);

      engine.emitBuffering(buffering: false);
      expect(controller.value.status, KitoPlayerStatus.buffering);
      engine.emitPlaying(playing: true);
      expect(controller.value.status, KitoPlayerStatus.playing);
      await flushEvents();

      expect(events.whereType<KitoPlayEvent>(), hasLength(1));
      expect(events.whereType<KitoBufferingEvent>(), hasLength(1));
    });

    test('pause pendant une attente termine en pause', () async {
      final controller = create();
      await controller.initialize();
      await controller.play();
      final engine = engines.last
        ..emitBuffering(buffering: true)
        ..emitPlaying(playing: false);

      await controller.togglePlay();
      engine.emitBuffering(buffering: false);

      expect(controller.value.status, KitoPlayerStatus.paused);
    });

    test('une attente pendant la pause n’est pas comptée', () async {
      final controller = create();
      await controller.initialize();
      engines.last
        ..emitBuffering(buffering: true)
        ..emitBuffering(buffering: false);
      await flushEvents();

      expect(controller.value.status, KitoPlayerStatus.ready);
      expect(events, isEmpty);
    });

    test('la fin de la vidéo publie completed, puis play recommence', () async {
      final controller = create();
      await controller.initialize();
      await controller.play();
      final engine = engines.last..emitCompleted();
      expect(controller.value.status, KitoPlayerStatus.completed);

      await controller.togglePlay();
      await flushEvents();

      expect(engine.seekTargets.last, Duration.zero);
      expect(engines.engines, hasLength(1));
      expect(controller.value.status, KitoPlayerStatus.playing);
      expect(events.whereType<KitoCompletedEvent>(), hasLength(1));
      expect(events.whereType<KitoPlayEvent>().last.isFirstPlay, isFalse);
    });
  });

  // Comme video_player sur Android : une recherche après la fin peut y
  // bloquer le décodeur vidéo, et le contrôleur rouvre la vidéo à la place.
  group('après la fin, avec un moteur qui ne sait plus chercher', () {
    /// Les moteurs après le premier attendent [gate] pour s'ouvrir, et
    /// échouent avec [error] s'il est donné.
    FakeEngineFactory stuckAtEnd({Completer<void>? gate, Object? error}) {
      var created = 0;
      return FakeEngineFactory(
        configure: (engine) {
          engine.canSeekAfterEnd = false;
          if (created++ == 0) return;
          engine
            ..openGate = gate
            ..openError = error;
        },
      );
    }

    /// Un contrôleur arrivé à la fin, à 1,5x et au volume 0,4.
    Future<KitoPlayerController> ended() async {
      final controller = create();
      await controller.initialize();
      await controller.setSpeed(1.5);
      await controller.setVolume(0.4);
      await controller.play();
      engines.last.emitCompleted();
      expect(controller.value.status, KitoPlayerStatus.completed);
      return controller;
    }

    setUp(() => engines = stuckAtEnd());

    test('Revoir repart du début dans un moteur neuf, à la même vitesse et '
        'au même volume', () async {
      final controller = await ended();
      final first = engines.last;

      await controller.play();
      await flushEvents();

      final next = engines.last;
      expect(engines.engines, hasLength(2));
      expect(first.seekTargets, isEmpty);
      expect(first.disposeCount, 1);
      expect(controller.engine, same(next));
      expect(next.seekTargets, isEmpty);
      expect(
        next.calls,
        containsAllInOrder(['open', 'setSpeed', 'setVolume', 'play']),
      );
      final value = controller.value;
      expect(value.status, KitoPlayerStatus.playing);
      expect(value.position, Duration.zero);
      expect(value.speed, 1.5);
      expect(value.volume, 0.4);
      expect(events.whereType<KitoPlayEvent>().last.isFirstPlay, isFalse);
    });

    test('pendant le chargement, la dernière image reste à l’écran, en '
        'attente, à 0:00', () async {
      final gate = Completer<void>();
      engines = stuckAtEnd(gate: gate);
      final controller = await ended();
      final first = engines.last;

      final replaying = controller.play();
      await flushEvents();
      expect(controller.engine, same(first));
      expect(controller.value.status, KitoPlayerStatus.buffering);
      expect(controller.value.position, Duration.zero);

      gate.complete();
      await replaying;
      expect(controller.engine, same(engines.last));
      expect(controller.value.status, KitoPlayerStatus.playing);
    });

    test('une pause pendant le chargement laisse la vidéo en pause au '
        'début', () async {
      final gate = Completer<void>();
      engines = stuckAtEnd(gate: gate);
      final controller = await ended();

      final replaying = controller.play();
      await flushEvents();
      await controller.pause();
      gate.complete();
      await replaying;

      expect(engines.last.calls, isNot(contains('play')));
      expect(controller.value.status, KitoPlayerStatus.paused);
      expect(controller.value.position, Duration.zero);
    });

    test('chercher après la fin rouvre la vidéo à cette position, en '
        'pause', () async {
      final controller = await ended();
      final first = engines.last;

      await controller.seekTo(const Duration(seconds: 30));
      await flushEvents();

      final next = engines.last;
      expect(engines.engines, hasLength(2));
      expect(first.seekTargets, isEmpty);
      expect(next.seekTargets, [const Duration(seconds: 30)]);
      expect(next.calls, isNot(contains('play')));
      expect(controller.value.status, KitoPlayerStatus.paused);
      expect(controller.value.position, const Duration(seconds: 30));
      expect(
        events.whereType<KitoSeekEvent>().last.to,
        const Duration(seconds: 30),
      );
    });

    test('si la vidéo ne se rouvre pas, le moteur d’origine repart du '
        'début', () async {
      engines = stuckAtEnd(error: const KitoNetworkException('offline'));
      final controller = await ended();
      final first = engines.last;

      await controller.play();
      await flushEvents();

      expect(engines.engines, hasLength(2));
      expect(engines.last.disposeCount, 1);
      expect(controller.engine, same(first));
      expect(first.seekTargets, [Duration.zero]);
      expect(first.calls.last, 'play');
      expect(controller.value.status, KitoPlayerStatus.playing);
      expect(controller.value.error, isNull);
      expect(
        events.whereType<KitoErrorEvent>().single.error,
        isA<KitoNetworkException>(),
      );
    });

    test('libérer le contrôleur pendant le chargement libère les deux '
        'moteurs', () async {
      final gate = Completer<void>();
      engines = stuckAtEnd(gate: gate);
      final controller = await ended();

      final replaying = controller.play();
      await flushEvents();
      controller.dispose();
      gate.complete();
      await replaying;

      expect(engines.engines.map((engine) => engine.disposeCount), [1, 1]);
    });
  });

  // Sans KitoPlayer, comme sous une interface maison avec KitoVideoView.
  group('arrière-plan, sans KitoPlayer', () {
    // AppLifecycleListener refuse les sauts d'état : on passe par chacun.
    Future<void> goTo(List<AppLifecycleState> states) async {
      for (final state in states) {
        binding.handleAppLifecycleStateChanged(state);
        await flushEvents();
      }
    }

    const toBackground = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    const toForeground = [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ];

    setUp(
      () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );

    test('le contrôleur met la vidéo en pause, et elle y reste au '
        'retour', () async {
      final controller = create(config: const KitoPlayerConfig(autoPlay: true));
      await controller.initialize();
      final engine = engines.last;
      expect(controller.value.status, KitoPlayerStatus.playing);

      await goTo(toBackground);
      expect(engine.calls.last, 'pause');
      expect(controller.value.status, KitoPlayerStatus.paused);

      engine.calls.clear();
      await goTo(toForeground);
      expect(engine.calls, isEmpty);
      expect(controller.value.status, KitoPlayerStatus.paused);
    });

    test('pauseInBackground: false laisse jouer la vidéo', () async {
      final controller = create(
        config: const KitoPlayerConfig(
          autoPlay: true,
          pauseInBackground: false,
        ),
      );
      await controller.initialize();

      await goTo(toBackground);
      await goTo(toForeground);

      expect(engines.last.calls, isNot(contains('pause')));
      expect(controller.value.status, KitoPlayerStatus.playing);
    });

    test('en arrière-plan pendant le chargement, la vidéo ne démarre '
        'pas', () async {
      final gate = Completer<void>();
      engines = FakeEngineFactory(configure: (e) => e.openGate = gate);
      final controller = create(config: const KitoPlayerConfig(autoPlay: true));
      final loading = controller.initialize();
      await flushEvents();

      await goTo(toBackground);
      gate.complete();
      await loading;
      await goTo(toForeground);

      expect(engines.last.calls, isNot(contains('play')));
      expect(controller.value.status, KitoPlayerStatus.ready);
    });
  });

  group('recherche', () {
    test('seekTo borne la position et publie un KitoSeekEvent', () async {
      final controller = create();
      await controller.initialize();

      await controller.seekTo(const Duration(minutes: 5));
      await controller.seekTo(const Duration(seconds: -3));
      await flushEvents();

      expect(engines.last.seekTargets, [
        const Duration(minutes: 2),
        Duration.zero,
      ]);
      expect(events, [
        isA<KitoSeekEvent>()
            .having((e) => e.from, 'from', Duration.zero)
            .having((e) => e.to, 'to', const Duration(minutes: 2)),
        isA<KitoSeekEvent>()
            .having((e) => e.from, 'from', const Duration(minutes: 2))
            .having((e) => e.to, 'to', Duration.zero),
      ]);
    });

    test('seekBy part de la position courante', () async {
      final controller = create();
      await controller.initialize();
      engines.last.emitPosition(const Duration(seconds: 30));

      await controller.seekBy(const Duration(seconds: 10));
      await controller.seekBy(const Duration(seconds: -50));

      expect(engines.last.seekTargets, [
        const Duration(seconds: 40),
        Duration.zero,
      ]);
    });

    test('seekTo ne fait rien avant le chargement', () async {
      final controller = create();

      await controller.seekTo(const Duration(seconds: 10));
      await flushEvents();

      expect(engines.engines, isEmpty);
      expect(events, isEmpty);
    });
  });

  group('vitesse et volume', () {
    test('setSpeed transmet la vitesse au moteur', () async {
      final controller = create();
      await controller.initialize();

      await controller.setSpeed(2);

      expect(engines.last.current.speed, 2);
      expect(controller.value.speed, 2);
    });

    test('setSpeed refuse une vitesse nulle ou négative', () async {
      final controller = create();

      await expectLater(controller.setSpeed(0), throwsArgumentError);
      await expectLater(controller.setSpeed(-1), throwsArgumentError);
    });

    test('setVolume borne le volume entre 0 et 1', () async {
      final controller = create();
      await controller.initialize();

      await controller.setVolume(1.5);
      expect(controller.value.volume, 1);
      await controller.setVolume(-1);
      expect(controller.value.volume, 0);
    });
  });

  group('erreurs', () {
    test('un chargement raté passe en error avec une erreur typée', () async {
      const failure = KitoNetworkException('offline');
      engines = FakeEngineFactory(
        configure: (engine) => engine.openError = failure,
      );
      final controller = create();

      await controller.initialize();
      await flushEvents();

      expect(controller.value.status, KitoPlayerStatus.error);
      expect(controller.value.error, same(failure));
      expect(controller.value.hasError, isTrue);
      expect(events, [
        isA<KitoErrorEvent>().having((e) => e.error, 'error', same(failure)),
      ]);
    });

    test('une exception non typée devient une KitoPlaybackException', () async {
      engines = FakeEngineFactory(
        configure: (engine) => engine.openError = StateError('boom'),
      );
      final controller = create();

      await controller.initialize();

      expect(controller.value.error, isA<KitoPlaybackException>());
    });

    test('une erreur en lecture garde la dernière position', () async {
      final controller = create();
      await controller.initialize();
      await controller.play();
      engines.last
        ..emitPosition(const Duration(seconds: 30))
        ..emitError(const KitoNetworkException('lost'));
      await flushEvents();

      expect(controller.value.status, KitoPlayerStatus.error);
      expect(controller.value.position, const Duration(seconds: 30));
      expect(
        events.last,
        isA<KitoErrorEvent>().having(
          (e) => e.position,
          'position',
          const Duration(seconds: 30),
        ),
      );
    });

    test('play ne fait rien après une erreur', () async {
      final controller = create();
      await controller.initialize();
      engines.last.emitError(const KitoPlaybackException('broken'));

      await controller.play();

      expect(engines.last.calls, isNot(contains('play')));
    });

    test(
      'retry recharge à la dernière position et reprend la lecture',
      () async {
        final controller = create();
        await controller.initialize();
        await controller.play();
        final first = engines.last
          ..emitPosition(const Duration(seconds: 30))
          ..emitError(const KitoNetworkException('lost'));

        await controller.retry();

        expect(engines.engines, hasLength(2));
        expect(first.disposeCount, 1);
        expect(first.listenerCount, 0);
        final second = engines.last;
        expect(controller.engine, same(second));
        expect(second.seekTargets, [const Duration(seconds: 30)]);
        expect(controller.value.status, KitoPlayerStatus.playing);
        expect(controller.value.error, isNull);
      },
    );

    test('retry après un premier chargement raté repart de startAt', () async {
      var attempt = 0;
      engines = FakeEngineFactory(
        configure: (engine) {
          if (attempt++ == 0) {
            engine.openError = const KitoNetworkException('offline');
          }
        },
      );
      final controller = create(
        config: const KitoPlayerConfig(startAt: Duration(seconds: 42)),
      );
      await controller.initialize();

      await controller.retry();

      expect(engines.last.seekTargets, [const Duration(seconds: 42)]);
      expect(controller.value.status, KitoPlayerStatus.ready);
    });

    test('retry ne fait rien hors erreur', () async {
      final controller = create();
      await controller.retry();
      await controller.initialize();

      await controller.retry();

      expect(engines.engines, hasLength(1));
    });
  });

  group('boucle', () {
    const looping = KitoPlayerConfig(autoPlay: true, loop: true);

    test('loop fait boucler le moteur, une fois la vidéo ouverte', () async {
      final controller = create(config: looping);
      await controller.initialize();

      final engine = engines.last;
      expect(engine.looping, isTrue);
      expect(engine.calls, containsAllInOrder(['open', 'setLooping', 'play']));
    });

    test('sans loop, le moteur ne reçoit aucun réglage de boucle', () async {
      final controller = create(config: const KitoPlayerConfig(autoPlay: true));
      await controller.initialize();

      expect(engines.last.calls, isNot(contains('setLooping')));
    });

    test('chaque nouveau moteur boucle aussi : nouvelle qualité, nouvel '
        'essai après une erreur', () async {
      const sd = VideoQuality(label: '360p', url: 'https://example.com/360');
      const source = VideoSource.network(
        'https://example.com/master.m3u8',
        qualities: [sd],
      );
      var created = 0;
      engines = FakeEngineFactory(
        configure: (engine) {
          if (created++ == 0) {
            engine.openError = const KitoNetworkException('offline');
          }
        },
      );
      final controller = create(source: source, config: looping);
      await controller.initialize();
      expect(controller.value.status, KitoPlayerStatus.error);

      await controller.retry();
      expect(engines.engines, hasLength(2));
      expect(engines.last.looping, isTrue);

      await controller.setQuality(sd);
      await flushEvents();
      expect(engines.engines, hasLength(3));
      expect(engines.last.looping, isTrue);
      expect(controller.value.status, KitoPlayerStatus.playing);
    });

    test('quand la vidéo repart du début, rien ne finit : ni completed, ni '
        'événement de fin, et la position reste mémorisée', () async {
      final store = KitoMemoryPositionStore();
      final controller = create(config: looping, positionStore: store);
      await controller.initialize();

      engines.last
        ..emitPosition(const Duration(minutes: 1, seconds: 59))
        ..emitPosition(const Duration(milliseconds: 100));
      await flushEvents();

      expect(controller.value.status, KitoPlayerStatus.playing);
      expect(events.whereType<KitoCompletedEvent>(), isEmpty);
      expect(
        store.positions[_source.resumeKey],
        const Duration(milliseconds: 100),
      );
    });
  });

  group('reprise de position', () {
    test('reprend à la position enregistrée', () async {
      final store = KitoMemoryPositionStore();
      await store.write(_source.resumeKey, const Duration(seconds: 75));
      final controller = create(positionStore: store);

      await controller.initialize();

      expect(engines.last.seekTargets, [const Duration(seconds: 75)]);
    });

    test('startAt passe avant la position enregistrée', () async {
      final store = KitoMemoryPositionStore();
      await store.write(_source.resumeKey, const Duration(seconds: 75));
      final controller = create(
        positionStore: store,
        config: const KitoPlayerConfig(startAt: Duration(seconds: 5)),
      );

      await controller.initialize();

      expect(engines.last.seekTargets, [const Duration(seconds: 5)]);
    });

    test('ignore une position enregistrée au-delà de la fin', () async {
      final store = KitoMemoryPositionStore();
      await store.write(_source.resumeKey, const Duration(minutes: 5));
      final controller = create(positionStore: store);

      await controller.initialize();

      expect(engines.last.seekTargets, isEmpty);
    });

    test('enregistre en lecture, à la pause et à la libération', () async {
      final store = KitoMemoryPositionStore();
      final controller = create(positionStore: store);
      final key = _source.resumeKey;
      await controller.initialize();
      await controller.play();
      final engine = engines.last..emitPosition(const Duration(seconds: 3));
      expect(store.positions, isEmpty);

      engine.emitPosition(const Duration(seconds: 6));
      expect(store.positions[key], const Duration(seconds: 6));
      engine.emitPosition(const Duration(seconds: 8));
      expect(store.positions[key], const Duration(seconds: 6));
      await controller.pause();
      expect(store.positions[key], const Duration(seconds: 8));
      await controller.seekTo(const Duration(seconds: 20));
      controller.dispose();

      expect(store.positions[key], const Duration(seconds: 20));
    });

    test('oublie la position à la fin de la vidéo', () async {
      final store = KitoMemoryPositionStore();
      await store.write(_source.resumeKey, const Duration(seconds: 75));
      final controller = create(positionStore: store);
      await controller.initialize();
      await controller.play();

      engines.last.emitCompleted();
      await flushEvents();

      expect(store.positions, isEmpty);
    });

    test('un stockage en panne n’empêche pas la lecture', () async {
      final controller = create(positionStore: _FailingStore());

      await controller.initialize();
      await controller.play();
      await controller.pause();
      engines.last.emitCompleted();
      await flushEvents();

      expect(controller.value.status, KitoPlayerStatus.completed);
    });
  });

  group('plein écran', () {
    test('enterFullscreen, exitFullscreen et toggleFullscreen', () {
      final controller = create();
      var notifications = 0;
      controller
        ..addListener(() => notifications++)
        ..enterFullscreen();
      expect(controller.value.isFullscreen, isTrue);
      controller.enterFullscreen();
      expect(notifications, 1);
      controller.toggleFullscreen();
      expect(controller.value.isFullscreen, isFalse);
      controller.toggleFullscreen();
      expect(controller.value.isFullscreen, isTrue);
      controller.exitFullscreen();

      expect(controller.value.isFullscreen, isFalse);
      expect(notifications, 4);
    });

    test('le plein écran survit aux nouvelles positions du moteur', () async {
      final controller = create();
      await controller.initialize();
      controller.enterFullscreen();

      engines.last.emitPosition(const Duration(seconds: 12));

      expect(controller.value.isFullscreen, isTrue);
      expect(controller.value.position, const Duration(seconds: 12));
    });

    test('ne fait rien après dispose', () {
      final controller = create()
        ..dispose()
        ..enterFullscreen();

      expect(controller.value.isFullscreen, isFalse);
    });

    test('zoomToFill et zoomToFit, une notification par changement', () async {
      final controller = create();
      await controller.initialize();
      var notifications = 0;
      controller
        ..addListener(() => notifications++)
        ..zoomToFill();
      expect(controller.value.isZoomed, isTrue);
      controller.zoomToFill();
      expect(notifications, 1);

      engines.last.emitPosition(const Duration(seconds: 3));
      expect(controller.value.isZoomed, isTrue);

      controller.zoomToFit();
      expect(controller.value.isZoomed, isFalse);
      expect(notifications, 3);
    });

    test('quitter le plein écran rend la vidéo entière', () {
      final controller = create()
        ..enterFullscreen()
        ..zoomToFill()
        ..exitFullscreen();
      expect(controller.value.isZoomed, isFalse);

      controller.enterFullscreen();
      expect(controller.value.isZoomed, isFalse);
    });

    test('le zoom ne fait rien après dispose', () {
      final controller = create()
        ..dispose()
        ..zoomToFill();

      expect(controller.value.isZoomed, isFalse);
    });
  });

  group('qualité', () {
    const hd = VideoQuality(label: '720p', url: 'https://example.com/720.m3u8');
    const sd = VideoQuality(label: '360p', url: 'https://example.com/360.m3u8');
    const french = SubtitleTrack.memory(
      label: 'Français',
      language: 'fr',
      text: 'WEBVTT\n\n00:40.000 --> 00:45.000\nBonjour\n',
    );
    const source = VideoSource.network(
      'https://example.com/master.m3u8',
      headers: {'Authorization': 'Bearer x'},
      qualities: [hd, sd],
      subtitles: [french],
    );

    String openedUrl(FakePlayerEngine engine) =>
        (engine.openedSource! as NetworkVideoSource).url;

    /// Les moteurs après le premier attendent [gate] pour s'ouvrir.
    FakeEngineFactory gatedAfterFirst(Completer<void> gate) {
      var created = 0;
      return FakeEngineFactory(
        configure: (engine) {
          if (created++ > 0) engine.openGate = gate;
        },
      );
    }

    test('changer de qualité conserve la position, la vitesse, le volume, le '
        'sous-titre et la lecture', () async {
      final controller = create(source: source);
      await controller.initialize();
      await controller.setSubtitle(french);
      await controller.setSpeed(1.5);
      await controller.setVolume(0.4);
      await controller.play();
      engines.last.emitPosition(const Duration(seconds: 42));
      expect(controller.value.subtitleCue?.text, 'Bonjour');

      await controller.setQuality(sd);
      await flushEvents();

      final next = engines.last;
      expect(engines.engines, hasLength(2));
      expect(engines.first.disposeCount, 1);
      expect(openedUrl(next), sd.url);
      expect((next.openedSource! as NetworkVideoSource).headers, {
        'Authorization': 'Bearer x',
      });
      expect(next.seekTargets, [const Duration(seconds: 42)]);
      expect(
        next.calls,
        containsAllInOrder(['open', 'seekTo', 'setSpeed', 'setVolume', 'play']),
      );
      final value = controller.value;
      expect(value.quality, sd);
      expect(value.position, const Duration(seconds: 42));
      expect(value.speed, 1.5);
      expect(value.volume, 0.4);
      expect(value.subtitle, french);
      expect(value.subtitleCue?.text, 'Bonjour');
      expect(value.status, KitoPlayerStatus.playing);
      final change = events.whereType<KitoQualityChangeEvent>().single;
      expect(change.from, isNull);
      expect(change.to, sd);
      expect(change.position, const Duration(seconds: 42));
    });

    test(
      'en pause, la vidéo reste en pause dans la nouvelle qualité',
      () async {
        final controller = create(source: source);
        await controller.initialize();
        await controller.play();
        await controller.pause();
        engines.last.emitPosition(const Duration(seconds: 10));

        await controller.setQuality(hd);

        expect(engines.last.calls, isNot(contains('play')));
        expect(controller.value.status, KitoPlayerStatus.paused);
        expect(controller.value.position, const Duration(seconds: 10));
        expect(controller.value.quality, hd);
      },
    );

    test('pendant le chargement, l’ancienne vidéo reste à l’écran, en '
        'attente, et les commandes visent la nouvelle', () async {
      final gate = Completer<void>();
      engines = gatedAfterFirst(gate);
      final controller = create(source: source);
      await controller.initialize();
      await controller.play();
      engines.last.emitPosition(const Duration(seconds: 20));
      final first = engines.last;

      final switching = controller.setQuality(hd);
      await flushEvents();
      expect(controller.engine, same(first));
      expect(controller.value.status, KitoPlayerStatus.buffering);
      expect(controller.value.quality, hd);
      expect(first.calls.last, 'pause');

      await controller.seekTo(const Duration(seconds: 30));
      expect(controller.value.position, const Duration(seconds: 30));
      await controller.pause();
      await controller.play();
      await controller.pause();
      gate.complete();
      await switching;

      final next = engines.last;
      expect(controller.engine, same(next));
      expect(next.seekTargets, [const Duration(seconds: 30)]);
      expect(next.calls, isNot(contains('play')));
      expect(first.seekTargets, isEmpty);
      expect(controller.value.status, KitoPlayerStatus.paused);
    });

    test(
      'si la nouvelle qualité échoue, la lecture continue dans l’ancienne',
      () async {
        var created = 0;
        engines = FakeEngineFactory(
          configure: (engine) {
            if (created++ > 0) {
              engine.openError = const KitoNetworkException('offline');
            }
          },
        );
        final controller = create(source: source);
        await controller.initialize();
        await controller.play();
        final first = engines.last;

        await controller.setQuality(hd);
        await flushEvents();

        expect(engines.engines, hasLength(2));
        expect(engines.last.disposeCount, 1);
        expect(controller.engine, same(first));
        expect(first.disposeCount, 0);
        expect(controller.value.quality, isNull);
        expect(controller.value.status, KitoPlayerStatus.playing);
        expect(controller.value.error, isNull);
        expect(
          events.whereType<KitoErrorEvent>().single.error,
          isA<KitoNetworkException>(),
        );
      },
    );

    test('un second choix pendant le chargement remplace le premier', () async {
      final gate = Completer<void>();
      var created = 0;
      engines = FakeEngineFactory(
        configure: (engine) {
          if (created++ == 1) engine.openGate = gate;
        },
      );
      final controller = create(source: source);
      await controller.initialize();

      final first = controller.setQuality(hd);
      await flushEvents();
      await controller.setQuality(sd);
      gate.complete();
      await first;

      expect(engines.engines, hasLength(3));
      expect(engines.engines.map((engine) => engine.disposeCount), [1, 1, 0]);
      expect(controller.engine, same(engines.last));
      expect(openedUrl(engines.last), sd.url);
      expect(controller.value.quality, sd);
    });

    test('avant le chargement, la qualité choisie sert au premier', () async {
      final controller = create(source: source);
      await controller.setQuality(hd);
      expect(controller.value.quality, hd);
      expect(engines.engines, isEmpty);

      await controller.initialize();

      expect(openedUrl(engines.engines.single), hd.url);
      expect(controller.value.quality, hd);
    });

    test(
      'pendant le premier chargement, recharge dans la qualité choisie',
      () async {
        final gate = Completer<void>();
        var created = 0;
        engines = FakeEngineFactory(
          configure: (engine) {
            if (created++ == 0) engine.openGate = gate;
          },
        );
        final controller = create(source: source);
        final loading = controller.initialize();
        await flushEvents();

        await controller.setQuality(hd);
        gate.complete();
        await loading;

        expect(engines.engines, hasLength(2));
        expect(engines.first.disposeCount, 1);
        expect(openedUrl(engines.last), hd.url);
        expect(controller.value.status, KitoPlayerStatus.ready);
      },
    );

    test('après une erreur, retry charge la qualité choisie', () async {
      var created = 0;
      engines = FakeEngineFactory(
        configure: (engine) {
          if (created++ == 0) {
            engine.openError = const KitoNetworkException('offline');
          }
        },
      );
      final controller = create(source: source);
      await controller.initialize();
      await controller.setQuality(sd);
      expect(engines.engines, hasLength(1));

      await controller.retry();

      expect(openedUrl(engines.last), sd.url);
      expect(controller.value.status, KitoPlayerStatus.ready);
    });

    test(
      'libérer le contrôleur pendant un changement libère les deux moteurs',
      () async {
        final gate = Completer<void>();
        engines = gatedAfterFirst(gate);
        final controller = create(source: source);
        await controller.initialize();

        final switching = controller.setQuality(hd);
        await flushEvents();
        controller.dispose();
        gate.complete();
        await switching;

        expect(engines.engines.map((engine) => engine.disposeCount), [1, 1]);
      },
    );

    test(
      'ne fait rien pour la qualité déjà choisie ni après dispose',
      () async {
        final controller = create(source: source);
        await controller.initialize();

        await controller.setQuality(null);
        expect(engines.engines, hasLength(1));

        controller.dispose();
        await controller.setQuality(hd);
        expect(engines.engines, hasLength(1));
      },
    );
  });

  group('sous-titres', () {
    const french = SubtitleTrack.memory(
      label: 'Français',
      text: '1\n00:00:40,000 --> 00:00:45,000\nBonjour\n',
    );
    const missing = SubtitleTrack.file(
      label: 'Absent',
      path: 'Z:/nulle/part.srt',
    );

    test('le sous-titre suit la position, puis s’éteint', () async {
      final controller = create();
      await controller.initialize();

      await controller.setSubtitle(french);
      expect(controller.value.subtitle, french);
      expect(controller.value.subtitleCue, isNull);
      engines.last.emitPosition(const Duration(seconds: 41));
      expect(controller.value.subtitleCue?.text, 'Bonjour');
      engines.last.emitPosition(const Duration(seconds: 46));
      expect(controller.value.subtitleCue, isNull);
      engines.last.emitPosition(const Duration(seconds: 42));

      await controller.setSubtitle(null);
      expect(controller.value.subtitle, isNull);
      expect(controller.value.subtitleCue, isNull);
    });

    test(
      'choisi avant le chargement, il s’affiche dès la position connue',
      () async {
        final controller = create(
          config: const KitoPlayerConfig(startAt: Duration(seconds: 41)),
        );
        await controller.setSubtitle(french);

        await controller.initialize();

        expect(controller.value.subtitleCue?.text, 'Bonjour');
      },
    );

    test('une piste illisible s’éteint et envoie une erreur, sans arrêter '
        'la lecture', () async {
      final controller = create();
      await controller.initialize();

      await controller.setSubtitle(missing);
      await flushEvents();

      expect(controller.value.subtitle, isNull);
      expect(controller.value.status, KitoPlayerStatus.ready);
      expect(controller.value.error, isNull);
      expect(
        events.whereType<KitoErrorEvent>().single.error,
        isA<KitoSubtitleException>(),
      );
    });

    test('seule la dernière piste choisie compte', () async {
      final controller = create();
      final slow = controller.setSubtitle(missing);

      await controller.setSubtitle(french);
      await slow;
      await flushEvents();

      expect(controller.value.subtitle, french);
      expect(events.whereType<KitoErrorEvent>(), isEmpty);
    });

    test('ne fait rien pour la piste déjà choisie ni après dispose', () async {
      final controller = create();
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.setSubtitle(null);
      expect(notifications, 0);

      controller.dispose();
      await controller.setSubtitle(french);
      expect(controller.value.subtitle, isNull);
    });
  });

  group('dispose', () {
    test('libère le moteur, retire son écouteur et ferme le flux', () async {
      final controller = create();
      await controller.initialize();
      final closed = controller.events.drain<void>();

      controller.dispose();
      await closed;

      final engine = engines.last;
      expect(engine.disposeCount, 1);
      expect(engine.listenerCount, 0);
      expect(controller.engine, isNull);
    });

    test('les appels après dispose ne font rien', () async {
      final controller = create();
      await controller.initialize();
      controller.dispose();

      await controller.initialize();
      await controller.play();
      await controller.pause();
      await controller.seekTo(const Duration(seconds: 3));
      await controller.setSpeed(2);
      await controller.setVolume(0.2);
      await controller.retry();
      controller.dispose();

      expect(engines.last.calls, ['open', 'dispose']);
    });

    test('dispose pendant le chargement libère le moteur', () async {
      final gate = Completer<void>();
      engines = FakeEngineFactory(
        configure: (engine) => engine.openGate = gate,
      );
      final controller = create();

      final initialization = controller.initialize();
      controller.dispose();
      gate.complete();
      await initialization;

      expect(engines.last.disposeCount, 1);
      expect(engines.last.listenerCount, 0);
      expect(engines.last.calls, isNot(contains('play')));
    });

    test('20 cycles création/libération sans fuite', () async {
      for (var i = 0; i < 20; i++) {
        final controller = KitoPlayerController(
          source: _source,
          config: const KitoPlayerConfig(autoPlay: true),
          engineFactory: engines.create,
        );
        await controller.initialize();
        controller.dispose();
      }

      expect(engines.engines, hasLength(20));
      for (final engine in engines.engines) {
        expect(engine.disposeCount, 1);
        expect(engine.listenerCount, 0);
      }
    });
  });

  test('debugLogs journalise sans changer le comportement', () async {
    final controller = create(config: const KitoPlayerConfig(debugLogs: true));
    await controller.initialize();
    await controller.play();
    engines.last
      ..emitBuffering(buffering: true)
      ..emitBuffering(buffering: false)
      ..emitError(const KitoNetworkException('lost'));

    await controller.retry();

    expect(controller.value.status, KitoPlayerStatus.playing);
  });
}

class _FailingStore implements KitoPositionStore {
  @override
  Future<Duration?> read(String key) async => throw StateError('read');

  @override
  Future<void> write(String key, Duration position) async =>
      throw StateError('write');

  @override
  Future<void> remove(String key) async => throw StateError('remove');
}
