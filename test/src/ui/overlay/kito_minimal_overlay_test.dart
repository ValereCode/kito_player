import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player/src/ui/overlay/kito_minimal_overlay.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeEngineFactory engines;
  late KitoPlayerController controller;

  setUp(() {
    engines = FakeEngineFactory();
    controller = KitoPlayerController(
      source: const VideoSource.asset('assets/video.mp4'),
      engineFactory: engines.create,
    );
  });

  tearDown(() => controller.dispose());

  Future<void> pumpOverlay(
    WidgetTester tester, {
    Widget Function(Widget)? wrap,
  }) async {
    await controller.initialize();
    final overlay = KitoMinimalOverlay(controller: controller);
    await tester.pumpApp(wrap?.call(overlay) ?? overlay);
  }

  testWidgets('lecture puis pause au toucher du bouton central', (
    tester,
  ) async {
    await pumpOverlay(tester);
    expect(find.byTooltip('Play'), findsOneWidget);

    await tester.tap(find.byTooltip('Play'));
    await tester.pump();

    expect(controller.value.status, KitoPlayerStatus.playing);
    expect(find.byTooltip('Pause'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(controller.value.status, KitoPlayerStatus.paused);
  });

  testWidgets('propose de revoir la vidéo à la fin', (tester) async {
    await pumpOverlay(tester);
    await controller.play();
    engines.last.emitCompleted();
    await tester.pump();

    await tester.tap(find.byTooltip('Replay'));
    await tester.pump();

    expect(controller.value.status, KitoPlayerStatus.playing);
  });

  testWidgets('remplace le bouton par un spinner pendant l’attente', (
    tester,
  ) async {
    await pumpOverlay(tester);
    await controller.play();
    engines.last.emitBuffering(buffering: true);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('prend sa taille et ses textes dans le thème et le scope', (
    tester,
  ) async {
    await pumpOverlay(
      tester,
      wrap: (child) => KitoPlayerScope(
        theme: const KitoPlayerTheme(centerIconSize: 64),
        strings: const KitoPlayerStrings(play: 'Lecture'),
        child: child,
      ),
    );

    expect(find.byTooltip('Lecture'), findsOneWidget);
    expect(tester.widget<IconButton>(find.byType(IconButton)).iconSize, 64);
  });
}
