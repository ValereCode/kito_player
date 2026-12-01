import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player/src/ui/kito_player_body.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_controller.dart';
import '../../helpers/fake_player_engine.dart';
import '../../helpers/pump_app.dart';

void main() {
  late KitoPlayerController controller;

  setUp(() async {
    controller = fakeController(FakeEngineFactory());
    await controller.initialize();
  });

  testWidgets('sans contenu, ne garde que le fond à la même taille', (
    tester,
  ) async {
    await tester.pumpApp(
      KitoPlayerBody(controller: controller, showContent: false),
      size: const Size(320, 180),
    );

    expect(find.byType(KitoVideoView), findsNothing);
    expect(find.byType(KitoControls), findsNothing);
    expect(tester.getSize(find.byType(KitoPlayerBody)), const Size(320, 180));
  });

  testWidgets('controlsBuilder remplace les commandes par défaut', (
    tester,
  ) async {
    await tester.pumpApp(
      KitoPlayerBody(
        controller: controller,
        controlsBuilder: (context, controller) => const Text('mes commandes'),
      ),
    );

    expect(find.text('mes commandes'), findsOneWidget);
    expect(find.byType(KitoControls), findsNothing);
  });

  testWidgets('prend le format de la config quand la hauteur est libre', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: Column(children: [KitoPlayerBody(controller: controller)]),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(KitoPlayerBody)), const Size(320, 180));
  });
}
