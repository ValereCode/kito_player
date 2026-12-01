import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_player_engine.dart';
import '../../helpers/pump_app.dart';

const _source = VideoSource.network('https://example.com/video.mp4');
const _other = VideoSource.network('https://example.com/other.m3u8');

void main() {
  late FakeEngineFactory engines;

  setUp(() => engines = FakeEngineFactory());

  Widget player({
    VideoSource source = _source,
    KitoPlayerConfig config = const KitoPlayerConfig(),
    KitoPlayerWidgetBuilder? loadingBuilder,
    KitoPlayerWidgetBuilder? errorBuilder,
    KitoPlayerTheme? theme,
    KitoPlayerStrings? strings,
  }) => KitoPlayer(
    source: source,
    config: config,
    engineFactory: engines.create,
    loadingBuilder: loadingBuilder,
    errorBuilder: errorBuilder,
    theme: theme,
    strings: strings,
  );

  testWidgets('affiche un spinner pendant le chargement, puis la vidéo', (
    tester,
  ) async {
    final gate = Completer<void>();
    engines = FakeEngineFactory(configure: (e) => e.openGate = gate);
    await tester.pumpApp(player());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(FakePlayerEngine.viewKey), findsNothing);

    gate.complete();
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(FakePlayerEngine.viewKey), findsOneWidget);
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('le bouton central lance puis met en pause la lecture', (
    tester,
  ) async {
    await tester.pumpApp(player());
    await tester.pump();

    await tester.tap(find.byTooltip('Play'));
    await tester.pump();
    expect(engines.last.calls, contains('play'));
    expect(find.byTooltip('Pause'), findsOneWidget);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('autoPlay lance la lecture sans toucher l’écran', (tester) async {
    await tester.pumpApp(
      player(config: const KitoPlayerConfig(autoPlay: true)),
    );
    await tester.pump();

    expect(find.byTooltip('Pause'), findsOneWidget);
  });

  testWidgets('affiche l’erreur, et Réessayer recharge la vidéo', (
    tester,
  ) async {
    var attempt = 0;
    engines = FakeEngineFactory(
      configure: (e) {
        if (attempt++ == 0) e.openError = const KitoNetworkException('offline');
      },
    );
    await tester.pumpApp(player());
    await tester.pump();

    expect(find.text(const KitoPlayerStrings().networkError), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();

    expect(engines.engines, hasLength(2));
    expect(engines.first.disposeCount, 1);
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('loadingBuilder et errorBuilder remplacent ces états', (
    tester,
  ) async {
    final gate = Completer<void>();
    engines = FakeEngineFactory(
      configure: (e) => e
        ..openGate = gate
        ..openError = const KitoSourceNotFoundException('missing'),
    );
    await tester.pumpApp(
      player(
        loadingBuilder: (context, controller) => const Text('chargement'),
        errorBuilder: (context, controller) =>
            Text('erreur : ${controller.value.error?.message}'),
      ),
    );
    expect(find.text('chargement'), findsOneWidget);

    gate.complete();
    await tester.pump();

    expect(find.text('erreur : missing'), findsOneWidget);
  });

  testWidgets('prend le thème et les textes fournis, ou ceux du scope', (
    tester,
  ) async {
    await tester.pumpApp(
      KitoPlayerScope(
        strings: const KitoPlayerStrings(play: 'Lecture'),
        child: player(theme: const KitoPlayerTheme(centerIconSize: 64)),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Lecture'), findsOneWidget);
    expect(tester.widget<IconButton>(find.byType(IconButton)).iconSize, 64);
  });

  testWidgets('recharge la vidéo quand la source change', (tester) async {
    await tester.pumpApp(player());
    await tester.pumpApp(player());
    expect(engines.engines, hasLength(1));

    await tester.pumpApp(player(source: _other));
    await tester.pump();

    expect(engines.engines, hasLength(2));
    expect(engines.first.disposeCount, 1);
    expect(engines.last.openedSource, _other);
  });

  testWidgets('ne libère pas un contrôleur fourni par l’app', (tester) async {
    final controller = KitoPlayerController(
      source: _source,
      engineFactory: engines.create,
    );
    addTearDown(controller.dispose);

    await tester.pumpApp(KitoPlayer(controller: controller));
    await tester.pump();
    expect(controller.value.status, KitoPlayerStatus.ready);
    await tester.pumpWidget(const SizedBox());

    expect(engines.last.disposeCount, 0);
    await controller.play();
    expect(controller.value.status, KitoPlayerStatus.playing);
  });

  testWidgets('prend une hauteur 16:9 quand le parent ne la borne pas', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 320, child: Column(children: [player()])),
        ),
      ),
    );

    expect(tester.getSize(find.byType(KitoPlayer)), const Size(320, 180));
  });

  testWidgets('ne reconstruit pas la vidéo à chaque tick de position', (
    tester,
  ) async {
    await tester.pumpApp(
      player(config: const KitoPlayerConfig(autoPlay: true)),
    );
    await tester.pump();
    final builds = engines.last.viewBuildCount;

    for (var second = 1; second <= 10; second++) {
      engines.last.emitPosition(Duration(seconds: second));
      await tester.pump();
    }

    expect(engines.last.viewBuildCount, builds);
  });

  testWidgets('20 cycles création/libération sans fuite ni timer', (
    tester,
  ) async {
    for (var i = 0; i < 20; i++) {
      await tester.pumpApp(
        player(config: const KitoPlayerConfig(autoPlay: true)),
      );
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
    }

    expect(engines.engines, hasLength(20));
    for (final engine in engines.engines) {
      expect(engine.disposeCount, 1);
      expect(engine.listenerCount, 0);
    }
    // À la fin du test, le framework échoue si un timer reste en attente.
  });

  test('refuse une source et un contrôleur à la fois', () {
    final controller = KitoPlayerController(source: _source);
    addTearDown(controller.dispose);

    expect(
      () => KitoPlayer(source: _source, controller: controller),
      throwsAssertionError,
    );
    expect(KitoPlayer.new, throwsAssertionError);
  });
}
