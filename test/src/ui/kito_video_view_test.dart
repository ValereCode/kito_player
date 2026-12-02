import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

import '../../helpers/fake_player_engine.dart';
import '../../helpers/pump_app.dart';

const _source = VideoSource.network('https://example.com/video.mp4');

void main() {
  KitoPlayerController create(
    FakeEngineFactory engines, {
    KitoPlayerConfig config = const KitoPlayerConfig(),
  }) {
    final controller = KitoPlayerController(
      source: _source,
      config: config,
      engineFactory: engines.create,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  double aspectRatioOf(WidgetTester tester) =>
      tester.widget<AspectRatio>(find.byType(AspectRatio)).aspectRatio;

  testWidgets('n’affiche rien avant le chargement, puis la vidéo', (
    tester,
  ) async {
    final gate = Completer<void>();
    final engines = FakeEngineFactory(configure: (e) => e.openGate = gate);
    final controller = create(engines);
    await tester.pumpApp(KitoVideoView(controller: controller));
    unawaited(controller.initialize());
    await tester.pump();
    expect(find.byKey(FakePlayerEngine.viewKey), findsNothing);

    gate.complete();
    // Aucune animation ne programme de frame : on attend que tout se pose.
    await tester.pumpAndSettle();

    expect(find.byKey(FakePlayerEngine.viewKey), findsOneWidget);
    expect(aspectRatioOf(tester), 1920 / 1080);
    expect(
      find.ancestor(
        of: find.byKey(FakePlayerEngine.viewKey),
        matching: find.byType(RepaintBoundary),
      ),
      findsWidgets,
    );
  });

  testWidgets('garde le format d’une vidéo verticale', (tester) async {
    final engines = FakeEngineFactory(
      configure: (e) => e.size = const Size(1080, 1920),
    );
    final controller = create(engines);
    await controller.initialize();

    await tester.pumpApp(KitoVideoView(controller: controller));

    expect(aspectRatioOf(tester), 1080 / 1920);
  });

  testWidgets('prend le format de la config tant que la taille est inconnue', (
    tester,
  ) async {
    final engines = FakeEngineFactory(configure: (e) => e.size = Size.zero);
    final controller = create(
      engines,
      config: const KitoPlayerConfig(aspectRatio: 4 / 3),
    );
    await controller.initialize();

    await tester.pumpApp(KitoVideoView(controller: controller));

    expect(aspectRatioOf(tester), 4 / 3);
  });

  testWidgets('zoomée, la vidéo grandit pour remplir la vue, puis revient', (
    tester,
  ) async {
    final engines = FakeEngineFactory();
    final controller = create(engines);
    await controller.initialize();
    await tester.pumpApp(
      KitoVideoView(controller: controller),
      size: const Size(300, 300),
    );
    double scale() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    expect(scale(), 1);

    controller.zoomToFill();
    await tester.pump();
    // Une vidéo 16:9 dans un carré : elle grandit de 16/9 pour le remplir,
    // et ce qui dépasse est rogné.
    expect(scale(), closeTo(16 / 9, 1e-9));
    expect(
      find.ancestor(
        of: find.byType(AnimatedScale),
        matching: find.byType(ClipRect),
      ),
      findsOneWidget,
    );

    controller.zoomToFit();
    await tester.pump();
    expect(scale(), 1);
  });

  testWidgets('ne reconstruit pas la vidéo à chaque tick de position', (
    tester,
  ) async {
    final engines = FakeEngineFactory();
    final controller = create(engines);
    await controller.initialize();
    await controller.play();
    await tester.pumpApp(KitoVideoView(controller: controller));
    final builds = engines.last.viewBuildCount;

    for (var second = 1; second <= 10; second++) {
      engines.last.emitPosition(Duration(seconds: second));
      await tester.pump();
    }

    expect(engines.last.viewBuildCount, builds);
  });
}
