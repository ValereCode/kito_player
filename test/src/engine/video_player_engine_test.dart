import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../../helpers/fake_video_player_platform.dart';

void main() {
  group('canSeekAfterEnd', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('faux sur Android, où ExoPlayer peut bloquer après la fin', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(VideoPlayerEngine().canSeekAfterEnd, isFalse);
    });

    test('vrai ailleurs', () {
      for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
        debugDefaultTargetPlatformOverride = platform;
        expect(
          VideoPlayerEngine().canSeekAfterEnd,
          isTrue,
          reason: '$platform',
        );
      }
    });
  });

  group('URI de contenu', () {
    const uri = 'content://media/external/video/media/42';
    const source = VideoSource.contentUri(uri);
    late VideoPlayerPlatform original;
    late FakeVideoPlayerPlatform platform;

    setUp(() {
      original = VideoPlayerPlatform.instance;
      platform = FakeVideoPlayerPlatform();
      VideoPlayerPlatform.instance = platform;
    });

    tearDown(() => VideoPlayerPlatform.instance = original);

    // Libéré sans l'attendre, comme dans les tests du cycle de vie : en se
    // libérant, video_player attend l'annulation de son abonnement, un futur
    // de la zone racine que le temps simulé ne fait pas avancer.
    testWidgets(
      'sur Android, video_player la reçoit comme une URI de contenu',
      (tester) async {
        final engine = VideoPlayerEngine();

        await engine.open(source);

        final options = platform.created.single;
        expect(options.dataSource.sourceType, DataSourceType.contentUri);
        expect(options.dataSource.uri, uri);
        expect(options.videoPlayerOptions?.allowBackgroundPlayback, isTrue);
        expect(engine.state.value.isInitialized, isTrue);

        unawaited(engine.dispose());
        await tester.pump();
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );

    testWidgets(
      'ailleurs, l’ouverture échoue d’emblée avec une erreur lisible, sans '
      'toucher à video_player',
      (tester) async {
        final engine = VideoPlayerEngine();

        await expectLater(
          engine.open(source),
          throwsA(
            isA<KitoUnsupportedFormatException>().having(
              (error) => error.message,
              'message',
              contains('Android'),
            ),
          ),
        );
        expect(platform.calls, isEmpty);
        expect(engine.state.value.error, isA<KitoUnsupportedFormatException>());
        await engine.dispose();

        // Le contrôleur la montre comme toute erreur de chargement.
        final controller = KitoPlayerController(source: source);
        addTearDown(controller.dispose);
        await controller.initialize();
        expect(controller.value.status, KitoPlayerStatus.error);
        expect(controller.value.error, isA<KitoUnsupportedFormatException>());
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });

  group('boucle', () {
    late VideoPlayerPlatform original;
    late FakeVideoPlayerPlatform platform;

    setUp(() {
      original = VideoPlayerPlatform.instance;
      platform = FakeVideoPlayerPlatform();
      VideoPlayerPlatform.instance = platform;
    });

    tearDown(() => VideoPlayerPlatform.instance = original);

    testWidgets('setLooping passe à video_player, qui fait boucler le lecteur '
        'natif', (tester) async {
      final engine = VideoPlayerEngine();
      await engine.open(const VideoSource.network('https://a.test/v.mp4'));
      expect(platform.loopings, [false]);

      await engine.setLooping(looping: true);

      expect(platform.loopings, [false, true]);
      // Libéré sans l'attendre : voir les tests des URI de contenu.
      unawaited(engine.dispose());
      await tester.pump();
    });

    // Mesuré sur un Pixel 6 : quand la boucle repart, ExoPlayer donne parfois
    // une position au-delà de la fin, que video_player ramène à la durée en
    // disant la vidéo terminée, le temps d'un relevé.
    const pastTheEnd = Duration(seconds: 31);

    testWidgets('en boucle, une position relevée à la fin ne termine pas la '
        'vidéo', (tester) async {
      final engine = VideoPlayerEngine();
      await engine.open(const VideoSource.network('https://a.test/v.mp4'));
      await engine.setLooping(looping: true);
      await engine.play();

      platform.position = pastTheEnd;
      await tester.pump(const Duration(milliseconds: 100));

      final state = engine.state.value;
      expect(state.position, const Duration(seconds: 30));
      expect(state.isPlaying, isTrue);
      expect(state.isCompleted, isFalse);
      unawaited(engine.dispose());
      await tester.pump();
    });

    testWidgets('sans boucle, la même position termine la vidéo', (
      tester,
    ) async {
      final engine = VideoPlayerEngine();
      await engine.open(const VideoSource.network('https://a.test/v.mp4'));
      await engine.play();

      platform.position = pastTheEnd;
      await tester.pump(const Duration(milliseconds: 100));

      expect(engine.state.value.isCompleted, isTrue);
      unawaited(engine.dispose());
      await tester.pump();
    });

    testWidgets('avec le contrôleur, la vidéo en boucle reste en lecture, sans '
        'KitoCompletedEvent ni oubli de la position', (tester) async {
      final store = _MemoryPositionStore();
      final controller = KitoPlayerController(
        source: const VideoSource.network('https://a.test/v.mp4'),
        config: const KitoPlayerConfig(autoPlay: true, loop: true),
        positionStore: store,
      );
      // Sans garder l'abonnement : le flux se ferme avec le contrôleur, et
      // attendre son annulation, un futur de la zone racine, figerait le
      // test.
      final events = <KitoPlayerEvent>[];
      controller.events.listen(events.add);
      await controller.initialize();
      await tester.pump();
      expect(platform.loopings, [false, true]);
      expect(controller.value.isPlaying, isTrue);

      platform.position = pastTheEnd;
      await tester.pump(const Duration(milliseconds: 100));

      expect(controller.value.position, const Duration(seconds: 30));
      expect(controller.value.status, KitoPlayerStatus.playing);
      expect(events.whereType<KitoCompletedEvent>(), isEmpty);
      expect(store.removed, isEmpty);
      controller.dispose();
      await tester.pump();
    });
  });

  // Le vrai moteur, sur une plateforme video_player factice : sans réglage,
  // video_player met la vidéo en pause en arrière-plan puis la relance au
  // retour, ce que seul pauseInBackground doit décider.
  group('cycle de vie de l’app', () {
    late VideoPlayerPlatform original;
    late FakeVideoPlayerPlatform platform;

    setUp(() {
      original = VideoPlayerPlatform.instance;
      platform = FakeVideoPlayerPlatform();
      VideoPlayerPlatform.instance = platform;
    });

    tearDown(() => VideoPlayerPlatform.instance = original);

    // AppLifecycleListener refuse les sauts d'état : on passe par chacun.
    Future<void> goTo(
      WidgetTester tester,
      List<AppLifecycleState> states,
    ) async {
      for (final state in states) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pump();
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

    /// Un contrôleur sur le vrai moteur, en lecture ; ses appels de
    /// lancement sont effacés.
    Future<KitoPlayerController> playing(
      WidgetTester tester, {
      bool pauseInBackground = true,
    }) async {
      await goTo(tester, [AppLifecycleState.resumed]);
      final controller = KitoPlayerController(
        source: const VideoSource.network('https://example.com/video.mp4'),
        config: KitoPlayerConfig(
          autoPlay: true,
          pauseInBackground: pauseInBackground,
        ),
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      await tester.pump();
      expect(platform.calls, contains('play'));
      expect(controller.value.isPlaying, isTrue);
      platform.calls.clear();
      return controller;
    }

    /// Libère le contrôleur, et avec lui le minuteur de position de
    /// video_player.
    Future<void> release(
      WidgetTester tester,
      KitoPlayerController controller,
    ) async {
      controller.dispose();
      await tester.pump();
    }

    testWidgets('en arrière-plan, la vidéo se met en pause, et rien ne la '
        'relance au retour', (tester) async {
      final controller = await playing(tester);

      await goTo(tester, toBackground);
      expect(platform.calls, ['pause']);

      await goTo(tester, toForeground);
      await tester.pump(const Duration(seconds: 2));
      expect(platform.calls, ['pause']);
      expect(controller.value.status, KitoPlayerStatus.paused);

      await release(tester, controller);
    });

    testWidgets('pauseInBackground: false laisse jouer la vidéo, sans pause '
        'ni relance', (tester) async {
      final controller = await playing(tester, pauseInBackground: false);

      await goTo(tester, toBackground);
      await goTo(tester, toForeground);

      expect(platform.calls, isNot(contains('pause')));
      expect(platform.calls, isNot(contains('play')));
      expect(controller.value.isPlaying, isTrue);

      await release(tester, controller);
    });
  });
}

/// Un [KitoMemoryPositionStore] qui note chaque clé oubliée.
class _MemoryPositionStore extends KitoMemoryPositionStore {
  final List<String> removed = <String>[];

  @override
  Future<void> remove(String key) async {
    removed.add(key);
    await super.remove(key);
  }
}
