import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeEngineFactory engines;

  setUp(() => engines = FakeEngineFactory());

  testWidgets('bascule entre lecture et pause avec une icône animée', (
    tester,
  ) async {
    final controller = fakeController(engines);
    await controller.initialize();
    await tester.pumpApp(Center(child: KitoPlayButton(controller: controller)));
    expect(find.byType(AnimatedIcon), findsOneWidget);

    await tester.tap(find.byTooltip('Play'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(controller.value.status, KitoPlayerStatus.playing);
    expect(find.byTooltip('Pause'), findsOneWidget);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(controller.value.status, KitoPlayerStatus.paused);
  });

  testWidgets('un spinner remplace le bouton pendant l’attente', (
    tester,
  ) async {
    final controller = fakeController(engines);
    await controller.initialize();
    await controller.play();
    await tester.pumpApp(Center(child: KitoPlayButton(controller: controller)));

    engines.last.emitBuffering(buffering: true);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('propose de revoir la vidéo à la fin, et rien après une erreur', (
    tester,
  ) async {
    final controller = fakeController(engines);
    await controller.initialize();
    await controller.play();
    await tester.pumpApp(Center(child: KitoPlayButton(controller: controller)));
    engines.last.emitCompleted();
    await tester.pump();

    await tester.tap(find.byTooltip('Replay'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(controller.value.status, KitoPlayerStatus.playing);

    engines.last.emitError(const KitoPlaybackException('broken'));
    await tester.pump();
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('suit un nouveau contrôleur', (tester) async {
    final first = fakeController(engines);
    final second = fakeController(engines);
    await first.initialize();
    await second.initialize();
    await second.play();

    await tester.pumpApp(Center(child: KitoPlayButton(controller: first)));
    expect(find.byTooltip('Play'), findsOneWidget);
    await tester.pumpApp(Center(child: KitoPlayButton(controller: second)));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byTooltip('Pause'), findsOneWidget);
  });
}
