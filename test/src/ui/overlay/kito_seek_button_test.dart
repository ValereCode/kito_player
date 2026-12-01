import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeEngineFactory engines;

  setUp(() => engines = FakeEngineFactory());

  Future<KitoPlayerController> pumpButtons(
    WidgetTester tester, {
    KitoPlayerConfig config = const KitoPlayerConfig(),
  }) async {
    final controller = fakeController(engines, config: config);
    await controller.initialize();
    engines.last.emitPosition(const Duration(seconds: 30));
    await tester.pumpApp(
      Row(
        children: [
          KitoSeekButton(
            controller: controller,
            direction: KitoSeekDirection.backward,
          ),
          KitoSeekButton(
            controller: controller,
            direction: KitoSeekDirection.forward,
          ),
        ],
      ),
    );
    return controller;
  }

  testWidgets('recule et avance de 10 s avec les icônes dédiées', (
    tester,
  ) async {
    await pumpButtons(tester);

    expect(find.byIcon(Icons.replay_10_rounded), findsOneWidget);
    expect(find.byIcon(Icons.forward_10_rounded), findsOneWidget);
    await tester.tap(find.byTooltip('Rewind'));
    await tester.tap(find.byTooltip('Fast forward'));

    expect(engines.last.seekTargets, [
      const Duration(seconds: 20),
      const Duration(seconds: 30),
    ]);
  });

  testWidgets('suit le pas de la config', (tester) async {
    await pumpButtons(
      tester,
      config: const KitoPlayerConfig(seekStep: Duration(seconds: 15)),
    );

    expect(find.byIcon(Icons.fast_rewind_rounded), findsOneWidget);
    expect(find.byIcon(Icons.fast_forward_rounded), findsOneWidget);
    await tester.tap(find.byTooltip('Fast forward'));

    expect(engines.last.seekTargets, [const Duration(seconds: 45)]);
  });
}
