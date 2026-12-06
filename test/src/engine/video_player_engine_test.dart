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
