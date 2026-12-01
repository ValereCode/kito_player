import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_controller.dart';
import '../../../helpers/fake_player_engine.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('remplit la part de la vidéo déjà lue, à la hauteur du thème', (
    tester,
  ) async {
    final engines = FakeEngineFactory();
    final controller = fakeController(engines);
    await controller.initialize();
    await tester.pumpApp(
      KitoPlayerScope(
        theme: const KitoPlayerTheme(miniProgressHeight: 4),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: KitoMiniProgressBar(controller: controller),
        ),
      ),
    );

    engines.last.emitPosition(const Duration(seconds: 30));
    await tester.pump();

    final bar = tester.widget<FractionallySizedBox>(
      find.byType(FractionallySizedBox),
    );
    expect(bar.widthFactor, 0.25);
    expect(tester.getSize(find.byType(KitoMiniProgressBar)).height, 4);
  });
}
