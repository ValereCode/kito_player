import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('affiche la position et la durée, à jour', (tester) async {
    final engines = FakeEngineFactory();
    final controller = fakeController(engines);
    await controller.initialize();
    await tester.pumpApp(
      KitoPlayerScope(
        theme: const KitoPlayerTheme(timeTextStyle: TextStyle(fontSize: 11)),
        child: Center(child: KitoTimeLabel(controller: controller)),
      ),
    );
    expect(find.text('0:00 / 2:00'), findsOneWidget);

    engines.last.emitPosition(const Duration(seconds: 30));
    await tester.pump();

    expect(find.text('0:30 / 2:00'), findsOneWidget);
    expect(tester.widget<Text>(find.byType(Text)).style?.fontSize, 11);
  });

  testWidgets('ajoute les heures quand la vidéo dure plus d’une heure', (
    tester,
  ) async {
    final engines = FakeEngineFactory(
      configure: (e) => e.duration = const Duration(minutes: 90),
    );
    final controller = fakeController(engines);
    await controller.initialize();
    engines.last.emitPosition(const Duration(minutes: 5, seconds: 10));

    await tester.pumpApp(Center(child: KitoTimeLabel(controller: controller)));

    expect(find.text('0:05:10 / 1:30:00'), findsOneWidget);
  });
}
